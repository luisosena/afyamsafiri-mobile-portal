import 'package:uuid/uuid.dart';
import '../../../../core/constants/dhis2_ids.dart';
import '../../../../core/services/dhis2_service.dart';
import '../../domain/entities/booking.dart';
import '../mappers/booking_mappers.dart';
import 'booking_datasource.dart';

const _uuid = Uuid();

class BookingDhis2DataSource implements BookingDataSource {
  BookingDhis2DataSource({required this.dhis2Service});

  final DHIS2Service dhis2Service;

  @override
  Future<Map<String, dynamic>> submitBooking(
    Map<String, dynamic> data,
  ) async {
    final bookingId = data['id'] as String? ?? _uuid.v4();
    final rawArrivalDate = data['arrivalDate'] as String?;
    final rawDob = data['dateOfBirth'] as String?;
    final activeSymptoms =
        (data['symptoms'] as List?)?.map((s) => s.toString()).toSet() ?? {};

    final symptoms = Booking.predefinedSymptoms.map((name) {
      return SymptomEntry(name: name, value: activeSymptoms.contains(name));
    }).toList();

    final booking = Booking(
      id: bookingId,
      passportNumber: data['passportNumber'] as String? ?? '',
      portOfEntry: data['portOfEntry'] as String? ?? '',
      arrivalDate:
          rawArrivalDate != null ? DateTime.tryParse(rawArrivalDate) : null,
      firstName: data['firstName'] as String? ?? '',
      middleName: data['middleName'] as String? ?? '',
      surname: data['surname'] as String? ?? '',
      gender: data['gender'] as String? ?? '',
      dateOfBirth: rawDob != null ? DateTime.tryParse(rawDob) : null,
      nationality: data['nationality'] as String? ?? '',
      vesselName: data['vesselName'] as String? ?? '',
      seatNumber: data['seatNumber'] as String? ?? '',
      purposeOfVisit: data['purposeOfVisit'] as String? ?? '',
      durationOfStay: data['durationOfStay'] as String? ?? '',
      localAddress: data['localAddress'] as String? ?? '',
      hotelName: data['hotelName'] as String? ?? '',
      localPhone: data['localPhone'] as String? ?? '',
      email: data['email'] as String? ?? '',
      journeyStartCountry: data['journeyStartCountry'] as String? ?? '',
      countriesVisitedCount: data['countriesVisitedCount'] as String? ?? '',
      symptoms: symptoms,
      additionalSymptoms: data['additionalSymptoms'] as String? ?? '',
      visitedOutbreakArea: data['visitedOutbreakArea'] as bool?,
      caredForSick: data['caredForSick'] as bool?,
      participatedInBurial: data['participatedInBurial'] as bool?,
      declarationAccepted: data['declarationAccepted'] as bool? ?? true,
    );

    final orgUnit = await _resolveOrgUnitUid(booking.portOfEntry);

    final tei = mapBookingToTEI(
      booking: booking,
      trackedEntityType: DHIS2IDs.trackedEntityType,
      orgUnit: orgUnit,
    );

    final enrollmentId =
        (tei.enrollments?.isNotEmpty == true ? tei.enrollments!.first.id : null) ??
            _uuid.v4();

    final travelEvent = mapBookingToTravelHistoryEvent(
      booking: booking,
      teiId: tei.id ?? bookingId,
      enrollmentId: enrollmentId,
      orgUnit: orgUnit,
    );

    final healthEvent = mapBookingToHealthDeclarationEvent(
      booking: booking,
      teiId: tei.id ?? bookingId,
      enrollmentId: enrollmentId,
      orgUnit: orgUnit,
    );

    final d2 = dhis2Service.d2;
    await d2.trackerModule.trackedEntityInstance.setData([tei]).save();
    if (tei.enrollments != null && tei.enrollments!.isNotEmpty) {
      await d2.trackerModule.enrollment.setData(tei.enrollments!).save();
    }
    await d2.trackerModule.event.setData([travelEvent, healthEvent]).save();

    final now = DateTime.now().toIso8601String();
    final refCode = 'TZ-${DateTime.now().millisecondsSinceEpoch}';

    return {
      'id': tei.id ?? bookingId,
      'referenceCode': refCode,
      'status': 'submitted',
      'createdAt': now,
      'updatedAt': now,
      ...data,
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getBookings() async {
    final d2 = dhis2Service.d2;
    final teis = await d2.trackerModule.trackedEntityInstance
        .where(attribute: 'trackedEntityType', value: DHIS2IDs.trackedEntityType)
        .get();

    if (teis == null || teis.isEmpty) {
      return [];
    }

    final bookings = <Map<String, dynamic>>[];
    for (final tei in teis) {
      final attrMap = <String, String>{};
      if (tei.attributes != null) {
        for (final attr in tei.attributes!) {
          if (attr.attribute != null && attr.value != null) {
            attrMap[attr.attribute!] = attr.value!;
          }
        }
      }

      String status = 'submitted';
      if (tei.enrollments != null && tei.enrollments!.isNotEmpty) {
        final enrollment = tei.enrollments!.first;
        if (enrollment.status == 'CANCELLED') {
          status = 'cancelled';
        }
      }

      final id = tei.id ?? tei.trackedEntityInstance ?? '';
      final refSuffix = id.length > 8 ? id.substring(0, 8) : id;

      bookings.add({
        'id': id,
        'referenceCode': 'TZ-$refSuffix',
        'status': status,
        'passportNumber': '',
        'portOfEntry': tei.orgUnit ?? '',
        'arrivalDate': null,
        'firstName': attrMap[DHIS2IDs.firstNameAttr] ?? '',
        'middleName': attrMap[DHIS2IDs.middleNameAttr] ?? '',
        'surname': attrMap[DHIS2IDs.surnameAttr] ?? '',
        'gender': attrMap[DHIS2IDs.genderAttr] ?? '',
        'dateOfBirth': attrMap[DHIS2IDs.dateOfBirthAttr],
        'nationality': attrMap[DHIS2IDs.nationalityAttr] ?? '',
        'vesselName': attrMap[DHIS2IDs.vesselNameAttr] ?? '',
        'seatNumber': attrMap[DHIS2IDs.seatNumberAttr] ?? '',
        'purposeOfVisit': attrMap[DHIS2IDs.visitingPurposeAttr] ?? '',
        'durationOfStay': attrMap[DHIS2IDs.durationOfStayTzAttr] ?? '',
        'localAddress': attrMap[DHIS2IDs.physicalAddressAttr] ?? '',
        'hotelName': attrMap[DHIS2IDs.hotelNameAttr] ?? '',
        'localPhone': attrMap[DHIS2IDs.phoneNumberAttr] ?? '',
        'email': attrMap[DHIS2IDs.emailAttr] ?? '',
        'journeyStartCountry':
            attrMap[DHIS2IDs.countryJourneyStartedAttr] ?? '',
        'countriesVisitedCount':
            attrMap[DHIS2IDs.countriesVisitedCountAttr] ?? '',
        'createdAt': tei.created ?? DateTime.now().toIso8601String(),
        'updatedAt': tei.lastUpdated ?? DateTime.now().toIso8601String(),
      });
    }

    return bookings;
  }

  @override
  Future<void> cancelBooking(String bookingId) async {
    final d2 = dhis2Service.d2;
    final enrollments = await d2.trackerModule.enrollment
        .where(attribute: 'trackedEntityInstance', value: bookingId)
        .get();

    if (enrollments != null && enrollments.isNotEmpty) {
      for (final enrollment in enrollments) {
        enrollment.status = 'CANCELLED';
        enrollment.dirty = true;
        enrollment.synced = false;
      }
      await d2.trackerModule.enrollment.setData(enrollments).save();
    }
  }

  static const List<String> _defaultPortsOfEntry = [
    'Julius Nyerere International Airport',
    'Kilimanjaro International Airport',
    'Abeid Amani Karume International Airport',
    'Mwanza Airport',
    'Namanga Border Post',
    'Tunduma Border Post',
    'Horohoro Border Post',
    'Rusumo Border Post',
    'Dar es Salaam Port',
    'Tanga Port',
    'Mtwara Port',
    'Zanzibar Port',
  ];

  Future<String> _resolveOrgUnitUid(String portOfEntry) async {
    if (portOfEntry.trim().isEmpty) {
      return 'DEFAULT_OU';
    }
    try {
      final ous =
          await dhis2Service.d2.organisationUnitModule.organisationUnit.get();
      if (ous.isNotEmpty) {
        final target = portOfEntry.trim().toLowerCase();
        for (final ou in ous) {
          final ouId = ou.id?.toLowerCase();
          final ouDisplayName = ou.displayName?.trim().toLowerCase();
          final ouName = ou.name?.trim().toLowerCase();
          if ((ouId != null && ouId == target) ||
              (ouDisplayName != null && ouDisplayName == target) ||
              (ouName != null && ouName == target)) {
            if (ou.id != null && ou.id!.isNotEmpty) {
              return ou.id!;
            }
          }
        }
      }
    } catch (_) {
      // Fall back if query fails or DHIS2 is unreachable
    }
    return portOfEntry.isNotEmpty ? portOfEntry : 'DEFAULT_OU';
  }

  @override
  Future<List<String>> getPortsOfEntry() async {
    try {
      final ous =
          await dhis2Service.d2.organisationUnitModule.organisationUnit.get();
      if (ous.isNotEmpty) {
        final portNames = ous
            .map((ou) {
              final displayName = ou.displayName?.trim();
              if (displayName != null && displayName.isNotEmpty) {
                return displayName;
              }
              final name = ou.name?.trim();
              if (name != null && name.isNotEmpty) {
                return name;
              }
              return ou.id?.trim() ?? '';
            })
            .where((name) => name.isNotEmpty)
            .toSet()
            .toList()
          ..sort((a, b) => a.compareTo(b));
        if (portNames.isNotEmpty) {
          return portNames;
        }
      }
    } catch (_) {
      // Fallback to static list when offline or uninitialized
    }
    return _defaultPortsOfEntry;
  }

  @override
  Future<List<String>> getNationalities() async {
    return [
      'Tanzanian',
      'Kenyan',
      'Ugandan',
      'Rwandan',
      'Burundian',
      'South Sudanese',
      'Congolese (DRC)',
      'Ethiopian',
      'Somali',
      'Mozambican',
      'Malawian',
      'Zambian',
      'Zimbabwean',
      'South African',
      'Nigerian',
      'Ghanaian',
      'Indian',
      'Chinese',
      'American',
      'British',
      'German',
      'French',
      'Dutch',
      'Canadian',
      'Australian',
      'Other',
    ];
  }

  @override
  Future<List<String>> getCountries() async {
    return [
      'Afghanistan',
      'Albania',
      'Algeria',
      'Angola',
      'Argentina',
      'Australia',
      'Austria',
      'Bangladesh',
      'Belgium',
      'Benin',
      'Bolivia',
      'Botswana',
      'Brazil',
      'Burkina Faso',
      'Burundi',
      'Cambodia',
      'Cameroon',
      'Canada',
      'Central African Republic',
      'Chad',
      'Chile',
      'China',
      'Colombia',
      'Congo',
      'Costa Rica',
      'Croatia',
      'Cuba',
      'Cyprus',
      'Czech Republic',
      'DR Congo',
      'Denmark',
      'Djibouti',
      'Ecuador',
      'Egypt',
      'El Salvador',
      'Equatorial Guinea',
      'Eritrea',
      'Estonia',
      'Ethiopia',
      'Finland',
      'France',
      'Gabon',
      'Gambia',
      'Germany',
      'Ghana',
      'Greece',
      'Guatemala',
      'Guinea',
      'Guinea-Bissau',
      'Haiti',
      'Honduras',
      'Hungary',
      'India',
      'Indonesia',
      'Iran',
      'Iraq',
      'Ireland',
      'Israel',
      'Italy',
      'Ivory Coast',
      'Jamaica',
      'Japan',
      'Jordan',
      'Kazakhstan',
      'Kenya',
      'Kuwait',
      'Lebanon',
      'Lesotho',
      'Liberia',
      'Libya',
      'Madagascar',
      'Malawi',
      'Malaysia',
      'Mali',
      'Mauritania',
      'Mauritius',
      'Mexico',
      'Morocco',
      'Mozambique',
      'Myanmar',
      'Namibia',
      'Nepal',
      'Netherlands',
      'New Zealand',
      'Nicaragua',
      'Niger',
      'Nigeria',
      'North Korea',
      'Norway',
      'Oman',
      'Pakistan',
      'Palestine',
      'Panama',
      'Papua New Guinea',
      'Paraguay',
      'Peru',
      'Philippines',
      'Poland',
      'Portugal',
      'Qatar',
      'Romania',
      'Russia',
      'Rwanda',
      'Saudi Arabia',
      'Senegal',
      'Serbia',
      'Sierra Leone',
      'Singapore',
      'Somalia',
      'South Africa',
      'South Korea',
      'South Sudan',
      'Spain',
      'Sri Lanka',
      'Sudan',
      'Sweden',
      'Switzerland',
      'Syria',
      'Taiwan',
      'Thailand',
      'Togo',
      'Tunisia',
      'Turkey',
      'UAE',
      'Uganda',
      'Ukraine',
      'United Kingdom',
      'United States',
      'Uruguay',
      'Uzbekistan',
      'Venezuela',
      'Vietnam',
      'Yemen',
      'Zambia',
      'Zimbabwe',
    ];
  }

  @override
  Future<List<String>> getPurposesOfVisit() async {
    return [
      'Tourism',
      'Business',
      'Transit',
      'Diplomatic',
      'Study/Education',
      'Medical',
      'Employment',
      'Conference/Meeting',
      'Visiting Family/Friends',
      'NGO/Humanitarian',
      'Research',
      'Other',
    ];
  }
}
