import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/dhis2_ids.dart';
import '../../../../core/services/dhis2_service.dart';
import '../../../../core/services/mediator_service.dart';
import '../../../../core/utils/dhis2_uid.dart';
import '../../domain/entities/booking.dart';
import '../mappers/booking_mappers.dart';
import '../mappers/mediator_payload_mapper.dart';
import 'booking_datasource.dart';
import 'mediator_response_store.dart';

const _uuid = Uuid();

class BookingDhis2DataSource implements BookingDataSource {
  BookingDhis2DataSource({
    required this.dhis2Service,
    this.mediatorService,
    MediatorResponseStore? mediatorResponseStore,
  }) : _mediatorResponseStore = mediatorResponseStore ??
            MediatorResponseStore(
              databaseProvider: () async {
                try {
                  return await dhis2Service.d2.databaseInstance?.database;
                } catch (_) {
                  return null;
                }
              },
            );

  final DHIS2Service dhis2Service;

  /// Optional mediator service for dual-write.
  /// When provided, booking data is also POSTed to the mediator API
  /// (same pipeline as the web portal).
  final MediatorService? mediatorService;

  /// Persists mediator responses in the d2_touch database so booking details
  /// (bookingID, arrival date, passport, port-of-entry name) survive restarts.
  final MediatorResponseStore _mediatorResponseStore;

  /// In-memory cache of the Ports of Entry (display name → org-unit UID),
  /// fetched once per datasource lifetime via [DHIS2Service.fetchPortsOfEntry].
  /// `null` until the first lookup; the curated [DHIS2IDs.portOfEntryUids] map
  /// is always merged in as an offline fallback.
  Map<String, String>? _portsOfEntryCache;

  /// Returns the Ports of Entry map (display name → UID), preferring a fresh
  /// server fetch and falling back to the curated offline map.
  Future<Map<String, String>> _portsOfEntry() async {
    if (_portsOfEntryCache == null) {
      Map<String, String> fetched = {};
      try {
        fetched = await dhis2Service.fetchPortsOfEntry();
      } catch (e) {
        debugPrint(
            '[BookingDS] fetchPortsOfEntry failed, using offline map: $e');
      }
      // Curated map first so a server fetch can only add/override, never
      // shrink the offline list.
      _portsOfEntryCache = {...DHIS2IDs.portOfEntryUids, ...fetched};
    }
    return _portsOfEntryCache!;
  }

  @override
  Future<Map<String, dynamic>> submitBooking(
    Map<String, dynamic> data,
  ) async {
    // The mediator payload `id` and the local TEI id must be the same value,
    // otherwise the dual-write creates a second record. Normalise here so the
    // mapper's DHIS2-UID fallback can never diverge from the saved TEI.
    final rawId = data['id'] as String?;
    final bookingId =
        (rawId != null && isDhis2Uid(rawId)) ? rawId : generateDhis2Uid();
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
      declarationAccepted: data['declarationAccepted'] as bool? ?? false,
    );

    final orgUnit = await _resolveOrgUnitUid(booking.portOfEntry);

    final tei = mapBookingToTEI(
      booking: booking,
      trackedEntityType: DHIS2IDs.trackedEntityType,
      orgUnit: orgUnit,
    );

    final enrollmentId = (tei.enrollments?.isNotEmpty == true
            ? tei.enrollments!.first.id
            : null) ??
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

    // Dual-write: also POST to the mediator API (non-fatal)
    Map<String, dynamic>? mediatorResult;
    if (mediatorService != null) {
      try {
        final mediatorPayload = mapBookingToMediatorPayload(
          booking: booking,
          orgUnitUid: orgUnit,
          teiId: tei.id ?? bookingId,
        );
        mediatorResult =
            await mediatorService!.postArrivalBooking(mediatorPayload);
        debugPrint(
            '[BookingDS] Mediator dual-write succeeded: $mediatorResult');
      } catch (e) {
        // Mediator failure is non-fatal — the SDK save already succeeded
        // and the data will sync to DHIS2 on the next sync cycle.
        debugPrint('[BookingDS] Mediator dual-write failed (non-fatal): $e');
      }
    }

    final now = DateTime.now().toIso8601String();
    final returnedBookingId = mediatorResult?['bookingID'] as String? ??
        mediatorResult?['uhcCode'] as String?;
    final returnedTeiId =
        mediatorResult?['id'] as String? ?? tei.id ?? bookingId;
    final refCode =
        returnedBookingId ?? 'TZ-${DateTime.now().millisecondsSinceEpoch}';

    final result = <String, dynamic>{
      ...data,
      if (mediatorResult != null) ...mediatorResult,
      'id': returnedTeiId,
      'bookingID': returnedBookingId ?? refCode,
      'referenceCode': refCode,
      'portOfEntryUid': orgUnit,
      'status': 'submitted',
      'createdAt': now,
      'updatedAt': now,
    };

    // Persist the full result (mediator response included) so the booking
    // history/details screens show the same data after an app restart —
    // the tracker tables alone don't carry bookingID, arrivalDate,
    // passportNumber, or the port-of-entry display name.
    await _mediatorResponseStore.save(returnedTeiId, result);

    return result;
  }

  @override
  Future<List<Map<String, dynamic>>> getBookings() async {
    final d2 = dhis2Service.d2;
    final teis = await d2.trackerModule.trackedEntityInstance
        .where(
            attribute: 'trackedEntityType', value: DHIS2IDs.trackedEntityType)
        .get();

    if (teis == null || teis.isEmpty) {
      return [];
    }

    // Mediator responses saved at submit time, keyed by TEI id. They carry
    // the fields the tracker tables don't (bookingID, arrivalDate,
    // passportNumber, port-of-entry display name).
    final savedResponses = await _mediatorResponseStore.getAll();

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
      final saved = savedResponses[id];

      bookings.add({
        'id': id,
        // Prefer the persisted mediator fields; fall back to TEI-derived
        // values for bookings saved before this store existed.
        if (saved?['bookingID'] != null) 'bookingID': saved!['bookingID'],
        if (saved?['uhcCode'] != null) 'uhcCode': saved!['uhcCode'],
        'referenceCode': saved?['referenceCode'] as String? ?? 'TZ-$refSuffix',
        // TEI-derived status wins so cancellations are reflected even though
        // the saved response still says "submitted".
        'status': status,
        'passportNumber': saved?['passportNumber'] as String? ?? '',
        'portOfEntry': saved?['portOfEntry'] as String? ?? tei.orgUnit ?? '',
        'portOfEntryUid': tei.orgUnit ?? '',
        'arrivalDate': saved?['arrivalDate'],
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

  /// Resolves a port-of-entry display name to its DHIS2 organisation unit UID.
  ///
  /// The mediator expects `portOfEntry`/`registrationCenter` as UIDs (the web
  /// portal sends values like `FYKDsKg1ePs`). Resolution uses the Ports of Entry
  /// map (server-fetched, with the curated offline fallback) — not the whole
  /// org-unit tree. Throws instead of falling back to the raw label when the
  /// name cannot be resolved, since sending a display name makes the mediator
  /// reject the booking.
  Future<String> _resolveOrgUnitUid(String portOfEntry) async {
    final target = portOfEntry.trim();
    if (target.isEmpty) {
      throw StateError(
        'Port of entry is required to submit an arrival booking.',
      );
    }

    // Already a UID? Pass straight through.
    if (isDhis2Uid(target)) {
      return target;
    }

    final ports = await _portsOfEntry();
    final needle = target.toLowerCase();
    for (final entry in ports.entries) {
      if (entry.key.trim().toLowerCase() == needle ||
          entry.value.trim().toLowerCase() == needle) {
        return entry.value;
      }
    }

    throw StateError(
      'Could not resolve port of entry "$target" to a DHIS2 organisation '
      'unit UID. Select a valid port of entry and try again.',
    );
  }

  @override
  Future<List<String>> getPortsOfEntry() async {
    final ports = await _portsOfEntry();
    final names = ports.keys.toSet().toList()..sort((a, b) => a.compareTo(b));
    return names;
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
