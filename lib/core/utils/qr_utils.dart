import 'dart:convert';
import 'package:intl/intl.dart';

class QrUtils {
  /// Formats an arrival date the way the border-control QR contract expects:
  /// `yyyy-MM-ddTHH:mm:ss.mmm` with no timezone suffix
  /// (e.g. `2026-09-17T00:00:00.000`).
  ///
  /// Wall-clock components are used as-is, so a UTC or local [DateTime] with
  /// the same clock reading formats identically.
  static String formatArrivalDate(DateTime date) =>
      DateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS").format(date);

  /// Builds the QR payload as JSON with the exact key order:
  /// `{"bookingID":...,"arrivalDate":...,"portOfEntry":...}`
  ///
  /// [portOfEntry] must be the DHIS2 organisation unit UID (e.g. `ViiD9s4vwmO`),
  /// not the human-readable port name.
  static String generateQRData({
    required String bookingID,
    required String arrivalDate,
    required String portOfEntry,
  }) {
    // Insertion order is preserved by jsonEncode, so keep this literal in the
    // contract's key order.
    return jsonEncode({
      'bookingID': bookingID,
      'arrivalDate': arrivalDate,
      'portOfEntry': portOfEntry,
    });
  }

  static Map<String, dynamic>? validateQRData(String rawData) {
    try {
      final json = jsonDecode(rawData) as Map<String, dynamic>;

      const requiredFields = ['bookingID', 'arrivalDate', 'portOfEntry'];
      for (final field in requiredFields) {
        if (!json.containsKey(field) || json[field] == null) {
          return null;
        }
      }

      return json;
    } catch (_) {
      return null;
    }
  }
}
