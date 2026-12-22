import 'package:flutter_test/flutter_test.dart';
import 'package:afyamsafiri/core/services/dhis2_service.dart';

void main() {
  group('DHIS2Service', () {
    test('instantiates with credentials correctly', () {
      final service = DHIS2Service(
        serverUrl: 'https://afyamsafiri-admin.moh.go.tz/test',
        username: 'pttester',
        password: 'secretpassword',
      );

      expect(service.serverUrl, 'https://afyamsafiri-admin.moh.go.tz/test');
      expect(service.username, 'pttester');
      expect(service.password, 'secretpassword');
      expect(service.isReady, isFalse);
    });

    test('throws assertion error when d2 is accessed before init', () {
      final service = DHIS2Service(
        serverUrl: 'https://afyamsafiri-admin.moh.go.tz/test',
        username: 'pttester',
        password: 'secretpassword',
      );

      expect(() => service.d2, throwsAssertionError);
    });

    test('isMetadataCached returns false when d2 is not initialized', () async {
      final service = DHIS2Service(
        serverUrl: 'https://afyamsafiri-admin.moh.go.tz/test',
        username: 'pttester',
        password: 'secretpassword',
      );

      final isCached = await service.isMetadataCached();
      expect(isCached, isFalse);
    });
  });
}
