import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:afyamsafiri/app.dart';
import 'package:afyamsafiri/core/services/dhis2_service.dart';
import 'package:afyamsafiri/core/providers/sync_provider.dart';

import 'package:afyamsafiri/core/router/app_shell.dart';

class MockDHIS2Service extends Mock implements DHIS2Service {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AppShell.hasPlayedSplash = true;
  });

  group('AfyaMsafiriApp', () {
    testWidgets('provides isDemoMode = true and omits SyncProvider when dhis2Service is null', (tester) async {
      await tester.pumpWidget(const AfyaMsafiriApp(dhis2Service: null));
      await tester.pump(const Duration(milliseconds: 100)); // triggers post-frame callback
      await tester.pump(const Duration(milliseconds: 900)); // elapses the 800ms mock delay
      await tester.pumpAndSettle();

      // Find an element below the MultiProvider
      final materialAppElement = tester.element(find.byType(MaterialApp).first);

      final isDemoMode = Provider.of<bool>(materialAppElement, listen: false);
      expect(isDemoMode, isTrue);

      expect(
        () => Provider.of<SyncProvider>(materialAppElement, listen: false),
        throwsA(isA<ProviderNotFoundException>()),
      );
    });

    testWidgets('provides isDemoMode = false and registers SyncProvider when dhis2Service is provided', (tester) async {
      final mockService = MockDHIS2Service();

      await tester.pumpWidget(AfyaMsafiriApp(dhis2Service: mockService));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      final materialAppElement = tester.element(find.byType(MaterialApp).first);

      final isDemoMode = Provider.of<bool>(materialAppElement, listen: false);
      expect(isDemoMode, isFalse);

      final syncProvider = Provider.of<SyncProvider>(materialAppElement, listen: false);
      expect(syncProvider, isNotNull);
      expect(syncProvider.dhis2Service, equals(mockService));
    });
  });
}
