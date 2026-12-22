import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:afyamsafiri/features/booking/data/datasources/mediator_response_store.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  Future<Database> openDb() =>
      databaseFactoryFfi.openDatabase(inMemoryDatabasePath);

  group('MediatorResponseStore', () {
    test('save then getAll round-trips the response keyed by TEI id', () async {
      final db = await openDb();
      final store = MediatorResponseStore(databaseProvider: () async => db);

      await store.save('tei-001', {
        'id': 'tei-001',
        'bookingID': 'TSFA20260924609863',
        'referenceCode': 'TSFA20260924609863',
        'passportNumber': 'A12345678',
        'portOfEntry': 'Mwanza Airport',
        'portOfEntryUid': 'FYKDsKg1ePs',
        'arrivalDate': '2026-10-01T00:00:00.000',
        'status': 'submitted',
      });

      final all = await store.getAll();

      expect(all.keys, contains('tei-001'));
      expect(all['tei-001']!['bookingID'], 'TSFA20260924609863');
      expect(all['tei-001']!['passportNumber'], 'A12345678');
      expect(all['tei-001']!['portOfEntry'], 'Mwanza Airport');
      expect(all['tei-001']!['arrivalDate'], '2026-10-01T00:00:00.000');

      await db.close();
    });

    test('save replaces an existing row for the same TEI id', () async {
      final db = await openDb();
      final store = MediatorResponseStore(databaseProvider: () async => db);

      await store.save('tei-001', {'bookingID': 'OLD'});
      await store.save('tei-001', {'bookingID': 'NEW'});

      final all = await store.getAll();

      expect(all.length, 1);
      expect(all['tei-001']!['bookingID'], 'NEW');

      await db.close();
    });

    test('getAll returns every saved TEI', () async {
      final db = await openDb();
      final store = MediatorResponseStore(databaseProvider: () async => db);

      await store.save('tei-001', {'bookingID': 'B1'});
      await store.save('tei-002', {'bookingID': 'B2'});

      final all = await store.getAll();

      expect(all.length, 2);
      expect(all['tei-001']!['bookingID'], 'B1');
      expect(all['tei-002']!['bookingID'], 'B2');

      await db.close();
    });

    test('getAll skips rows with undecodable payloads', () async {
      final db = await openDb();
      final store = MediatorResponseStore(databaseProvider: () async => db);

      await store.save('tei-good', {'bookingID': 'B1'});
      await db.insert(MediatorResponseStore.tableName, {
        'teiId': 'tei-bad',
        'response': '{not valid json',
        'savedAt': DateTime.now().toIso8601String(),
      });

      final all = await store.getAll();

      expect(all.keys, contains('tei-good'));
      expect(all.keys, isNot(contains('tei-bad')));

      await db.close();
    });

    test('no-ops gracefully when the database is unavailable', () async {
      final store = MediatorResponseStore(databaseProvider: () async => null);

      // Must not throw.
      await store.save('tei-001', {'bookingID': 'B1'});
      expect(await store.getAll(), isEmpty);
    });

    test('no-ops gracefully when the provider throws', () async {
      final store = MediatorResponseStore(
        databaseProvider: () async => throw StateError('no db'),
      );

      await store.save('tei-001', {'bookingID': 'B1'});
      expect(await store.getAll(), isEmpty);
    });
  });
}
