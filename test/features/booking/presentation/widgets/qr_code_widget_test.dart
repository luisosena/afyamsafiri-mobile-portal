import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:afyamsafiri/core/utils/qr_utils.dart';
import 'package:afyamsafiri/features/booking/presentation/widgets/qr_code_widget.dart';

void main() {
  group('QrCodeWidget', () {
    Widget buildWidget({
      String bookingID = 'TSFA20260911849736',
      DateTime? arrivalDate,
      String? portOfEntryUid,
      double size = 140,
      bool showLabel = true,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: QrCodeWidget(
            bookingID: bookingID,
            arrivalDate: arrivalDate,
            portOfEntryUid: portOfEntryUid,
            size: size,
            showLabel: showLabel,
          ),
        ),
      );
    }

    testWidgets('renders QrImageView', (tester) async {
      await tester.pumpWidget(buildWidget());

      expect(find.byType(QrImageView), findsOneWidget);
    });

    testWidgets('renders bookingID text by default', (tester) async {
      await tester.pumpWidget(buildWidget(bookingID: 'TSFA20260924609863'));

      expect(find.text('TSFA20260924609863'), findsOneWidget);
    });

    testWidgets('renders "Scan to verify" label by default', (tester) async {
      await tester.pumpWidget(buildWidget());

      expect(find.text('Scan to verify'), findsOneWidget);
    });

    testWidgets('hides label when showLabel is false', (tester) async {
      await tester.pumpWidget(buildWidget(showLabel: false));

      expect(find.text('Scan to verify'), findsNothing);
    });

    testWidgets('hides bookingID text when showLabel is false', (tester) async {
      await tester.pumpWidget(buildWidget(
        bookingID: 'TSFA20260924609863',
        showLabel: false,
      ));

      expect(find.text('TSFA20260924609863'), findsNothing);
    });

    testWidgets('renders QrImageView with auto version', (tester) async {
      await tester.pumpWidget(buildWidget());

      final qrImage = tester.widget<QrImageView>(find.byType(QrImageView));
      expect(qrImage.version, QrVersions.auto);
    });

    testWidgets('renders container widget', (tester) async {
      await tester.pumpWidget(buildWidget());

      expect(find.byType(Container), findsWidgets);
    });

    group('buildQrData', () {
      test('matches the border-control contract byte-for-byte', () {
        final result = QrCodeWidget.buildQrData(
          bookingID: 'TSFA20260911849736',
          arrivalDate: DateTime(2026, 9, 17),
          portOfEntryUid: 'ViiD9s4vwmO',
        );

        expect(
          result,
          '{"bookingID":"TSFA20260911849736",'
          '"arrivalDate":"2026-09-17T00:00:00.000",'
          '"portOfEntry":"ViiD9s4vwmO"}',
        );
      });

      test('encodes JSON with contract key order, not a bare booking ID', () {
        final result = QrCodeWidget.buildQrData(
          bookingID: 'TSFA20260911849736',
          arrivalDate: DateTime(2026, 9, 17),
          portOfEntryUid: 'ViiD9s4vwmO',
        );

        final decoded = jsonDecode(result) as Map<String, dynamic>;
        expect(decoded.keys.toList(), [
          'bookingID',
          'arrivalDate',
          'portOfEntry',
        ]);
        expect(result, isNot('TSFA20260911849736'));
      });

      test('formats arrivalDate with milliseconds and no timezone', () {
        final result = QrCodeWidget.buildQrData(
          bookingID: 'TSFA20260911849736',
          arrivalDate: DateTime(2026, 9, 17),
          portOfEntryUid: 'ViiD9s4vwmO',
        );

        final decoded = jsonDecode(result) as Map<String, dynamic>;
        expect(decoded['arrivalDate'], '2026-09-17T00:00:00.000');
      });

      test('passes the org unit UID through verbatim', () {
        final result = QrCodeWidget.buildQrData(
          bookingID: 'TSFA20260911849736',
          arrivalDate: DateTime(2026, 9, 17),
          portOfEntryUid: 'ViiD9s4vwmO',
        );

        final decoded = jsonDecode(result) as Map<String, dynamic>;
        expect(decoded['portOfEntry'], 'ViiD9s4vwmO');
      });

      test('encodes empty arrivalDate when absent', () {
        final result = QrCodeWidget.buildQrData(
          bookingID: 'TSFA20260911849736',
          portOfEntryUid: 'ViiD9s4vwmO',
        );

        final decoded = jsonDecode(result) as Map<String, dynamic>;
        expect(decoded['arrivalDate'], '');
      });

      test('encodes empty portOfEntry when absent', () {
        final result = QrCodeWidget.buildQrData(
          bookingID: 'TSFA20260911849736',
          arrivalDate: DateTime(2026, 9, 17),
        );

        final decoded = jsonDecode(result) as Map<String, dynamic>;
        expect(decoded['portOfEntry'], '');
      });

      test('round-trips through QrUtils.validateQRData', () {
        final result = QrCodeWidget.buildQrData(
          bookingID: 'TSFA20260911849736',
          arrivalDate: DateTime(2026, 9, 17),
          portOfEntryUid: 'ViiD9s4vwmO',
        );

        expect(QrUtils.validateQRData(result), isNotNull);
      });
    });
  });
}
