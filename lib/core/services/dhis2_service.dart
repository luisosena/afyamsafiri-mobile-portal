import 'package:d2_touch/d2_touch.dart';
import 'package:d2_touch/modules/auth/models/login-response.model.dart';
import 'package:d2_touch/modules/auth/entities/user.entity.dart';
import 'package:d2_touch/shared/models/request_progress.model.dart';
import 'package:d2_touch/shared/utilities/http_client.util.dart';
import 'package:flutter/foundation.dart';
import '../constants/dhis2_ids.dart';

class DHIS2Service {
  DHIS2Service({
    required this.serverUrl,
    required this.username,
    required this.password,
  });

  /// The DHIS2 server URL (e.g. https://play.dhis2.org/2.39.0).
  /// d2_touch connects directly to this.
  final String serverUrl;
  final String username;
  final String password;

  D2Touch? _d2;

  bool get isReady => _d2 != null;

  D2Touch get d2 {
    assert(_d2 != null, 'DHIS2Service not initialized. Call init() first.');
    return _d2!;
  }

  Future<bool> init() async {
    try {
      debugPrint('[DHIS2Svc] init() → calling D2Touch.init()...');
      _d2 = await D2Touch.init();
      debugPrint('[DHIS2Svc] init() → D2Touch instance created OK');
      debugPrint('[DHIS2Svc] init() → database: ${_d2?.databaseInstance}');
      return true;
    } catch (e, stack) {
      debugPrint('[DHIS2Svc] init() FAILED: $e');
      debugPrint('[DHIS2Svc] init() stack: $stack');
      _d2 = null;
      return false;
    }
  }

  Future<bool> isMetadataCached() async {
    try {
      final program =
          await d2.programModule.program.byId(DHIS2IDs.program).getOne();
      return program != null;
    } catch (_) {
      return false;
    }
  }

  Future<LoginResponseStatus> loginWithCredentials({
    bool forceMetadataSync = false,
  }) async {
    debugPrint(
        '[DHIS2Svc] loginWithCredentials() → url=$serverUrl user=$username');
    try {
      final status = await d2.authModule.logIn(
        username: username,
        password: password,
        url: serverUrl,
      );
      debugPrint('[DHIS2Svc] loginWithCredentials() → status=$status');
      if (status == LoginResponseStatus.ONLINE_LOGIN_SUCCESS) {
        // Run metadata download in the background so authentication returns immediately
        // and app startup is fast without triggering the 45s login timeout.
        downloadMetadata(force: forceMetadataSync).then((_) {
          debugPrint('[DHIS2Svc] Background metadata sync completed OK');
        }).catchError((e) {
          debugPrint(
              '[DHIS2Svc] Background metadata sync warning (non-fatal): $e');
        });
      }
      return status;
    } catch (e, stack) {
      debugPrint('[DHIS2Svc] loginWithCredentials() EXCEPTION: $e');
      debugPrint('[DHIS2Svc] loginWithCredentials() stack: $stack');
      rethrow;
    }
  }

  Future<LoginResponseStatus> login({
    required String username,
    required String password,
  }) async {
    return d2.authModule.logIn(
      username: username,
      password: password,
      url: serverUrl,
    );
  }

  Future<void> logout() async {
    await d2.authModule.logOut();
  }

  Future<bool> isAuthenticated() async {
    return d2.authModule.isAuthenticated();
  }

  Future<User?> getCurrentUser() async {
    return d2.userModule.user.getOne();
  }

  Future<void> downloadMetadata({bool force = false}) async {
    if (!force) {
      final isCached = await isMetadataCached();
      if (isCached) {
        debugPrint(
            '[DHIS2Svc] Metadata already cached locally. Skipping download.');
        return;
      }
    }

    debugPrint('[DHIS2Svc] Starting targeted metadata download...');
    final modules = <String, Future<void> Function()>{
      'program': () => d2.programModule.program
          .byId(DHIS2IDs.program)
          .download(_logProgress),
      'programStage': () => d2.programModule.programStage.byIds([
            DHIS2IDs.travelHistoryStage,
            DHIS2IDs.healthDeclarationStage
          ]).download(_logProgress),
      'trackedEntityAttribute': () => d2.programModule.trackedEntityAttribute
          .byIds(DHIS2IDs.trackedEntityAttributes)
          .download(_logProgress),
      'dataElement': () => d2.dataElementModule.dataElement
          .byIds(DHIS2IDs.dataElements)
          .download(_logProgress),
      // NOTE: organisation units are intentionally NOT bulk-downloaded here.
      // d2_touch downloads the entire assigned org-unit subtree (thousands of
      // facilities), which bloated startup and flooded the port-of-entry
      // dropdown. Ports of entry are fetched on demand via fetchPortsOfEntry()
      // (a tiny, group-filtered query) instead.
    };

    for (final entry in modules.entries) {
      try {
        debugPrint('[DHIS2Svc] Downloading metadata module: ${entry.key}...');
        await entry.value();
      } catch (e) {
        debugPrint(
            '[DHIS2Svc] Warning: Failed to download ${entry.key} (non-fatal): $e');
      }
    }
  }

  Future<void> syncEvents() async {
    await d2.trackerModule.trackedEntityInstance.upload(_logProgress);
    await d2.trackerModule.event.upload(_logProgress);
  }

  /// Fetches the Ports of Entry (display name → org-unit UID) from the server.
  ///
  /// This is a targeted, group-filtered query (`portOfEntryGroup`) that returns
  /// only the ~dozens of ports of entry — unlike the org-unit bulk download, it
  /// does not pull the whole facility tree. Authentication and base URL are
  /// resolved from the logged-in d2_touch session.
  ///
  /// Returns an empty map when offline or not logged in; callers should fall
  /// back to [DHIS2IDs.portOfEntryUids] in that case.
  Future<Map<String, String>> fetchPortsOfEntry() async {
    try {
      final database = await d2.databaseInstance?.database;
      final response = await HttpClient.get(
        'organisationUnits'
        '?filter=organisationUnitGroups.id:eq:${DHIS2IDs.portOfEntryGroup}'
        '&fields=id,displayName,name'
        '&paging=false',
        database: database,
      );

      if (response.statusCode != 200 || response.body is! Map) {
        debugPrint(
            '[DHIS2Svc] fetchPortsOfEntry failed: status=${response.statusCode}');
        return {};
      }

      final ous = (response.body['organisationUnits'] as List?) ?? [];
      final result = <String, String>{};
      for (final ou in ous) {
        final id = ou['id']?.toString();
        final name = (ou['displayName'] ?? ou['name'])?.toString();
        if (id != null && id.isNotEmpty && name != null && name.isNotEmpty) {
          result[name] = id;
        }
      }
      debugPrint(
          '[DHIS2Svc] fetchPortsOfEntry: ${result.length} ports fetched');
      return result;
    } catch (e) {
      debugPrint('[DHIS2Svc] fetchPortsOfEntry error (non-fatal): $e');
      return {};
    }
  }

  Future<int> getPendingCount() async {
    final dirtyTeis = await d2.trackerModule.trackedEntityInstance
        .where(attribute: 'synced', value: false)
        .where(attribute: 'dirty', value: true)
        .get();
    final dirtyEvents = await d2.trackerModule.event
        .where(attribute: 'synced', value: false)
        .where(attribute: 'dirty', value: true)
        .get();
    return (dirtyTeis?.length ?? 0) + (dirtyEvents?.length ?? 0);
  }

  static void _logProgress(RequestProgress progress, bool done) {
    debugPrint('[DHIS2Sync] ${progress.percentage}% — ${progress.message}');
  }
}
