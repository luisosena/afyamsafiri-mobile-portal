import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:afyamsafiri/core/utils/qr_utils.dart';

void main() {
  group('QrUtils', () {
    group('formatArrivalDate', () {
      test('formats local DateTime as contract date-time', () {
        expect(
          QrUtils.formatArrivalDate(DateTime(2026, 9, 17)),
          '2026-09-17T00:00:00.000',
        );
      });

      test('formats UTC DateTime without timezone suffix', () {
        expect(
          QrUtils.formatArrivalDate(DateTime.utc(2026, 9, 17)),
          '2026-09-17T00:00:00.000',
        );
      });

      test('zero-pads every component', () {
        expect(
          QrUtils.formatArrivalDate(DateTime(2026, 1, 2, 3, 4, 5, 6)),
          '2026-01-02T03:04:05.006',
        );
      });

      test('round-trips through DateTime.parse', () {
        final formatted = QrUtils.formatArrivalDate(DateTime(2026, 9, 17));
        expect(DateTime.parse(formatted), DateTime(2026, 9, 17));
      });
    });

    group('generateQRData', () {
      test('matches the border-control contract byte-for-byte', () {
        final result = QrUtils.generateQRData(
          bookingID: 'TSFA20260911849736',
          arrivalDate: '2026-09-17T00:00:00.000',
          portOfEntry: 'ViiD9s4vwmO',
        );

        expect(
          result,
          '{"bookingID":"TSFA20260911849736",'
          '"arrivalDate":"2026-09-17T00:00:00.000",'
          '"portOfEntry":"ViiD9s4vwmO"}',
        );
      });

      test('emits keys in contract order', () {
        final result = QrUtils.generateQRData(
          bookingID: 'bk-001',
          arrivalDate: '2026-09-15T00:00:00.000',
          portOfEntry: 'ViiD9s4vwmO',
        );

        final decoded = jsonDecode(result) as Map<String, dynamic>;
        expect(decoded.keys.toList(), [
          'bookingID',
          'arrivalDate',
          'portOfEntry',
        ]);
      });

      test('produces parseable JSON', () {
        final result = QrUtils.generateQRData(
          bookingID: 'bk-001',
          arrivalDate: '2026-09-15T00:00:00.000',
          portOfEntry: 'ViiD9s4vwmO',
        );

        expect(() => jsonDecode(result), returnsNormally);
      });

      test('keeps the org unit UID verbatim', () {
        final result = QrUtils.generateQRData(
          bookingID: 'bk-001',
          arrivalDate: '2026-09-15T00:00:00.000',
          portOfEntry: 'ViiD9s4vwmO',
        );

        final decoded = jsonDecode(result) as Map<String, dynamic>;
        expect(decoded['portOfEntry'], 'ViiD9s4vwmO');
      });
    });

    group('validateQRData', () {
      test('returns map for valid QR data', () {
        final rawData = jsonEncode({
          'bookingID': 'TSFA20260911849736',
          'arrivalDate': '2026-09-17T00:00:00.000',
          'portOfEntry': 'ViiD9s4vwmO',
        });

        final result = QrUtils.validateQRData(rawData);

        expect(result, isNotNull);
        expect(result!['bookingID'], 'TSFA20260911849736');
        expect(result['arrivalDate'], '2026-09-17T00:00:00.000');
        expect(result['portOfEntry'], 'ViiD9s4vwmO');
      });

      test('returns null for missing bookingID', () {
        final rawData = jsonEncode({
          'arrivalDate': '2026-09-17T00:00:00.000',
          'portOfEntry': 'ViiD9s4vwmO',
        });

        expect(QrUtils.validateQRData(rawData), isNull);
      });

      test('returns null for missing arrivalDate', () {
        final rawData = jsonEncode({
          'bookingID': 'TSFA20260911849736',
          'portOfEntry': 'ViiD9s4vwmO',
        });

        expect(QrUtils.validateQRData(rawData), isNull);
      });

      test('returns null for missing portOfEntry', () {
        final rawData = jsonEncode({
          'bookingID': 'TSFA20260911849736',
          'arrivalDate': '2026-09-17T00:00:00.000',
        });

        expect(QrUtils.validateQRData(rawData), isNull);
      });

      test('returns null for null field values', () {
        final rawData = jsonEncode({
          'bookingID': null,
          'arrivalDate': '2026-09-17T00:00:00.000',
          'portOfEntry': 'ViiD9s4vwmO',
        });

        expect(QrUtils.validateQRData(rawData), isNull);
      });

      test('returns null for invalid JSON', () {
        expect(QrUtils.validateQRData('not-json'), isNull);
      });

      test('returns null for empty string', () {
        expect(QrUtils.validateQRData(''), isNull);
      });

      test('ignores extra fields', () {
        final rawData = jsonEncode({
          'bookingID': 'TSFA20260911849736',
          'arrivalDate': '2026-09-17T00:00:00.000',
          'portOfEntry': 'ViiD9s4vwmO',
          'extra': 'value',
        });

        final result = QrUtils.validateQRData(rawData);
        expect(result, isNotNull);
        expect(result!['extra'], 'value');
      });
    });

    group('round-trip', () {
      test('generate then validate returns same data', () {
        final generated = QrUtils.generateQRData(
          bookingID: 'TSFA20260911849736',
          arrivalDate: '2026-09-17T00:00:00.000',
          portOfEntry: 'ViiD9s4vwmO',
        );

        final validated = QrUtils.validateQRData(generated);

        expect(validated, isNotNull);
        expect(validated!['bookingID'], 'TSFA20260911849736');
        expect(validated['arrivalDate'], '2026-09-17T00:00:00.000');
        expect(validated['portOfEntry'], 'ViiD9s4vwmO');
      });
    });
  });
}
