import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:d2_touch/d2_touch.dart';
import 'package:d2_touch/modules/data/tracker/entities/tracked-entity.entity.dart';
import 'package:d2_touch/modules/data/tracker/entities/tracked_entity_attribute_value.entity.dart';
import 'package:d2_touch/modules/data/tracker/entities/enrollment.entity.dart';
import 'package:d2_touch/modules/data/tracker/entities/event.entity.dart';
import 'package:d2_touch/modules/data/tracker/tracked_entity_instance.module.dart';
import 'package:d2_touch/modules/data/tracker/queries/tracked_entity_instance.query.dart';
import 'package:d2_touch/modules/data/tracker/queries/enrollment.query.dart';
import 'package:d2_touch/modules/data/tracker/queries/event.query.dart';
import 'package:afyamsafiri/core/constants/dhis2_ids.dart';
import 'package:afyamsafiri/core/services/dhis2_service.dart';
import 'package:afyamsafiri/core/services/mediator_service.dart';
import 'package:afyamsafiri/features/booking/data/datasources/booking_dhis2_datasource.dart';
import 'package:afyamsafiri/features/booking/data/datasources/mediator_response_store.dart';

class MockDHIS2Service extends Mock implements DHIS2Service {}

class MockMediatorService extends Mock implements MediatorService {}

class MockD2Touch extends Mock implements D2Touch {}

class MockTrackedEntityInstanceModule extends Mock
    implements TrackedEntityInstanceModule {}

class MockTrackedEntityInstanceQuery extends Mock
    implements TrackedEntityInstanceQuery {}

class MockEnrollmentQuery extends Mock implements EnrollmentQuery {}

class MockEventQuery extends Mock implements EventQuery {}

void main() {
  late MockDHIS2Service mockDHIS2Service;
  late MockD2Touch mockD2Touch;
  late MockTrackedEntityInstanceModule mockTrackerModule;
  late MockTrackedEntityInstanceQuery mockTeiQuery;
  late MockEnrollmentQuery mockEnrollmentQuery;
  late MockEventQuery mockEventQuery;
  late BookingDhis2DataSource dataSource;

  setUpAll(() {
    registerFallbackValue(<TrackedEntityInstance>[]);
    registerFallbackValue(<Enrollment>[]);
    registerFallbackValue(<Event>[]);
    sqfliteFfiInit();
  });

  setUp(() {
    mockDHIS2Service = MockDHIS2Service();
    mockD2Touch = MockD2Touch();
    mockTrackerModule = MockTrackedEntityInstanceModule();
    mockTeiQuery = MockTrackedEntityInstanceQuery();
    mockEnrollmentQuery = MockEnrollmentQuery();
    mockEventQuery = MockEventQuery();

    when(() => mockDHIS2Service.d2).thenReturn(mockD2Touch);
    when(() => mockD2Touch.trackerModule).thenReturn(mockTrackerModule);
    when(() => mockTrackerModule.trackedEntityInstance)
        .thenReturn(mockTeiQuery);
    when(() => mockTrackerModule.enrollment).thenReturn(mockEnrollmentQuery);
    when(() => mockTrackerModule.event).thenReturn(mockEventQuery);
    // Ports of entry are now resolved via DHIS2Service.fetchPortsOfEntry()
    // (group-filtered) merged over the curated offline map — not the org-unit
    // bulk table. Stub the fetch; individual tests can override it.
    when(() => mockDHIS2Service.fetchPortsOfEntry()).thenAnswer((_) async => {
          'Julius Nyerere International Airport': 'JNIA_UID_123',
        });

    dataSource = BookingDhis2DataSource(dhis2Service: mockDHIS2Service);
  });

  group('BookingDhis2DataSource', () {
    final sampleBookingData = <String, dynamic>{
      'id': 'booking0001',
      'passportNumber': 'A12345678',
      'portOfEntry': 'Julius Nyerere International Airport',
      'arrivalDate': '2026-10-01T00:00:00.000',
      'firstName': 'John',
      'middleName': 'K',
      'surname': 'Doe',
      'gender': 'Male',
      'dateOfBirth': '1990-01-01T00:00:00.000',
      'nationality': 'Tanzanian',
      'vesselName': 'Flight 101',
      'seatNumber': '12B',
      'purposeOfVisit': 'Tourism',
      'durationOfStay': '14',
      'localAddress': '123 Dar Street',
      'hotelName': 'Hotel TZ',
      'localPhone': '+255700000000',
      'email': 'john.doe@example.com',
      'journeyStartCountry': 'Kenya',
      'countriesVisitedCount': '1',
      'symptoms': ['Fever/chills'],
      'additionalSymptoms': 'None',
      'visitedOutbreakArea': false,
      'caredForSick': false,
      'participatedInBurial': false,
      'declarationAccepted': true,
    };

    group('submitBooking', () {
      test(
          'persists TEI, enrollment, and events to tracker module and returns booking map',
          () async {
        when(() => mockTeiQuery.setData(any())).thenReturn(mockTeiQuery);
        when(() => mockTeiQuery.save()).thenAnswer((_) async => 1);

        when(() => mockEnrollmentQuery.setData(any()))
            .thenReturn(mockEnrollmentQuery);
        when(() => mockEnrollmentQuery.save()).thenAnswer((_) async => 1);

        when(() => mockEventQuery.setData(any())).thenReturn(mockEventQuery);
        when(() => mockEventQuery.save()).thenAnswer((_) async => 2);

        final result = await dataSource.submitBooking(sampleBookingData);

        expect(result['id'], 'booking0001');
        expect(result['status'], 'submitted');
        expect(result['referenceCode'], startsWith('TZ-'));
        expect(result['firstName'], 'John');
        expect(result['surname'], 'Doe');

        verify(() => mockTeiQuery.setData(any())).called(1);
        verify(() => mockTeiQuery.save()).called(1);
        verify(() => mockEnrollmentQuery.setData(any())).called(1);
        verify(() => mockEnrollmentQuery.save()).called(1);
        verify(() => mockEventQuery.setData(any())).called(1);
        verify(() => mockEventQuery.save()).called(1);
      });

      test('normalises a non-UID id so TEI and mediator payload share one id',
          () async {
        when(() => mockTeiQuery.setData(any())).thenReturn(mockTeiQuery);
        when(() => mockTeiQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEnrollmentQuery.setData(any()))
            .thenReturn(mockEnrollmentQuery);
        when(() => mockEnrollmentQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEventQuery.setData(any())).thenReturn(mockEventQuery);
        when(() => mockEventQuery.save()).thenAnswer((_) async => 2);

        final mockMediator = MockMediatorService();
        Map<String, dynamic>? sent;
        when(() => mockMediator.postArrivalBooking(any()))
            .thenAnswer((invocation) async {
          sent = invocation.positionalArguments.first as Map<String, dynamic>;
          return {'status': 'ok'};
        });

        final dsWithMediator = BookingDhis2DataSource(
          dhis2Service: mockDHIS2Service,
          mediatorService: mockMediator,
        );

        final result = await dsWithMediator.submitBooking({
          ...sampleBookingData,
          'id': 'not-a-dhis2-uid',
        });

        final capturedTeis = verify(() => mockTeiQuery.setData(captureAny()))
            .captured
            .single as List<TrackedEntityInstance>;
        final teiId = capturedTeis.first.id;

        expect(teiId, matches(RegExp(r'^[a-zA-Z][a-zA-Z0-9]{10}$')));
        expect(sent!['id'], teiId);
        expect(result['id'], teiId);
      });

      test('resolves portOfEntry display name to Org Unit UID when matched',
          () async {
        // setUp stubs fetchPortsOfEntry() to map
        // 'Julius Nyerere International Airport' -> 'JNIA_UID_123'.
        when(() => mockTeiQuery.setData(any())).thenReturn(mockTeiQuery);
        when(() => mockTeiQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEnrollmentQuery.setData(any()))
            .thenReturn(mockEnrollmentQuery);
        when(() => mockEnrollmentQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEventQuery.setData(any())).thenReturn(mockEventQuery);
        when(() => mockEventQuery.save()).thenAnswer((_) async => 2);

        final result = await dataSource.submitBooking(sampleBookingData);

        final capturedTeis = verify(() => mockTeiQuery.setData(captureAny()))
            .captured
            .single as List<TrackedEntityInstance>;
        expect(capturedTeis.first.orgUnit, 'JNIA_UID_123');
        expect(capturedTeis.first.enrollments?.first.orgUnit, 'JNIA_UID_123');

        final capturedEvents =
            verify(() => mockEventQuery.setData(captureAny())).captured.single
                as List<Event>;
        expect(capturedEvents.first.orgUnit, 'JNIA_UID_123');
        expect(capturedEvents.last.orgUnit, 'JNIA_UID_123');

        // Feeds the QR payload's portOfEntry field.
        expect(result['portOfEntryUid'], 'JNIA_UID_123');
      });

      test('throws instead of leaking a display name when no Org Unit matches',
          () async {
        // No server ports and the sample name is not in the curated offline
        // map, so resolution fails.
        when(() => mockDHIS2Service.fetchPortsOfEntry())
            .thenAnswer((_) async => {});
        when(() => mockTeiQuery.setData(any())).thenReturn(mockTeiQuery);
        when(() => mockTeiQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEnrollmentQuery.setData(any()))
            .thenReturn(mockEnrollmentQuery);
        when(() => mockEnrollmentQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEventQuery.setData(any())).thenReturn(mockEventQuery);
        when(() => mockEventQuery.save()).thenAnswer((_) async => 2);

        await expectLater(
          dataSource.submitBooking(sampleBookingData),
          throwsA(isA<StateError>()),
        );
      });

      test('accepts an already-formed DHIS2 UID as portOfEntry', () async {
        // A valid UID passes straight through without a ports lookup.
        when(() => mockTeiQuery.setData(any())).thenReturn(mockTeiQuery);
        when(() => mockTeiQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEnrollmentQuery.setData(any()))
            .thenReturn(mockEnrollmentQuery);
        when(() => mockEnrollmentQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEventQuery.setData(any())).thenReturn(mockEventQuery);
        when(() => mockEventQuery.save()).thenAnswer((_) async => 2);

        final result = await dataSource.submitBooking({
          ...sampleBookingData,
          'portOfEntry': 'FYKDsKg1ePs',
        });

        expect(result['status'], 'submitted');
        final capturedTeis = verify(() => mockTeiQuery.setData(captureAny()))
            .captured
            .single as List<TrackedEntityInstance>;
        expect(capturedTeis.first.orgUnit, 'FYKDsKg1ePs');
      });

      test(
          'calls mediatorService.postArrivalBooking when mediatorService is provided',
          () async {
        final mockMediator = MockMediatorService();
        when(() => mockMediator.postArrivalBooking(any()))
            .thenAnswer((_) async => {'status': 'ok'});

        final dsWithMediator = BookingDhis2DataSource(
          dhis2Service: mockDHIS2Service,
          mediatorService: mockMediator,
        );

        when(() => mockTeiQuery.setData(any())).thenReturn(mockTeiQuery);
        when(() => mockTeiQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEnrollmentQuery.setData(any()))
            .thenReturn(mockEnrollmentQuery);
        when(() => mockEnrollmentQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEventQuery.setData(any())).thenReturn(mockEventQuery);
        when(() => mockEventQuery.save()).thenAnswer((_) async => 2);

        final result = await dsWithMediator.submitBooking(sampleBookingData);
        expect(result['status'], 'submitted');
        verify(() => mockMediator.postArrivalBooking(any())).called(1);
      });

      test('uses mediator bookingID directly when returned', () async {
        final mockMediator = MockMediatorService();
        when(() => mockMediator.postArrivalBooking(any()))
            .thenAnswer((_) async => {
                  'id': 'Amufic9mgxx',
                  'bookingID': 'TSFA20260924609863',
                  'uhcCode': 'TSFA20260924609863',
                  'firstName': 'John',
                  'surname': 'User',
                });

        final dsWithMediator = BookingDhis2DataSource(
          dhis2Service: mockDHIS2Service,
          mediatorService: mockMediator,
        );

        when(() => mockTeiQuery.setData(any())).thenReturn(mockTeiQuery);
        when(() => mockTeiQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEnrollmentQuery.setData(any()))
            .thenReturn(mockEnrollmentQuery);
        when(() => mockEnrollmentQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEventQuery.setData(any())).thenReturn(mockEventQuery);
        when(() => mockEventQuery.save()).thenAnswer((_) async => 2);

        final result = await dsWithMediator.submitBooking(sampleBookingData);

        expect(result['bookingID'], 'TSFA20260924609863');
        expect(result['referenceCode'], 'TSFA20260924609863');
        expect(result['id'], 'Amufic9mgxx');
        expect(result['status'], 'submitted');
      });

      test('uses mediator uhcCode as bookingID when bookingID is absent',
          () async {
        final mockMediator = MockMediatorService();
        when(() => mockMediator.postArrivalBooking(any()))
            .thenAnswer((_) async => {
                  'id': 'Amufic9mgxx',
                  'uhcCode': 'TSFA20260924609863',
                  'firstName': 'John',
                });

        final dsWithMediator = BookingDhis2DataSource(
          dhis2Service: mockDHIS2Service,
          mediatorService: mockMediator,
        );

        when(() => mockTeiQuery.setData(any())).thenReturn(mockTeiQuery);
        when(() => mockTeiQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEnrollmentQuery.setData(any()))
            .thenReturn(mockEnrollmentQuery);
        when(() => mockEnrollmentQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEventQuery.setData(any())).thenReturn(mockEventQuery);
        when(() => mockEventQuery.save()).thenAnswer((_) async => 2);

        final result = await dsWithMediator.submitBooking(sampleBookingData);

        expect(result['bookingID'], 'TSFA20260924609863');
        expect(result['referenceCode'], 'TSFA20260924609863');
      });

      test('mediator failure is non-fatal and submitBooking still succeeds',
          () async {
        final mockMediator = MockMediatorService();
        when(() => mockMediator.postArrivalBooking(any()))
            .thenThrow(Exception('Mediator 500 error'));

        final dsWithMediator = BookingDhis2DataSource(
          dhis2Service: mockDHIS2Service,
          mediatorService: mockMediator,
        );

        when(() => mockTeiQuery.setData(any())).thenReturn(mockTeiQuery);
        when(() => mockTeiQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEnrollmentQuery.setData(any()))
            .thenReturn(mockEnrollmentQuery);
        when(() => mockEnrollmentQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEventQuery.setData(any())).thenReturn(mockEventQuery);
        when(() => mockEventQuery.save()).thenAnswer((_) async => 2);

        final result = await dsWithMediator.submitBooking(sampleBookingData);
        expect(result['status'], 'submitted');
        verify(() => mockMediator.postArrivalBooking(any())).called(1);
      });
    });

    group('getBookings', () {
      test('queries TEIs and maps them to booking maps', () async {
        final tei = TrackedEntityInstance(
          id: 'tei-001',
          trackedEntityInstance: 'tei-001',
          orgUnit: 'Julius Nyerere International Airport',
          trackedEntityType: DHIS2IDs.trackedEntityType,
          dirty: false,
          attributes: [
            TrackedEntityAttributeValue(
              id: 'tei-001_${DHIS2IDs.firstNameAttr}',
              attribute: DHIS2IDs.firstNameAttr,
              value: 'Jane',
              dirty: false,
              trackedEntityInstance: 'tei-001',
            ),
            TrackedEntityAttributeValue(
              id: 'tei-001_${DHIS2IDs.surnameAttr}',
              attribute: DHIS2IDs.surnameAttr,
              value: 'Smith',
              dirty: false,
              trackedEntityInstance: 'tei-001',
            ),
            TrackedEntityAttributeValue(
              id: 'tei-001_${DHIS2IDs.nationalityAttr}',
              attribute: DHIS2IDs.nationalityAttr,
              value: 'Kenyan',
              dirty: false,
              trackedEntityInstance: 'tei-001',
            ),
          ],
          enrollments: [
            Enrollment(
              id: 'enr-001',
              trackedEntityInstance: 'tei-001',
              trackedEntityType: DHIS2IDs.trackedEntityType,
              orgUnit: 'Julius Nyerere International Airport',
              program: DHIS2IDs.program,
              status: 'ACTIVE',
              dirty: false,
            ),
          ],
        );

        when(() => mockTeiQuery.where(
              attribute: 'trackedEntityType',
              value: DHIS2IDs.trackedEntityType,
            )).thenReturn(mockTeiQuery);
        when(() => mockTeiQuery.get()).thenAnswer((_) async => [tei]);

        final bookings = await dataSource.getBookings();

        expect(bookings.length, 1);
        expect(bookings.first['id'], 'tei-001');
        expect(bookings.first['firstName'], 'Jane');
        expect(bookings.first['surname'], 'Smith');
        expect(bookings.first['nationality'], 'Kenyan');
        expect(bookings.first['status'], 'submitted');
      });

      test('maps cancelled enrollment status correctly', () async {
        final tei = TrackedEntityInstance(
          id: 'tei-002',
          trackedEntityInstance: 'tei-002',
          orgUnit: 'Dar es Salaam Port',
          trackedEntityType: DHIS2IDs.trackedEntityType,
          dirty: false,
          attributes: [],
          enrollments: [
            Enrollment(
              id: 'enr-002',
              trackedEntityInstance: 'tei-002',
              trackedEntityType: DHIS2IDs.trackedEntityType,
              orgUnit: 'Dar es Salaam Port',
              program: DHIS2IDs.program,
              status: 'CANCELLED',
              dirty: false,
            ),
          ],
        );

        when(() => mockTeiQuery.where(
              attribute: 'trackedEntityType',
              value: DHIS2IDs.trackedEntityType,
            )).thenReturn(mockTeiQuery);
        when(() => mockTeiQuery.get()).thenAnswer((_) async => [tei]);

        final bookings = await dataSource.getBookings();

        expect(bookings.length, 1);
        expect(bookings.first['status'], 'cancelled');
      });

      test('returns empty list when no TEIs are found', () async {
        when(() => mockTeiQuery.where(
              attribute: 'trackedEntityType',
              value: DHIS2IDs.trackedEntityType,
            )).thenReturn(mockTeiQuery);
        when(() => mockTeiQuery.get()).thenAnswer((_) async => []);

        final bookings = await dataSource.getBookings();

        expect(bookings, isEmpty);
      });
    });

    group('cancelBooking', () {
      test('updates enrollment status to CANCELLED and saves', () async {
        final enrollment = Enrollment(
          id: 'enr-001',
          trackedEntityInstance: 'tei-001',
          trackedEntityType: DHIS2IDs.trackedEntityType,
          orgUnit: 'Julius Nyerere International Airport',
          program: DHIS2IDs.program,
          status: 'ACTIVE',
          dirty: false,
        );

        when(() => mockEnrollmentQuery.where(
              attribute: 'trackedEntityInstance',
              value: 'tei-001',
            )).thenReturn(mockEnrollmentQuery);
        when(() => mockEnrollmentQuery.get())
            .thenAnswer((_) async => [enrollment]);
        when(() => mockEnrollmentQuery.setData(any()))
            .thenReturn(mockEnrollmentQuery);
        when(() => mockEnrollmentQuery.save()).thenAnswer((_) async => 1);

        await dataSource.cancelBooking('tei-001');

        expect(enrollment.status, 'CANCELLED');
        expect(enrollment.dirty, true);
        expect(enrollment.synced, false);
        verify(() => mockEnrollmentQuery.setData([enrollment])).called(1);
        verify(() => mockEnrollmentQuery.save()).called(1);
      });
    });

    group('mediator response persistence', () {
      late Database db;
      late MediatorResponseStore store;
      late BookingDhis2DataSource dsWithStore;

      setUp(() async {
        db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
        store = MediatorResponseStore(databaseProvider: () async => db);
        dsWithStore = BookingDhis2DataSource(
          dhis2Service: mockDHIS2Service,
          mediatorResponseStore: store,
        );
      });

      tearDown(() async {
        await db.close();
      });

      void stubTrackerSaves() {
        when(() => mockTeiQuery.setData(any())).thenReturn(mockTeiQuery);
        when(() => mockTeiQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEnrollmentQuery.setData(any()))
            .thenReturn(mockEnrollmentQuery);
        when(() => mockEnrollmentQuery.save()).thenAnswer((_) async => 1);
        when(() => mockEventQuery.setData(any())).thenReturn(mockEventQuery);
        when(() => mockEventQuery.save()).thenAnswer((_) async => 2);
      }

      TrackedEntityInstance buildTei(String id,
          {String orgUnit = 'JNIA_UID_123',
          String enrollmentStatus = 'ACTIVE'}) {
        return TrackedEntityInstance(
          id: id,
          trackedEntityInstance: id,
          orgUnit: orgUnit,
          trackedEntityType: DHIS2IDs.trackedEntityType,
          dirty: false,
          attributes: [
            TrackedEntityAttributeValue(
              id: '${id}_${DHIS2IDs.firstNameAttr}',
              attribute: DHIS2IDs.firstNameAttr,
              value: 'John',
              dirty: false,
              trackedEntityInstance: id,
            ),
            TrackedEntityAttributeValue(
              id: '${id}_${DHIS2IDs.surnameAttr}',
              attribute: DHIS2IDs.surnameAttr,
              value: 'Doe',
              dirty: false,
              trackedEntityInstance: id,
            ),
          ],
          enrollments: [
            Enrollment(
              id: 'enr-$id',
              trackedEntityInstance: id,
              trackedEntityType: DHIS2IDs.trackedEntityType,
              orgUnit: orgUnit,
              program: DHIS2IDs.program,
              status: enrollmentStatus,
              dirty: false,
            ),
          ],
        );
      }

      void stubTeiQuery(List<TrackedEntityInstance> teis) {
        when(() => mockTeiQuery.where(
              attribute: 'trackedEntityType',
              value: DHIS2IDs.trackedEntityType,
            )).thenReturn(mockTeiQuery);
        when(() => mockTeiQuery.get()).thenAnswer((_) async => teis);
      }

      test('submitBooking persists the result map keyed by TEI id', () async {
        stubTrackerSaves();

        final result = await dsWithStore.submitBooking(sampleBookingData);

        final saved = await store.getAll();
        expect(saved.keys, contains(result['id']));
        final row = saved[result['id']]!;
        expect(row['bookingID'], result['bookingID']);
        expect(row['referenceCode'], result['referenceCode']);
        expect(row['passportNumber'], 'A12345678');
        expect(row['portOfEntry'], 'Julius Nyerere International Airport');
        expect(row['arrivalDate'], '2026-10-01T00:00:00.000');
      });

      test('getBookings merges saved mediator fields over TEI data', () async {
        stubTeiQuery([buildTei('tei-001')]);
        await store.save('tei-001', {
          'bookingID': 'TSFA20260924609863',
          'uhcCode': 'TSFA20260924609863',
          'referenceCode': 'TSFA20260924609863',
          'passportNumber': 'A12345678',
          'portOfEntry': 'Julius Nyerere International Airport',
          'arrivalDate': '2026-10-01T00:00:00.000',
          'status': 'submitted',
        });

        final bookings = await dsWithStore.getBookings();

        expect(bookings.length, 1);
        final b = bookings.first;
        expect(b['bookingID'], 'TSFA20260924609863');
        expect(b['referenceCode'], 'TSFA20260924609863');
        expect(b['passportNumber'], 'A12345678');
        // Display name from the saved response, UID from the TEI orgUnit.
        expect(b['portOfEntry'], 'Julius Nyerere International Airport');
        expect(b['portOfEntryUid'], 'JNIA_UID_123');
        expect(b['arrivalDate'], '2026-10-01T00:00:00.000');
        // TEI attributes still provide traveler info.
        expect(b['firstName'], 'John');
        expect(b['surname'], 'Doe');
      });

      test('getBookings keeps TEI-derived cancelled status over saved response',
          () async {
        stubTeiQuery([buildTei('tei-001', enrollmentStatus: 'CANCELLED')]);
        await store.save('tei-001', {
          'bookingID': 'TSFA20260924609863',
          'referenceCode': 'TSFA20260924609863',
          'status': 'submitted',
        });

        final bookings = await dsWithStore.getBookings();

        expect(bookings.first['status'], 'cancelled');
        expect(bookings.first['bookingID'], 'TSFA20260924609863');
      });

      test('getBookings falls back to TEI-derived values when nothing saved',
          () async {
        stubTeiQuery([buildTei('tei-001')]);

        final bookings = await dsWithStore.getBookings();

        final b = bookings.first;
        expect(b['referenceCode'], 'TZ-tei-001');
        expect(b['bookingID'], isNull);
        expect(b['passportNumber'], '');
        expect(b['portOfEntry'], 'JNIA_UID_123');
        expect(b['arrivalDate'], isNull);
      });
    });

    group('reference dropdowns', () {
      test('getPortsOfEntry returns sorted names from the server fetch',
          () async {
        when(() => mockDHIS2Service.fetchPortsOfEntry()).thenAnswer(
          (_) async => {
            'Zanzibar Port': 'ou-2',
            'Arusha Border Post': 'ou-1',
            'Namanga One Stop Border Post': 'ou-3',
          },
        );

        final ports = await dataSource.getPortsOfEntry();

        // Server names are merged over the curated offline map; the three
        // fetched names must be present and the overall list sorted.
        expect(
          ports,
          containsAll(<String>[
            'Arusha Border Post',
            'Namanga One Stop Border Post',
            'Zanzibar Port',
          ]),
        );
        final sorted = List<String>.from(ports)..sort((a, b) => a.compareTo(b));
        expect(ports, sorted);
      });

      test('getPortsOfEntry falls back to curated map when fetch returns empty',
          () async {
        when(() => mockDHIS2Service.fetchPortsOfEntry())
            .thenAnswer((_) async => {});

        final ports = await dataSource.getPortsOfEntry();

        expect(ports, isNotEmpty);
        expect(ports, contains('Mwanza Airport'));
        expect(ports.length, DHIS2IDs.portOfEntryUids.length);
      });

      test('getPortsOfEntry falls back to curated map when fetch throws',
          () async {
        when(() => mockDHIS2Service.fetchPortsOfEntry())
            .thenThrow(Exception('network error'));

        final ports = await dataSource.getPortsOfEntry();

        expect(ports, isNotEmpty);
        expect(ports, contains('Mwanza Airport'));
        expect(ports.length, DHIS2IDs.portOfEntryUids.length);
      });

      test('getNationalities returns non-empty list', () async {
        final nationalities = await dataSource.getNationalities();
        expect(nationalities, isNotEmpty);
        expect(nationalities, contains('Tanzanian'));
      });

      test('getCountries returns non-empty list', () async {
        final countries = await dataSource.getCountries();
        expect(countries, isNotEmpty);
        expect(countries, contains('Kenya'));
      });

      test('getPurposesOfVisit returns non-empty list', () async {
        final purposes = await dataSource.getPurposesOfVisit();
        expect(purposes, isNotEmpty);
        expect(purposes, contains('Tourism'));
      });
    });
  });
}
