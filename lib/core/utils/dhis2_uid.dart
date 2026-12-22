import 'dart:math';

/// Generates DHIS2-compatible UIDs.
///
/// A DHIS2 UID is exactly 11 characters: a leading letter followed by 10
/// alphanumeric characters. The web portal mints these client-side and sends
/// them as the `id` of the arrival booking payload (e.g. `Ta1a8qAXl1R`), so the
/// mobile client must do the same.
const String _dhis2UidAlphabet =
    'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';

final Random _random = Random.secure();

/// Returns a fresh 11-character DHIS2 UID (letter + 10 alphanumeric).
String generateDhis2Uid() {
  final buffer = StringBuffer()
    ..write(_dhis2UidAlphabet[_random.nextInt(52)]); // leading letter
  for (var i = 0; i < 10; i++) {
    buffer.write(_dhis2UidAlphabet[_random.nextInt(_dhis2UidAlphabet.length)]);
  }
  return buffer.toString();
}

/// Whether [value] is syntactically a DHIS2 UID.
bool isDhis2Uid(String? value) {
  if (value == null) return false;
  return RegExp(r'^[a-zA-Z][a-zA-Z0-9]{10}$').hasMatch(value);
}
