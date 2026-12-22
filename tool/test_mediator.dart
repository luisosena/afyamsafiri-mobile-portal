// Manual smoke test for the mediator arrival-booking endpoint.
//
// Builds the payload through the production mapper so this can never drift
// from what the app actually sends.
//
//   dart run tool/test_mediator.dart
import 'dart:convert';
import 'dart:io';

import 'package:afyamsafiri/core/utils/dhis2_uid.dart';
import 'package:afyamsafiri/features/booking/data/mappers/mediator_payload_mapper.dart';
import 'package:afyamsafiri/features/booking/domain/entities/booking.dart';

void main() async {
  final client = HttpClient();
  final freshId = generateDhis2Uid();
  final passport =
      'T${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';

  final booking = Booking(
    id: freshId,
    passportNumber: passport,
    portOfEntry: 'j7EZnVuXl3C',
    firstName: 'John',
    middleName: 'M',
    surname: 'User',
    gender: 'Male',
    dateOfBirth: DateTime(2000, 1, 1),
    nationality: 'Tanzanian',
    email: 'test@example.com',
    localPhone: '+255712345678',
    arrivalDate: DateTime.now(),
    purposeOfVisit: 'Resident',
    journeyStartCountry: 'Kenya',
    symptoms: Booking.predefinedSymptoms
        .map((name) => SymptomEntry(name: name, value: false))
        .toList(),
    visitedOutbreakArea: false,
    caredForSick: false,
    participatedInBurial: false,
    declarationAccepted: true,
  );

  final payload = mapBookingToMediatorPayload(
    booking: booking,
    orgUnitUid: 'j7EZnVuXl3C',
    teiId: freshId,
  );

  try {
    final uri = Uri.parse(
        'https://afyamsafiri.moh.go.tz/test/mediator/api/arrivalBooking');
    final req = await client.postUrl(uri);
    req.headers.contentType = ContentType.json;

    req.write(jsonEncode(payload));
    final resp = await req.close();
    print('Status: ${resp.statusCode}');
    final body = await utf8.decoder.bind(resp).join();
    print('Response body: $body');
  } catch (e) {
    print('Error: $e');
  } finally {
    client.close();
  }
}
