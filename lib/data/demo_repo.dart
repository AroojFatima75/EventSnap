import 'dart:typed_data';

import '../models.dart';
import 'repo.dart';

/// Sample data kept in memory. Restarting the app resets it.
class DemoRepo implements Repo {
  DemoRepo() {
    _seed();
  }

  final _events = <Event>[];
  final _photos = <Photo>[];
  final _members = <String, Map<String, String>>{}; // eventId -> userId -> name
  var _counter = 0;
  AppUser? _user;

  static const _hostId = 'demo-host';

  String _nextId() => 'id${++_counter}';

  void _seed() {
    final now = DateTime.now();
    Event add(String id, String code, String name, String venue, String type, DateTime at) {
      final e = Event(
        id: id,
        code: code,
        hostId: _hostId,
        name: name,
        venue: venue,
        type: type,
        startsAt: at,
        requireApproval: false,
        allowDownloads: true,
        allowLikes: true,
        photoLimit: 25,
      );
      _events.add(e);
      _members[id] = {_hostId: 'Sara Khan'};
      return e;
    }

    add('e1', 'ALSR26', 'Ali & Sara Wedding', 'Pearl Garden, Lahore', 'Wedding', now);
    add('e2', 'MEHN26', 'Mehndi Night', 'Family Lawn', 'Wedding', now.add(const Duration(days: 2)));
    add('e3', 'SUMM26', 'Founders Summit', 'Expo Hall', 'Campus', now.subtract(const Duration(days: 20)));

    const people = ['Hira Khan', 'Bilal Ahmed', 'Ayesha Raza'];
    for (var i = 0; i < 6; i++) {
      final uid = 'guest$i';
      final name = people[i % people.length];
      _members['e1']![uid] = name;
      _photos.add(Photo(
        id: _nextId(),
        eventId: 'e1',
        userId: uid,
        uploader: name,
        createdAt: now.subtract(Duration(minutes: i * 7)),
        caption: i == 0 ? 'The decor looked magical' : '',
        likes: 12 - i,
        asset: 'assets/demo/photo${i + 1}.jpg',
      ));
    }
  }

  AppUser get _me => _user ?? (throw AppException('Please log in first.'));

  @override
  AppUser? get user => _user;

  @override
  Future<void> init() async {}

  @override
  Future<void> signUp(String name, String email, String password) async {
    _user = AppUser(id: _hostId, name: name, email: email);
    for (final m in _members.values) {
      if (m.containsKey(_hostId)) m[_hostId] = name;
    }
  }

  @override
  Future<void> signIn(String email, String password) async {
    _user = AppUser(id: _hostId, name: 'Sara Khan', email: email);
  }

  @override
  Future<void> signOut() async => _user = null;

  Event _withCounts(Event e) => e
    ..photoCount = _photos.where((p) => p.eventId == e.id && !p.pending).length
    ..guestCount = _members[e.id]!.length - 1;

  @override
  Future<Event> joinEvent(String code, String guestName) async {
    final matches = _events.where((e) => e.code == code);
    if (matches.isEmpty) throw AppException('No event found with code $code.');
    final event = matches.first;
    _user ??= AppUser(id: _nextId(), name: guestName, isGuest: true);
    _members[event.id]!.putIfAbsent(_me.id, () => guestName);
    return _withCounts(event);
  }

  @override
  Future<List<Event>> myEvents() async =>
      _events.where((e) => _members[e.id]!.containsKey(_me.id)).map(_withCounts).toList();

  @override
  Future<Event> getEvent(String id) async => _withCounts(_events.firstWhere((e) => e.id == id));

  @override
  Future<Event> createEvent(EventDraft d) async {
    if (_me.isGuest) throw AppException('Create an account to host events.');
    final id = _nextId();
    final code = 'EV${(1000 + _counter).toString()}';
    final event = Event(
      id: id,
      code: code,
      hostId: _me.id,
      name: d.name,
      venue: d.venue,
      type: d.type,
      startsAt: d.startsAt,
      requireApproval: d.requireApproval,
      allowDownloads: d.allowDownloads,
      allowLikes: d.allowLikes,
      photoLimit: d.photoLimit,
    );
    _events.add(event);
    _members[id] = {_me.id: _me.name};
    return event;
  }

  @override
  Future<List<Photo>> photos(String eventId) async {
    final isHost = _events.firstWhere((e) => e.id == eventId).hostId == _me.id;
    return _photos
        .where((p) => p.eventId == eventId && (!p.pending || isHost || p.userId == _me.id))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> uploadPhoto(String eventId, Uint8List bytes, String caption) async {
    final event = _events.firstWhere((e) => e.id == eventId);
    final mine = _photos.where((p) => p.eventId == eventId && p.userId == _me.id).length;
    if (event.hostId != _me.id && mine >= event.photoLimit) {
      throw AppException('Photo limit of ${event.photoLimit} reached.');
    }
    _photos.add(Photo(
      id: _nextId(),
      eventId: eventId,
      userId: _me.id,
      uploader: _me.name,
      createdAt: DateTime.now(),
      caption: caption,
      pending: event.requireApproval && event.hostId != _me.id,
      bytes: bytes,
    ));
  }

  @override
  Future<void> toggleLike(Photo photo) async {
    photo.liked = !photo.liked;
    photo.likes += photo.liked ? 1 : -1;
  }

  @override
  Future<void> approve(Photo photo) async => photo.pending = false;

  @override
  Future<void> deletePhoto(Photo photo) async => _photos.removeWhere((p) => p.id == photo.id);

  @override
  Future<List<Guest>> guests(String eventId) async {
    final hostId = _events.firstWhere((e) => e.id == eventId).hostId;
    return _members[eventId]!
        .entries
        .where((m) => m.key != hostId)
        .map((m) => Guest(m.value,
            _photos.where((p) => p.eventId == eventId && p.userId == m.key).length))
        .toList()
      ..sort((a, b) => b.photoCount.compareTo(a.photoCount));
  }
}
