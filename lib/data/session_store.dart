abstract class SessionStore {
  Future<String?> read();
  Future<void> write(String? value);
}
