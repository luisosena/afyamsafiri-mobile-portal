import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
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
import 'package:afyamsafiri/features/booking/data/datasources/booking_dhis2_datasource.dart';

class MockDHIS2Service extends Mock implements DHIS2Service {}
class MockD2Touch extends Mock implements D2Touch {}
class MockTrackedEntityInstanceModule extends Mock implements TrackedEntityInstanceModule {}
class MockTrackedEntityInstanceQuery extends Mock implements TrackedEntityInstanceQuery {}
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
    when(() => mockTrackerModule.trackedEntityInstance).thenReturn(mockTeiQuery);
    when(() => mockTrackerModule.enrollment).thenReturn(mockEnrollmentQuery);
    when(() => mockTrackerModule.event).thenReturn(mockEventQuery);

    dataSource = BookingDhis2DataSource(dhis2Service: mockDHIS2Service);
  });

  group('BookingDhis2DataSource', () {
    final sampleBookingData = <String, dynamic>{
      'id': 'booking-001',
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
      test('persists TEI, enrollment, and events to tracker module and returns booking map', () async {
        when(() => mockTeiQuery.setData(any())).thenReturn(mockTeiQuery);
        when(() => mockTeiQuery.save()).thenAnswer((_) async => 1);

        when(() => mockEnrollmentQuery.setData(any())).thenReturn(mockEnrollmentQuery);
        when(() => mockEnrollmentQuery.save()).thenAnswer((_) async => 1);

        when(() => mockEventQuery.setData(any())).thenReturn(mockEventQuery);
        when(() => mockEventQuery.save()).thenAnswer((_) async => 2);

        final result = await dataSource.submitBooking(sampleBookingData);

        expect(result['id'], 'booking-001');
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
        when(() => mockEnrollmentQuery.get()).thenAnswer((_) async => [enrollment]);
        when(() => mockEnrollmentQuery.setData(any())).thenReturn(mockEnrollmentQuery);
        when(() => mockEnrollmentQuery.save()).thenAnswer((_) async => 1);

        await dataSource.cancelBooking('tei-001');

        expect(enrollment.status, 'CANCELLED');
        expect(enrollment.dirty, true);
        expect(enrollment.synced, false);
        verify(() => mockEnrollmentQuery.setData([enrollment])).called(1);
        verify(() => mockEnrollmentQuery.save()).called(1);
      });
    });

    group('reference dropdowns', () {
      test('getPortsOfEntry returns non-empty list', () async {
        final ports = await dataSource.getPortsOfEntry();
        expect(ports, isNotEmpty);
        expect(ports, contains('Julius Nyerere International Airport'));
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
