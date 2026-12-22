import '../../../../core/constants/country_codes.dart';
import '../../../../core/constants/dhis2_ids.dart';
import '../../../../core/utils/dhis2_uid.dart';
import '../../domain/entities/booking.dart';

/// Maps a [Booking] entity to the flat JSON payload expected by the mediator
/// API (`/mediator/api/arrivalBooking`).
///
/// The payload is a one-to-one mirror of the web portal request body: same key
/// set, same key order, same value types. Optional travel/arrival fields are
/// omitted while empty and added back once populated.
Map<String, dynamic> mapBookingToMediatorPayload({
  required Booking booking,
  required String orgUnitUid,
  String? teiId,
}) {
  final arrivalDateStr = booking.arrivalDate != null
      ? booking.arrivalDate!.toIso8601String().split('T').first
      : '';
  final dobStr = booking.dateOfBirth != null
      ? booking.dateOfBirth!.toIso8601String().split('T').first
      : '';
  final id = isDhis2Uid(teiId) ? teiId! : generateDhis2Uid();
  final journeyStartedCode = toCountryCode(booking.journeyStartCountry);

  final symptomKeyMap = <String, String>{
    'Fever/chills': 'symptmFever',
    'Joint/Muscle pain': 'sympMusclePain',
    'Swollen glands': 'sympSwollenGlands',
    'Nausea/vomiting': 'sympVomiting',
    'Coughing/Shortness breathing': 'sympDifficultBreathing',
    'Skin Rash': 'sympSkinRash',
    'Jaundice': 'sympJaundice',
    'General Body Weakness': 'sympBodyWeakness',
    'Headache': 'sympHeadache',
    'Loss of appetite': 'sympLossAppetite',
    'Chest pain': 'sympChestPain',
    'Diarrhea': 'sympDiarrhea',
    'Unusual bleeding': 'sympUnusualBleeding',
    'Flu like symptoms': 'sympFlu',
    'Difficulty in swallowing': 'sympDifficultSwallowing',
    'Chills': 'sympChills',
    'Paralysis': 'sympParalysis',
  };

  final symptomValueMap = {for (final s in booking.symptoms) s.name: s.value};

  final payload = <String, dynamic>{
    'id': id,
    'firstName': booking.firstName,
    'middleName': booking.middleName,
    'surname': booking.surname,
    'gender': booking.gender,
    'email': booking.email,
    'phoneNumber': booking.localPhone,
    'dateOfBirth': dobStr,
    'nationality': booking.nationality,
    'identifiers': [
      {
        'type': 'PASSPORT_NUMBER',
        'value': booking.passportNumber,
      },
    ],
    'portOfEntry': orgUnitUid,
    'registrationCenter': orgUnitUid,
    'arrivalDate': arrivalDateStr,
    'countriesVisited': <dynamic>[],
    DHIS2IDs.passportNumberAttr: booking.passportNumber,
    DHIS2IDs.firstNameAttr: booking.firstName,
    DHIS2IDs.middleNameAttr: booking.middleName,
    DHIS2IDs.surnameAttr: booking.surname,
    DHIS2IDs.genderAttr: booking.gender,
    DHIS2IDs.dateOfBirthAttr: dobStr,
    DHIS2IDs.nationalityAttr: booking.nationality,
    'visitingPurpose': booking.purposeOfVisit,
    DHIS2IDs.phoneNumberAttr: booking.localPhone,
    DHIS2IDs.emailAttr: booking.email,
    DHIS2IDs.countryJourneyStartedAttr: journeyStartedCode,
  };

  for (final entry in symptomKeyMap.entries) {
    payload[entry.value] = (symptomValueMap[entry.key] == true).toString();
  }

  payload['exposureVisitedOutbreakArea'] =
      (booking.visitedOutbreakArea == true).toString();
  payload['exposureCareForSick'] = (booking.caredForSick == true).toString();
  payload['exposureParticipateBurial'] =
      (booking.participatedInBurial == true).toString();
  payload['declareTsf'] = booking.declarationAccepted;
  payload['countryJourneyStarted'] = journeyStartedCode;
  payload['passportNumber'] = booking.passportNumber;

  _addPair(payload, 'vesselName', DHIS2IDs.vesselNameAttr, booking.vesselName);
  _addPair(payload, 'seatNumber', DHIS2IDs.seatNumberAttr, booking.seatNumber);
  _addPair(payload, 'durationOfStay', DHIS2IDs.durationOfStayTzAttr,
      booking.durationOfStay);
  _addPair(payload, 'physicalAddress', DHIS2IDs.physicalAddressAttr,
      booking.localAddress);
  _addPair(payload, 'hotelName', DHIS2IDs.hotelNameAttr, booking.hotelName);
  _addPair(payload, 'countriesVisitedCount', DHIS2IDs.countriesVisitedCountAttr,
      booking.countriesVisitedCount);
  _addPair(payload, 'otherSymptoms', DHIS2IDs.otherSymptomsDE,
      booking.additionalSymptoms);

  return payload;
}

void _addPair(
  Map<String, dynamic> payload,
  String humanKey,
  String uidKey,
  String value,
) {
  if (value.trim().isEmpty) return;
  payload[humanKey] = value;
  payload[uidKey] = value;
}
