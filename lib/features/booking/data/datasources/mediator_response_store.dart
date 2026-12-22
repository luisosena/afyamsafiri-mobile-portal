import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

/// Persists mediator (arrival-booking POST) responses in the d2_touch SQLite
/// database so booking details survive app restarts.
///
/// The local DHIS2 tracker tables (TEI/enrollment/event) do not carry several
/// fields the UI needs — the mediator-assigned `bookingID` (`TSFA…`), the
/// arrival date, the passport number, and the port-of-entry *display name*
/// (the TEI only stores the org-unit UID). Without this store, the booking
/// history falls back to the app-generated `TZ-…` reference and loses those
/// details once the process is killed.
///
/// The store uses the same database the d2_touch SDK manages
/// (`d2.databaseInstance`), so no separate storage backend is needed and the
/// rows live alongside the tracker data. Every operation is non-fatal: when
/// the database is unavailable (e.g. in tests with a mocked D2Touch) the
/// store silently no-ops.
class MediatorResponseStore {
  MediatorResponseStore({
    required Future<Database?> Function() databaseProvider,
  }) : _databaseProvider = databaseProvider;

  /// Resolves the d2_touch database (e.g.
  /// `() async => d2.databaseInstance?.database`). Kept as a callback so the
  /// store never touches D2Touch before it is initialised, and so tests can
  /// inject an in-memory sqflite database.
  final Future<Database?> Function() _databaseProvider;

  static const String tableName = 'mediator_booking_response';

  Future<Database?> _db() async {
    try {
      final db = await _databaseProvider();
      if (db == null) return null;
      await db.execute('''
        CREATE TABLE IF NOT EXISTS $tableName (
          teiId TEXT PRIMARY KEY,
          response TEXT NOT NULL,
          savedAt TEXT NOT NULL
        )
      ''');
      return db;
    } catch (e) {
      debugPrint('[MediatorStore] database unavailable (non-fatal): $e');
      return null;
    }
  }

  /// Saves [response] (the full submitBooking result map, mediator fields
  /// included) under [teiId]. Replaces any existing row for that TEI.
  Future<void> save(String teiId, Map<String, dynamic> response) async {
    final db = await _db();
    if (db == null) return;
    try {
      await db.insert(
        tableName,
        {
          'teiId': teiId,
          'response': jsonEncode(response),
          'savedAt': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      debugPrint('[MediatorStore] save failed (non-fatal): $e');
    }
  }

  /// Returns every saved response keyed by TEI id. Rows with undecodable
  /// payloads are skipped.
  Future<Map<String, Map<String, dynamic>>> getAll() async {
    final db = await _db();
    if (db == null) return {};
    try {
      final rows = await db.query(tableName);
      final result = <String, Map<String, dynamic>>{};
      for (final row in rows) {
        final teiId = row['teiId'] as String?;
        final raw = row['response'] as String?;
        if (teiId == null || raw == null) continue;
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map) {
            result[teiId] = Map<String, dynamic>.from(decoded);
          }
        } catch (_) {
          // Skip corrupt rows rather than failing the whole history load.
        }
      }
      return result;
    } catch (e) {
      debugPrint('[MediatorStore] getAll failed (non-fatal): $e');
      return {};
    }
  }
}
