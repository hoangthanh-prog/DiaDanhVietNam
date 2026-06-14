import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class GooglePlacesCacheDb {
  static const _dbName = 'google_places_cache.db';
  static const _dbVersion = 1;
  static const _placesTable = 'google_places';

  Database? _database;

  Future<Database> get _db async {
    if (_database != null) return _database!;

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);
    _database = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_placesTable (
            place_id TEXT PRIMARY KEY,
            payload TEXT NOT NULL,
            source TEXT NOT NULL,
            fetched_at INTEGER NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_google_places_fetched_at '
          'ON $_placesTable(fetched_at)',
        );
      },
    );
    return _database!;
  }

  Future<List<Map<String, dynamic>>> loadPlaces({
    Duration maxAge = const Duration(days: 30),
  }) async {
    try {
      final cutoff = DateTime.now().subtract(maxAge).millisecondsSinceEpoch;
      final db = await _db;
      final rows = await db.query(
        _placesTable,
        where: 'fetched_at >= ?',
        whereArgs: [cutoff],
        orderBy: 'fetched_at DESC',
      );

      return rows
          .map((row) => jsonDecode(row['payload'] as String))
          .whereType<Map<String, dynamic>>()
          .toList();
    } catch (e) {
      debugPrint('[GooglePlacesCacheDb] loadPlaces error: $e');
      return [];
    }
  }

  Future<int> countPlaces() async {
    try {
      final db = await _db;
      final result = await db.rawQuery(
        'SELECT COUNT(*) AS total FROM $_placesTable',
      );
      return (result.first['total'] as int?) ?? 0;
    } catch (e) {
      debugPrint('[GooglePlacesCacheDb] countPlaces error: $e');
      return 0;
    }
  }

  Future<void> savePlaces(
    Iterable<Map<String, dynamic>> places, {
    required String source,
  }) async {
    try {
      final normalizedPlaces = places.where((place) {
        final placeId = place['place_id'] as String?;
        return placeId != null && placeId.isNotEmpty;
      }).toList();
      if (normalizedPlaces.isEmpty) return;

      final db = await _db;
      final now = DateTime.now().millisecondsSinceEpoch;
      final batch = db.batch();

      for (final place in normalizedPlaces) {
        batch.insert(_placesTable, {
          'place_id': place['place_id'],
          'payload': jsonEncode(place),
          'source': source,
          'fetched_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      await batch.commit(noResult: true);
      debugPrint(
        '[GooglePlacesCacheDb] savePlaces: Saved ${normalizedPlaces.length} places',
      );
    } catch (e) {
      debugPrint('[GooglePlacesCacheDb] savePlaces error: $e');
      rethrow;
    }
  }

  Future<void> clearPlaces() async {
    try {
      final db = await _db;
      await db.delete(_placesTable);
      debugPrint(
        '[GooglePlacesCacheDb] clearPlaces: Cleared all cached places',
      );
    } catch (e) {
      debugPrint('[GooglePlacesCacheDb] clearPlaces error: $e');
      rethrow;
    }
  }
}
