import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:afyamsafiri/core/constants/dhis2_ids.dart';
import 'package:afyamsafiri/features/booking/data/mappers/mediator_payload_mapper.dart';
import 'package:afyamsafiri/features/booking/domain/entities/booking.dart';

void main() {
  group('mediator_payload_mapper', () {
    Booking buildBooking({
      String journeyStartCountry = 'Kenya',
      String vesselName = '',
      String seatNumber = '',
      String durationOfStay = '',
      String localAddress = '',
      String hotelName = '',
      String countriesVisitedCount = '',
      String additionalSymptoms = '',
    }) {
      return Booking(
        id: 'Ta1a8qAXl1R',
        firstName: 'juma',
        middleName: 'john',
        surname: 'juma',
        gender: 'Male',
        dateOfBirth: DateTime(2000, 1, 1),
        nationality: 'Tanzanian',
        email: 'abc@efg.com',
        localPhone: '+255716194144',
        passportNumber: '77777777777777777',
        arrivalDate: DateTime(2026, 9, 26),
        purposeOfVisit: 'Business',
        vesselName: vesselName,
        seatNumber: seatNumber,
        durationOfStay: durationOfStay,
        localAddress: localAddress,
        hotelName: hotelName,
        countriesVisitedCount: countriesVisitedCount,
        additionalSymptoms: additionalSymptoms,
        journeyStartCountry: journeyStartCountry,
        symptoms: const [
          SymptomEntry(name: 'Fever/chills', value: false),
          SymptomEntry(name: 'Joint/Muscle pain', value: false),
          SymptomEntry(name: 'Swollen glands', value: false),
          SymptomEntry(name: 'Nausea/vomiting', value: false),
          SymptomEntry(name: 'Coughing/Shortness breathing', value: false),
          SymptomEntry(name: 'Skin Rash', value: false),
          SymptomEntry(name: 'Jaundice', value: false),
          SymptomEntry(name: 'General Body Weakness', value: false),
          SymptomEntry(name: 'Headache', value: false),
          SymptomEntry(name: 'Loss of appetite', value: false),
          SymptomEntry(name: 'Chest pain', value: false),
          SymptomEntry(name: 'Diarrhea', value: false),
          SymptomEntry(name: 'Unusual bleeding', value: false),
          SymptomEntry(name: 'Flu like symptoms', value: false),
          SymptomEntry(name: 'Difficulty in swallowing', value: false),
          SymptomEntry(name: 'Chills', value: false),
          SymptomEntry(name: 'Paralysis', value: false),
        ],
        visitedOutbreakArea: false,
        caredForSick: false,
        participatedInBurial: false,
        declarationAccepted: true,
      );
    }

    test('reproduces the web portal payload exactly when optionals are empty',
        () {
      final payload = mapBookingToMediatorPayload(
        booking: buildBooking(),
        orgUnitUid: 'FYKDsKg1ePs',
        teiId: 'Ta1a8qAXl1R',
      );

      expect(payload, equals({
        'id': 'Ta1a8qAXl1R',
        'firstName': 'juma',
        'middleName': 'john',
        'surname': 'juma',
        'gender': 'Male',
        'email': 'abc@efg.com',
        'phoneNumber': '+255716194144',
        'dateOfBirth': '2000-01-01',
        'nationality': 'Tanzanian',
        'identifiers': [
          {'type': 'PASSPORT_NUMBER', 'value': '77777777777777777'},
        ],
        'portOfEntry': 'FYKDsKg1ePs',
        'registrationCenter': 'FYKDsKg1ePs',
        'arrivalDate': '2026-09-26',
        'countriesVisited': <dynamic>[],
        'zxdIGVIuhWU': '77777777777777777',
        'rLh3jEH2vNa': 'juma',
        'qvKJ87n7bz5': 'john',
        'ENRjVGxVL6l': 'juma',
        'oindugucx72': 'Male',
        'NI0QRzJvQ0k': '2000-01-01',
        'GqZ0ajzb0SF': 'Tanzanian',
        'visitingPurpose': 'Business',
        'gNkLFyRTjpw': '+255716194144',
        'P14fDzABGbR': 'abc@efg.com',
        'c0lAgxOeymb': 'KE',
        'symptmFever': 'false',
        'sympMusclePain': 'false',
        'sympSwollenGlands': 'false',
        'sympVomiting': 'false',
        'sympDifficultBreathing': 'false',
        'sympSkinRash': 'false',
        'sympJaundice': 'false',
        'sympBodyWeakness': 'false',
        'sympHeadache': 'false',
        'sympLossAppetite': 'false',
        'sympChestPain': 'false',
        'sympDiarrhea': 'false',
        'sympUnusualBleeding': 'false',
        'sympFlu': 'false',
        'sympDifficultSwallowing': 'false',
        'sympChills': 'false',
        'sympParalysis': 'false',
        'exposureVisitedOutbreakArea': 'false',
        'exposureCareForSick': 'false',
        'exposureParticipateBurial': 'false',
        'declareTsf': true,
        'countryJourneyStarted': 'KE',
        'passportNumber': '77777777777777777',
      }));
    });

    test('serialises to the same JSON body as the web app', () {
      final payload = mapBookingToMediatorPayload(
        booking: buildBooking(),
        orgUnitUid: 'FYKDsKg1ePs',
        teiId: 'Ta1a8qAXl1R',
      );

      const webBody =
          '{"id":"Ta1a8qAXl1R","firstName":"juma","middleName":"john",'
          '"surname":"juma","gender":"Male","email":"abc@efg.com",'
          '"phoneNumber":"+255716194144","dateOfBirth":"2000-01-01",'
          '"nationality":"Tanzanian","identifiers":[{"type":"PASSPORT_NUMBER",'
          '"value":"77777777777777777"}],"portOfEntry":"FYKDsKg1ePs",'
          '"registrationCenter":"FYKDsKg1ePs","arrivalDate":"2026-09-26",'
          '"countriesVisited":[],"zxdIGVIuhWU":"77777777777777777",'
          '"rLh3jEH2vNa":"juma","qvKJ87n7bz5":"john","ENRjVGxVL6l":"juma",'
          '"oindugucx72":"Male","NI0QRzJvQ0k":"2000-01-01",'
          '"GqZ0ajzb0SF":"Tanzanian","visitingPurpose":"Business",'
          '"gNkLFyRTjpw":"+255716194144","P14fDzABGbR":"abc@efg.com",'
          '"c0lAgxOeymb":"KE","symptmFever":"false","sympMusclePain":"false",'
          '"sympSwollenGlands":"false","sympVomiting":"false",'
          '"sympDifficultBreathing":"false","sympSkinRash":"false",'
          '"sympJaundice":"false","sympBodyWeakness":"false",'
          '"sympHeadache":"false","sympLossAppetite":"false",'
          '"sympChestPain":"false","sympDiarrhea":"false",'
          '"sympUnusualBleeding":"false","sympFlu":"false",'
          '"sympDifficultSwallowing":"false","sympChills":"false",'
          '"sympParalysis":"false","exposureVisitedOutbreakArea":"false",'
          '"exposureCareForSick":"false","exposureParticipateBurial":"false",'
          '"declareTsf":true,"countryJourneyStarted":"KE",'
          '"passportNumber":"77777777777777777"}';

      expect(jsonEncode(payload), equals(webBody));
    });

    test('omits optional travel fields while empty', () {
      final payload = mapBookingToMediatorPayload(
        booking: buildBooking(),
        orgUnitUid: 'FYKDsKg1ePs',
        teiId: 'Ta1a8qAXl1R',
      );

      for (final key in [
        'vesselName',
        'seatNumber',
        'durationOfStay',
        'physicalAddress',
        'hotelName',
        'countriesVisitedCount',
        'otherSymptoms',
        DHIS2IDs.vesselNameAttr,
        DHIS2IDs.seatNumberAttr,
        DHIS2IDs.durationOfStayTzAttr,
        DHIS2IDs.physicalAddressAttr,
        DHIS2IDs.hotelNameAttr,
        DHIS2IDs.countriesVisitedCountAttr,
        DHIS2IDs.otherSymptomsDE,
      ]) {
        expect(payload.containsKey(key), isFalse, reason: 'unexpected key $key');
      }
    });

    test('adds optional travel fields back once populated', () {
      final payload = mapBookingToMediatorPayload(
        booking: buildBooking(
          vesselName: 'MV Coastal',
          seatNumber: '12B',
          durationOfStay: '7',
          localAddress: '123 Dar Street',
          hotelName: 'Hotel TZ',
          countriesVisitedCount: '2',
          additionalSymptoms: 'Rash on arms',
        ),
        orgUnitUid: 'FYKDsKg1ePs',
        teiId: 'Ta1a8qAXl1R',
      );

      expect(payload['vesselName'], 'MV Coastal');
      expect(payload[DHIS2IDs.vesselNameAttr], 'MV Coastal');
      expect(payload['seatNumber'], '12B');
      expect(payload[DHIS2IDs.seatNumberAttr], '12B');
      expect(payload['durationOfStay'], '7');
      expect(payload[DHIS2IDs.durationOfStayTzAttr], '7');
      expect(payload['physicalAddress'], '123 Dar Street');
      expect(payload[DHIS2IDs.physicalAddressAttr], '123 Dar Street');
      expect(payload['hotelName'], 'Hotel TZ');
      expect(payload[DHIS2IDs.hotelNameAttr], 'Hotel TZ');
      expect(payload['countriesVisitedCount'], '2');
      expect(payload[DHIS2IDs.countriesVisitedCountAttr], '2');
      expect(payload['otherSymptoms'], 'Rash on arms');
      expect(payload[DHIS2IDs.otherSymptomsDE], 'Rash on arms');
    });

    test('never emits journeyStartCountry or the visiting purpose UID', () {
      final payload = mapBookingToMediatorPayload(
        booking: buildBooking(),
        orgUnitUid: 'FYKDsKg1ePs',
        teiId: 'Ta1a8qAXl1R',
      );

      expect(payload.containsKey('journeyStartCountry'), isFalse);
      expect(payload.containsKey(DHIS2IDs.visitingPurposeAttr), isFalse);
    });

    test('maps country names to ISO alpha-2 codes', () {
      final payload = mapBookingToMediatorPayload(
        booking: buildBooking(journeyStartCountry: 'United Republic of Tanzania'),
        orgUnitUid: 'FYKDsKg1ePs',
        teiId: 'Ta1a8qAXl1R',
      );

      expect(payload['countryJourneyStarted'], 'TZ');
      expect(payload['c0lAgxOeymb'], 'TZ');
    });

    test('passes already-formed codes through unchanged', () {
      final payload = mapBookingToMediatorPayload(
        booking: buildBooking(journeyStartCountry: 'ke'),
        orgUnitUid: 'FYKDsKg1ePs',
        teiId: 'Ta1a8qAXl1R',
      );

      expect(payload['countryJourneyStarted'], 'KE');
      expect(payload['c0lAgxOeymb'], 'KE');
    });

    test('declareTsf is a JSON boolean, not a string', () {
      final payload = mapBookingToMediatorPayload(
        booking: buildBooking(),
        orgUnitUid: 'FYKDsKg1ePs',
        teiId: 'Ta1a8qAXl1R',
      );

      expect(payload['declareTsf'], isA<bool>());
      expect(jsonEncode(payload['declareTsf']), 'true');
    });

    test('generates a DHIS2 UID when teiId is absent or malformed', () {
      final withoutId = mapBookingToMediatorPayload(
        booking: buildBooking(),
        orgUnitUid: 'FYKDsKg1ePs',
      );
      final withUuid = mapBookingToMediatorPayload(
        booking: buildBooking(),
        orgUnitUid: 'FYKDsKg1ePs',
        teiId: 'generatedUID123',
      );

      expect(withoutId['id'], matches(RegExp(r'^[a-zA-Z][a-zA-Z0-9]{10}$')));
      expect(withUuid['id'], matches(RegExp(r'^[a-zA-Z][a-zA-Z0-9]{10}$')));
    });

    test('reuses teiId when it is already a DHIS2 UID', () {
      final payload = mapBookingToMediatorPayload(
        booking: buildBooking(),
        orgUnitUid: 'FYKDsKg1ePs',
        teiId: 'Ta1a8qAXl1R',
      );

      expect(payload['id'], 'Ta1a8qAXl1R');
    });

    test('maps active symptoms to "true"', () {
      final booking = buildBooking();
      final withSymptom = Booking(
        id: booking.id,
        firstName: booking.firstName,
        middleName: booking.middleName,
        surname: booking.surname,
        gender: booking.gender,
        dateOfBirth: booking.dateOfBirth,
        nationality: booking.nationality,
        email: booking.email,
        localPhone: booking.localPhone,
        passportNumber: booking.passportNumber,
        arrivalDate: booking.arrivalDate,
        purposeOfVisit: booking.purposeOfVisit,
        journeyStartCountry: booking.journeyStartCountry,
        symptoms: const [
          SymptomEntry(name: 'Fever/chills', value: true),
          SymptomEntry(name: 'Chest pain', value: true),
        ],
        declarationAccepted: true,
      );

      final payload = mapBookingToMediatorPayload(
        booking: withSymptom,
        orgUnitUid: 'FYKDsKg1ePs',
        teiId: 'Ta1a8qAXl1R',
      );

      expect(payload['symptmFever'], 'true');
      expect(payload['sympChestPain'], 'true');
      expect(payload['sympHeadache'], 'false');
    });
  });
}
