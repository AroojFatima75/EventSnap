import 'dart:typed_data';

class AppException implements Exception {
  AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AppUser {
  AppUser({required this.id, required this.name, this.email = '', this.isGuest = false});
  final String id;
  final String name;
  final String email;
  final bool isGuest;
}

class EventDraft {
  EventDraft({
    required this.name,
    required this.venue,
    required this.type,
    required this.startsAt,
    this.requireApproval = false,
    this.allowDownloads = true,
    this.allowLikes = true,
    this.photoLimit = 25,
  });
  String name;
  String venue;
  String type;
  DateTime startsAt;
  bool requireApproval;
  bool allowDownloads;
  bool allowLikes;
  int photoLimit;
}

class Event {
  Event({
    required this.id,
    required this.code,
    required this.hostId,
    required this.name,
    required this.venue,
    required this.type,
    required this.startsAt,
    required this.requireApproval,
    required this.allowDownloads,
    required this.allowLikes,
    required this.photoLimit,
    this.photoCount = 0,
    this.guestCount = 0,
  });

  factory Event.fromJson(Map<String, dynamic> j) => Event(
        id: j['id'] as String,
        code: j['code'] as String,
        hostId: j['host_id'] as String,
        name: j['name'] as String,
        venue: j['venue'] as String? ?? '',
        type: j['type'] as String? ?? 'Other',
        startsAt: DateTime.parse(j['starts_at'] as String).toLocal(),
        requireApproval: j['require_approval'] as bool,
        allowDownloads: j['allow_downloads'] as bool,
        allowLikes: j['allow_likes'] as bool,
        photoLimit: j['photo_limit'] as int,
        photoCount: (j['photo_count'] as num?)?.toInt() ?? 0,
        guestCount: (j['guest_count'] as num?)?.toInt() ?? 0,
      );

  final String id;
  final String code;
  final String hostId;
  final String name;
  final String venue;
  final String type;
  final DateTime startsAt;
  final bool requireApproval;
  final bool allowDownloads;
  final bool allowLikes;
  final int photoLimit;
  int photoCount;
  int guestCount;
}

class Photo {
  Photo({
    required this.id,
    required this.eventId,
    required this.userId,
    required this.uploader,
    required this.createdAt,
    this.caption = '',
    this.pending = false,
    this.likes = 0,
    this.liked = false,
    this.url,
    this.asset,
    this.bytes,
    this.path = '',
  });
  final String id;
  final String eventId;
  final String userId;
  final String uploader;
  final DateTime createdAt;
  final String caption;
  bool pending;
  int likes;
  bool liked;

  // Exactly one of these is set.
  final String? url;
  final String? asset;
  final Uint8List? bytes;

  /// Storage path (Supabase only).
  final String path;
}

class Guest {
  Guest(this.name, this.photoCount);
  final String name;
  final int photoCount;
}

/// Reads an event code from a scanned QR value or typed text.
String? extractCode(String raw) {
  var text = raw.trim();
  final uri = Uri.tryParse(text);
  final fromQuery = uri != null && uri.hasQuery ? uri.queryParameters['code'] : null;
  if (fromQuery != null) {
    text = fromQuery;
  } else if (text.toUpperCase().startsWith('EVENTSNAP:')) {
    text = text.substring('EVENTSNAP:'.length);
  }
  text = text.toUpperCase();
  return RegExp(r'^[A-Z0-9]{6}$').hasMatch(text) ? text : null;
}

String joinLink(String webUrl, String code) {
  if (webUrl.isEmpty) return 'EVENTSNAP:$code';
  final base = Uri.parse(webUrl);
  return base.replace(queryParameters: {...base.queryParameters, 'code': code}).toString();
}
