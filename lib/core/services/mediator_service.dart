import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Service for posting booking data to the AfyaMsafiri mediator API.
///
/// The mediator endpoint (`/mediator/api/arrivalBooking`) receives a flat JSON
/// payload and forwards it to DHIS2 on the server side — this is the same
/// pipeline the web portal uses.
class MediatorService {
  MediatorService({
    required this.baseUrl,
    http.Client? httpClient,
  }) : _client = httpClient ?? http.Client();

  /// Base URL of the mediator (e.g. `https://afyamsafiri.moh.go.tz/test`).
  /// Read from the `MEDIATOR_BASE_URL` environment variable.
  final String baseUrl;

  final http.Client _client;

  /// The mediator API path — constant across environments.
  static const String _arrivalBookingPath = '/mediator/api/arrivalBooking';

  /// Posts [payload] to the arrival booking mediator endpoint.
  ///
  /// Returns the response body as a decoded map on success.
  /// Logs and re-throws on failure so the caller can decide how to handle it
  /// (the dual-write flow treats mediator failures as non-fatal).
  Future<Map<String, dynamic>> postArrivalBooking(
    Map<String, dynamic> payload,
  ) async {
    final uri = Uri.parse('$baseUrl$_arrivalBookingPath');
    final encodedBody = jsonEncode(payload);
    debugPrint('[Mediator] POST $uri');
    debugPrint('[Mediator] Request payload: $encodedBody');

    try {
      final response = await _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: encodedBody,
      );

      debugPrint('[Mediator] Response status: ${response.statusCode}');
      debugPrint('[Mediator] Response body: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (response.body.isNotEmpty) {
          return jsonDecode(response.body) as Map<String, dynamic>;
        }
        return {'status': 'ok'};
      } else {
        debugPrint('[Mediator] Error body: ${response.body}');
        throw Exception(
          'Mediator returned ${response.statusCode}: ${response.body}',
        );
      }
    } catch (e, stack) {
      debugPrint('[Mediator] POST failed: $e');
      debugPrint('[Mediator] Stack: $stack');
      rethrow;
    }
  }

  void dispose() {
    _client.close();
  }
}
