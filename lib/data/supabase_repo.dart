import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models.dart';
import 'repo.dart';
import 'session_store.dart';

/// Talks to Supabase over its REST APIs (auth, database, storage).
class SupabaseRepo implements Repo {
  SupabaseRepo({
    required this.url,
    required this.anonKey,
    required this.store,
    http.Client? client,
  }) : _http = client ?? http.Client();

  final String url;
  final String anonKey;
  final SessionStore store;
  final http.Client _http;

  AppUser? _user;
  String? _access;
  String? _refresh;
  DateTime _expires = DateTime(0);
  final _signed = <String, (String, DateTime)>{};

  @override
  AppUser? get user => _user;

  Uri _uri(String path) => Uri.parse('$url$path');

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Uint8List? bytes,
    String? contentType,
    Map<String, String> headers = const {},
    bool auth = true,
  }) async {
    if (auth && _refresh != null && DateTime.now().isAfter(_expires)) {
      await _refreshSession();
    }
    final request = http.Request(method, _uri(path))
      ..headers.addAll({
        'apikey': anonKey,
        'Authorization': 'Bearer ${auth ? _access ?? anonKey : anonKey}',
        ...headers,
      });
    if (bytes != null) {
      request.headers['Content-Type'] = contentType!;
      request.bodyBytes = bytes;
    } else if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _http.send(request).timeout(const Duration(seconds: 45)),
      );
    } catch (_) {
      throw AppException('Network problem. Check your internet and try again.');
    }

    dynamic data;
    if (response.body.isNotEmpty) {
      try {
        data = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {
        data = null;
      }
    }
    if (response.statusCode >= 300) {
      final m = data is Map
          ? data['msg'] ?? data['message'] ?? data['error_description'] ?? data['error']
          : null;
      throw AppException('${m ?? 'Request failed (${response.statusCode})'}');
    }
    return data;
  }

  Future<void> _saveSession(Map<String, dynamic> data) async {
    final u = data['user'] as Map<String, dynamic>;
    final meta = u['user_metadata'] as Map<String, dynamic>? ?? {};
    _access = data['access_token'] as String;
    _refresh = data['refresh_token'] as String;
    _expires = DateTime.now().add(Duration(seconds: (data['expires_in'] as int) - 60));
    _user = AppUser(
      id: u['id'] as String,
      name: meta['name'] as String? ?? 'Guest',
      email: u['email'] as String? ?? '',
      isGuest: u['is_anonymous'] as bool? ?? false,
    );
    await store.write(_refresh);
  }

  Future<void> _refreshSession() async {
    final data = await _send('POST', '/auth/v1/token?grant_type=refresh_token',
        body: {'refresh_token': _refresh}, auth: false);
    await _saveSession(data as Map<String, dynamic>);
  }

  @override
  Future<void> init() async {
    _refresh = await store.read();
    if (_refresh == null) return;
    try {
      await _refreshSession();
    } on AppException {
      _refresh = null;
    }
  }

  @override
  Future<void> signUp(String name, String email, String password) async {
    final data = await _send('POST', '/auth/v1/signup',
        body: {'email': email, 'password': password, 'data': {'name': name}},
        auth: false) as Map<String, dynamic>;
    if (data['access_token'] == null) {
      throw AppException('Account created. Confirm your email, then log in.');
    }
    await _saveSession(data);
  }

  @override
  Future<void> signIn(String email, String password) async {
    final data = await _send('POST', '/auth/v1/token?grant_type=password',
        body: {'email': email, 'password': password}, auth: false);
    await _saveSession(data as Map<String, dynamic>);
  }

  @override
  Future<void> signOut() async {
    try {
      await _send('POST', '/auth/v1/logout');
    } on AppException {
      // The local session is cleared either way.
    }
    _access = null;
    _refresh = null;
    _user = null;
    _signed.clear();
    await store.write(null);
  }

  Future<dynamic> _rpc(String name, [Map<String, dynamic> args = const {}]) =>
      _send('POST', '/rest/v1/rpc/$name', body: args);

  List<Map<String, dynamic>> _rows(dynamic data) => (data as List).cast<Map<String, dynamic>>();

  @override
  Future<Event> joinEvent(String code, String guestName) async {
    if (_user == null) {
      final data = await _send('POST', '/auth/v1/signup',
          body: {'data': {'name': guestName}}, auth: false);
      await _saveSession(data as Map<String, dynamic>);
    }
    final id = await _rpc('join_event', {'p_code': code, 'p_name': guestName}) as String?;
    if (id == null) throw AppException('No event found with code $code.');
    return getEvent(id);
  }

  @override
  Future<List<Event>> myEvents() async =>
      _rows(await _rpc('my_events')).map(Event.fromJson).toList();

  @override
  Future<Event> getEvent(String id) async {
    final events = await myEvents();
    return events.firstWhere((e) => e.id == id,
        orElse: () => throw AppException('Event not found.'));
  }

  @override
  Future<Event> createEvent(EventDraft d) async {
    final rows = _rows(await _send('POST', '/rest/v1/events', body: {
      'name': d.name,
      'venue': d.venue,
      'type': d.type,
      'starts_at': d.startsAt.toUtc().toIso8601String(),
      'require_approval': d.requireApproval,
      'allow_downloads': d.allowDownloads,
      'allow_likes': d.allowLikes,
      'photo_limit': d.photoLimit,
    }, headers: {'Prefer': 'return=representation'}));
    return Event.fromJson(rows.first);
  }

  /// The bucket is private, so each file needs a short-lived signed link.
  Future<void> _sign(List<String> paths) async {
    final now = DateTime.now();
    final missing = paths.where((p) => _signed[p]?.$2.isAfter(now) != true).toList();
    if (missing.isEmpty) return;
    final rows = _rows(await _send('POST', '/storage/v1/object/sign/photos',
        body: {'expiresIn': 3600, 'paths': missing}));
    for (final row in rows) {
      final signed = row['signedURL'] as String?;
      if (signed == null) continue;
      _signed[row['path'] as String] =
          ('$url/storage/v1$signed', now.add(const Duration(minutes: 50)));
    }
  }

  @override
  Future<List<Photo>> photos(String eventId) async {
    final rows = _rows(await _rpc('event_photos', {'p_event': eventId}));
    await _sign([for (final r in rows) r['path'] as String]);
    return [
      for (final r in rows)
        Photo(
          id: r['id'] as String,
          eventId: eventId,
          userId: r['user_id'] as String,
          uploader: r['uploader'] as String? ?? 'Guest',
          createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
          caption: r['caption'] as String? ?? '',
          pending: r['status'] == 'pending',
          likes: (r['likes'] as num).toInt(),
          liked: r['liked'] as bool,
          path: r['path'] as String,
          url: _signed[r['path']]?.$1 ?? '',
        ),
    ];
  }

  @override
  Future<void> uploadPhoto(String eventId, Uint8List bytes, String caption) async {
    final isPng = bytes.length > 3 && bytes[0] == 0x89 && bytes[1] == 0x50;
    final random = Random.secure().nextInt(1 << 32).toRadixString(16);
    final path = '$eventId/${_user!.id}/'
        '${DateTime.now().microsecondsSinceEpoch}-$random.${isPng ? 'png' : 'jpg'}';
    await _send('POST', '/storage/v1/object/photos/$path',
        bytes: bytes, contentType: isPng ? 'image/png' : 'image/jpeg');
    try {
      await _send('POST', '/rest/v1/photos',
          body: {'event_id': eventId, 'path': path, 'caption': caption});
    } on AppException {
      // Do not leave an unused file behind.
      await _send('DELETE', '/storage/v1/object/photos/$path');
      rethrow;
    }
  }

  @override
  Future<void> toggleLike(Photo photo) async {
    if (photo.liked) {
      await _send('DELETE', '/rest/v1/likes?photo_id=eq.${photo.id}&user_id=eq.${_user!.id}');
    } else {
      await _send('POST', '/rest/v1/likes', body: {'photo_id': photo.id});
    }
    photo.liked = !photo.liked;
    photo.likes += photo.liked ? 1 : -1;
  }

  @override
  Future<void> approve(Photo photo) async {
    await _send('PATCH', '/rest/v1/photos?id=eq.${photo.id}', body: {'status': 'approved'});
    photo.pending = false;
  }

  @override
  Future<void> deletePhoto(Photo photo) async {
    // File first: the storage rule needs the database row to still exist.
    await _send('DELETE', '/storage/v1/object/photos/${photo.path}');
    await _send('DELETE', '/rest/v1/photos?id=eq.${photo.id}');
  }

  @override
  Future<List<Guest>> guests(String eventId) async => [
        for (final r in _rows(await _rpc('event_guests', {'p_event': eventId})))
          Guest(r['name'] as String, (r['photo_count'] as num).toInt()),
      ];
}
