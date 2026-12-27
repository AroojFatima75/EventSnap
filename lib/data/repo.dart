import 'dart:typed_data';

import '../models.dart';

abstract class Repo {
  AppUser? get user;

  /// Restores a saved session, if any.
  Future<void> init();
  Future<void> signUp(String name, String email, String password);
  Future<void> signIn(String email, String password);
  Future<void> signOut();

  /// Joins by code. Creates a guest session when nobody is signed in.
  Future<Event> joinEvent(String code, String guestName);
  Future<List<Event>> myEvents();
  Future<Event> getEvent(String id);
  Future<Event> createEvent(EventDraft draft);

  Future<List<Photo>> photos(String eventId);
  Future<void> uploadPhoto(String eventId, Uint8List bytes, String caption);
  Future<void> toggleLike(Photo photo);
  Future<void> approve(Photo photo);
  Future<void> deletePhoto(Photo photo);
  Future<List<Guest>> guests(String eventId);
}
