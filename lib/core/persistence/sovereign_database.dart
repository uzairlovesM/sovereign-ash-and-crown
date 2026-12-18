import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../domain/models/game_state.dart';

/// Offline-first SQLite save store using sqflite with atomic writes.
class SovereignDatabase {
  SovereignDatabase._();

  static final SovereignDatabase instance = SovereignDatabase._();
  Database? _db;

  Future<Database> _open() async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dbPath, 'sovereign_saves.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE saves (
            slot_id TEXT PRIMARY KEY,
            payload TEXT NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  Future<void> saveGame(GameState state, {String slotId = 'autosave'}) async {
    final db = await _open();
    await db.insert(
      'saves',
      {
        'slot_id': slotId,
        'payload': jsonEncode(state.toJson()),
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<GameState?> loadGame({String slotId = 'autosave'}) async {
    final db = await _open();
    final rows = await db.query(
      'saves',
      where: 'slot_id = ?',
      whereArgs: [slotId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final raw = rows.first['payload'] as String?;
    if (raw == null || raw.isEmpty) return null;
    return GameState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }
}
