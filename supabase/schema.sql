-- Run this whole file once in Supabase: SQL Editor > New query > Run.

create table public.events (
  id uuid primary key default gen_random_uuid(),
  code text not null unique default upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 6)),
  host_id uuid not null default auth.uid() references auth.users on delete cascade,
  name text not null check (length(name) between 1 and 80),
  venue text not null default '',
  type text not null default 'Other',
  starts_at timestamptz not null,
  require_approval boolean not null default false,
  allow_downloads boolean not null default true,
  allow_likes boolean not null default true,
  photo_limit int not null default 25 check (photo_limit between 1 and 200),
  created_at timestamptz not null default now()
);

create table public.members (
  event_id uuid not null references public.events on delete cascade,
  user_id uuid not null references auth.users on delete cascade,
  name text not null,
  primary key (event_id, user_id)
);

create table public.photos (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events on delete cascade,
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  path text not null unique,
  caption text not null default '' check (length(caption) <= 200),
  status text not null default 'approved' check (status in ('approved', 'pending')),
  created_at timestamptz not null default now()
);

create table public.likes (
  photo_id uuid not null references public.photos on delete cascade,
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  primary key (photo_id, user_id)
);

-- Helpers (security definer avoids rules that call themselves).
create function public.is_member(p_event uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from members where event_id = p_event and user_id = auth.uid());
$$;

create function public.is_host(p_event uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from events where id = p_event and host_id = auth.uid());
$$;

create function public.add_host_member() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into members (event_id, user_id, name)
  select new.id, new.host_id, coalesce(u.raw_user_meta_data->>'name', 'Host')
  from auth.users u where u.id = new.host_id;
  return new;
end $$;

create trigger events_add_host after insert on public.events
for each row execute function public.add_host_member();

-- Server decides the status and enforces the photo limit.
create function public.check_photo() returns trigger
language plpgsql security definer set search_path = public as $$
declare e events;
begin
  select * into e from events where id = new.event_id for update;
  if new.path not like new.event_id::text || '/' || new.user_id::text || '/%' then
    raise exception 'Invalid file path';
  end if;
  if new.user_id <> e.host_id and
     (select count(*) from photos where event_id = new.event_id and user_id = new.user_id) >= e.photo_limit then
    raise exception 'Photo limit of % reached.', e.photo_limit;
  end if;
  new.status := case when e.require_approval and new.user_id <> e.host_id then 'pending' else 'approved' end;
  new.created_at := now();
  return new;
end $$;

create trigger photos_check before insert on public.photos
for each row execute function public.check_photo();

create function public.join_event(p_code text, p_name text) returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid;
begin
  if auth.uid() is null then raise exception 'Not signed in'; end if;
  select id into v_id from events where code = upper(p_code);
  if v_id is not null then
    insert into members (event_id, user_id, name)
    values (v_id, auth.uid(), left(coalesce(nullif(trim(p_name), ''), 'Guest'), 40))
    on conflict do nothing;
  end if;
  return v_id;
end $$;

create function public.my_events()
returns table (id uuid, code text, host_id uuid, name text, venue text, type text,
  starts_at timestamptz, require_approval boolean, allow_downloads boolean,
  allow_likes boolean, photo_limit int, photo_count bigint, guest_count bigint)
language sql stable security definer set search_path = public as $$
  select e.id, e.code, e.host_id, e.name, e.venue, e.type, e.starts_at,
    e.require_approval, e.allow_downloads, e.allow_likes, e.photo_limit,
    (select count(*) from photos p where p.event_id = e.id and p.status = 'approved'),
    (select count(*) from members m where m.event_id = e.id and m.user_id <> e.host_id)
  from events e
  join members me on me.event_id = e.id and me.user_id = auth.uid()
  order by e.starts_at desc;
$$;

create function public.event_photos(p_event uuid)
returns table (id uuid, user_id uuid, uploader text, path text, caption text,
  status text, created_at timestamptz, likes bigint, liked boolean)
language sql stable security definer set search_path = public as $$
  select p.id, p.user_id, m.name, p.path, p.caption, p.status, p.created_at,
    (select count(*) from likes l where l.photo_id = p.id),
    exists (select 1 from likes l where l.photo_id = p.id and l.user_id = auth.uid())
  from photos p
  left join members m on m.event_id = p.event_id and m.user_id = p.user_id
  where p.event_id = p_event and is_member(p_event)
    and (p.status = 'approved' or p.user_id = auth.uid() or is_host(p_event))
  order by p.created_at desc;
$$;

create function public.event_guests(p_event uuid)
returns table (name text, photo_count bigint)
language sql stable security definer set search_path = public as $$
  select m.name,
    (select count(*) from photos p where p.event_id = m.event_id and p.user_id = m.user_id)
  from members m join events e on e.id = m.event_id
  where m.event_id = p_event and m.user_id <> e.host_id and is_host(p_event)
  order by 2 desc;
$$;

alter table public.events enable row level security;
alter table public.members enable row level security;
alter table public.photos enable row level security;
alter table public.likes enable row level security;

create policy events_read on public.events for select to authenticated
  using (host_id = auth.uid() or public.is_member(id));
create policy events_create on public.events for insert to authenticated
  with check (host_id = auth.uid()
    and not coalesce((auth.jwt()->>'is_anonymous')::boolean, false));

create policy members_read on public.members for select to authenticated
  using (public.is_member(event_id));

create policy photos_read on public.photos for select to authenticated
  using (public.is_member(event_id)
    and (status = 'approved' or user_id = auth.uid() or public.is_host(event_id)));
create policy photos_add on public.photos for insert to authenticated
  with check (user_id = auth.uid() and public.is_member(event_id));
create policy photos_approve on public.photos for update to authenticated
  using (public.is_host(event_id)) with check (public.is_host(event_id));
create policy photos_delete on public.photos for delete to authenticated
  using (user_id = auth.uid() or public.is_host(event_id));

create policy likes_read on public.likes for select to authenticated
  using (user_id = auth.uid());
create policy likes_add on public.likes for insert to authenticated
  with check (user_id = auth.uid() and exists (
    select 1 from public.photos p join public.events e on e.id = p.event_id
    where p.id = photo_id and e.allow_likes));
create policy likes_remove on public.likes for delete to authenticated
  using (user_id = auth.uid());

-- Private storage bucket. Files are stored as event_id/user_id/file.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', false, 5242880, array['image/jpeg', 'image/png']);

create policy files_add on storage.objects for insert to authenticated
  with check (bucket_id = 'photos'
    and split_part(name, '/', 2) = auth.uid()::text
    and public.is_member(split_part(name, '/', 1)::uuid));
create policy files_read on storage.objects for select to authenticated
  using (bucket_id = 'photos' and (
    split_part(name, '/', 2) = auth.uid()::text
    or exists (select 1 from public.photos p where p.path = objects.name)));
create policy files_delete on storage.objects for delete to authenticated
  using (bucket_id = 'photos' and (
    split_part(name, '/', 2) = auth.uid()::text
    or public.is_host(split_part(name, '/', 1)::uuid)));
