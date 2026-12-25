import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/bowling_models.dart';
import '../models/bowling_scoring.dart';

class BowlingDatabase {
  BowlingDatabase._();
  static final BowlingDatabase instance = BowlingDatabase._();

  static const _dbName = 'skor_bowling.db';
  static const _dbVersion = 2;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);
    _db = await openDatabase(
      fullPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        // WAL + NORMAL significantly speeds up writes on Android while remaining crash-safe.
        await db.rawQuery('PRAGMA journal_mode = WAL');
        await db.execute('PRAGMA synchronous = NORMAL');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    await _ensureSeedOrMigrate(_db!);
    return _db!;
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE games ADD COLUMN title TEXT');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE players (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        avatar_id TEXT NOT NULL,
        created_at TEXT NOT NULL,
        archived_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE games (
        id TEXT PRIMARY KEY,
        title TEXT,
        status TEXT NOT NULL,
        started_at TEXT NOT NULL,
        completed_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE game_players (
        game_id TEXT NOT NULL,
        player_id TEXT NOT NULL,
        position INTEGER NOT NULL,
        PRIMARY KEY (game_id, player_id),
        FOREIGN KEY (game_id) REFERENCES games(id) ON DELETE CASCADE,
        FOREIGN KEY (player_id) REFERENCES players(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE rolls (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        game_id TEXT NOT NULL,
        player_id TEXT NOT NULL,
        frame_index INTEGER NOT NULL,
        roll_index INTEGER NOT NULL,
        pins INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (game_id) REFERENCES games(id) ON DELETE CASCADE,
        FOREIGN KEY (player_id) REFERENCES players(id)
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_rolls_game_player ON rolls(game_id, player_id, id)
    ''');

    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> _ensureSeedOrMigrate(Database db) async {
    final existingPlayers = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM players'),
    );
    if ((existingPlayers ?? 0) > 0) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final legacyDark = prefs.getBool('dark');
      final legacyLang = prefs.getString('language');
      if (legacyDark != null) {
        await db.insert(
          'settings',
          {'key': 'dark_mode', 'value': legacyDark ? '1' : '0'},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      if (legacyLang != null) {
        await db.insert(
          'settings',
          {'key': 'language', 'value': legacyLang},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      final rawPlayers = prefs.getString('players');
      if (rawPlayers != null) {
        final decoded = (jsonDecode(rawPlayers) as List)
            .cast<Map<String, dynamic>>();
        final now = DateTime.now().toIso8601String();
        for (final item in decoded) {
          await db.insert('players', {
            'id': item['id'] as String,
            'name': item['name'] as String,
            'avatar_id': (item['avatar'] as String?) ?? '🎳',
            'created_at': now,
            'archived_at': null,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
        return;
      }
    } catch (_) {
      // Ignore legacy SharedPreferences errors and seed fresh defaults below.
    }

    final now = DateTime.now().toIso8601String();
    final defaults = [
      {'id': 'p1', 'name': 'Komang', 'avatar_id': '🎳'},
      {'id': 'p2', 'name': 'Andi', 'avatar_id': '🐯'},
      {'id': 'p3', 'name': 'Maya', 'avatar_id': '🐼'},
    ];
    for (final pRow in defaults) {
      await db.insert('players', {
        ...pRow,
        'created_at': now,
        'archived_at': null,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  // ---------------- SETTINGS ----------------

  Future<AppSettings> loadSettings() async {
    final db = await database;
    final rows = await db.query('settings');
    final map = {for (final r in rows) r['key'] as String: r['value'] as String};
    return AppSettings(
      languageCode: map['language'] ?? 'id',
      darkMode: (map['dark_mode'] ?? '1') == '1',
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert('settings', {
        'key': 'language',
        'value': settings.languageCode,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.insert('settings', {
        'key': 'dark_mode',
        'value': settings.darkMode ? '1' : '0',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  // ---------------- PLAYERS ----------------

  Future<List<Player>> loadActivePlayers() async {
    final db = await database;
    final rows = await db.query(
      'players',
      where: 'archived_at IS NULL',
      orderBy: 'created_at ASC, rowid ASC',
    );
    return rows.map(Player.fromDb).toList();
  }

  Future<void> insertPlayer(Player player) async {
    final db = await database;
    await db.insert(
      'players',
      player.toDb(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updatePlayer(Player player) async {
    final db = await database;
    await db.update(
      'players',
      {'name': player.name.trim(), 'avatar_id': player.avatar},
      where: 'id = ?',
      whereArgs: [player.id],
    );
  }

  Future<bool> deleteOrArchivePlayer(String playerId) async {
    final db = await database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM game_players WHERE player_id = ?',
        [playerId],
      ),
    );
    if ((count ?? 0) > 0) {
      await db.update(
        'players',
        {'archived_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [playerId],
      );
      return true;
    } else {
      await db.delete('players', where: 'id = ?', whereArgs: [playerId]);
      return false;
    }
  }

  // ---------------- GAMES & ROLLS ----------------

  Future<void> insertNewGame(GameRecord game) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('games', where: "status = 'in_progress'");
      await txn.insert('games', {
        'id': game.id,
        'title': game.title,
        'status': game.status,
        'started_at': game.startedAt.toIso8601String(),
        'completed_at': null,
      });
      for (final part in game.participants) {
        await txn.insert('game_players', {
          'game_id': game.id,
          'player_id': part.player.id,
          'position': part.position,
        });
      }
    });
  }

  Future<(GameRecord?, List<String>)> loadInProgressGameWithOrder() async {
    final db = await database;
    final rows = await db.query(
      'games',
      where: "status = 'in_progress'",
      orderBy: 'started_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return (null, <String>[]);
    final gameId = rows.first['id'] as String;
    final games = await _hydrateGames(db, rows);
    final rollOrderRows = await db.query(
      'rolls',
      columns: ['player_id'],
      where: 'game_id = ?',
      whereArgs: [gameId],
      orderBy: 'id ASC',
    );
    final rollOrder = rollOrderRows
        .map((r) => r['player_id'] as String)
        .toList();
    return (games.isEmpty ? null : games.first, rollOrder);
  }

  /// Loads all completed games in 3 flat batch queries (eliminates N+1 queries).
  Future<List<GameRecord>> loadCompletedGames() async {
    final db = await database;
    final gameRows = await db.query(
      'games',
      where: "status = 'completed'",
      orderBy: 'completed_at DESC, started_at DESC',
    );
    if (gameRows.isEmpty) return [];
    return _hydrateGames(db, gameRows);
  }

  Future<List<GameRecord>> _hydrateGames(
    Database db,
    List<Map<String, Object?>> gameRows,
  ) async {
    final gameIds = gameRows.map((r) => r['id'] as String).toList();
    final placeholders = List.filled(gameIds.length, '?').join(',');

    final participantRows = await db.rawQuery('''
      SELECT gp.game_id, gp.position, p.id, p.name, p.avatar_id, p.created_at, p.archived_at
      FROM game_players gp
      INNER JOIN players p ON p.id = gp.player_id
      WHERE gp.game_id IN ($placeholders)
      ORDER BY gp.position ASC
    ''', gameIds);

    final rollRows = await db.rawQuery('''
      SELECT game_id, player_id, pins
      FROM rolls
      WHERE game_id IN ($placeholders)
      ORDER BY id ASC
    ''', gameIds);

    final rollsByGamePlayer = <String, Map<String, List<int>>>{};
    for (final r in rollRows) {
      final gid = r['game_id'] as String;
      final pid = r['player_id'] as String;
      ((rollsByGamePlayer[gid] ??= {})[pid] ??= <int>[]).add(r['pins'] as int);
    }

    final participantsByGame = <String, List<GameParticipant>>{};
    for (final row in participantRows) {
      final gid = row['game_id'] as String;
      final player = Player.fromDb(row);
      final rolls = rollsByGamePlayer[gid]?[player.id] ?? const <int>[];
      (participantsByGame[gid] ??= []).add(
        GameParticipant(
          player: player,
          position: row['position'] as int,
          rolls: List<int>.of(rolls),
        ),
      );
    }

    return gameRows.map((gameRow) {
      final gid = gameRow['id'] as String;
      return GameRecord(
        id: gid,
        title: gameRow['title'] as String?,
        status: gameRow['status'] as String,
        startedAt: DateTime.parse(gameRow['started_at'] as String),
        completedAt: gameRow['completed_at'] == null
            ? null
            : DateTime.tryParse(gameRow['completed_at'] as String),
        participants: participantsByGame[gid] ?? [],
      );
    }).toList();
  }

  Future<void> addRoll({
    required String gameId,
    required String playerId,
    required List<int> priorRolls,
    required int pins,
  }) async {
    if (!BowlingScoring.isValidRoll(priorRolls, pins)) return;
    final db = await database;
    final frameIndex = BowlingScoring.currentFrameNumber(priorRolls) - 1;
    final existingInFrame = BowlingScoring.frameRolls(priorRolls)[frameIndex];
    final rollIndex = existingInFrame.length;

    await db.insert('rolls', {
      'game_id': gameId,
      'player_id': playerId,
      'frame_index': frameIndex,
      'roll_index': rollIndex,
      'pins': pins,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<String?> undoLastRoll(String gameId) async {
    final db = await database;
    final rows = await db.query(
      'rolls',
      where: 'game_id = ?',
      whereArgs: [gameId],
      orderBy: 'id DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final rollId = rows.first['id'] as int;
    final playerId = rows.first['player_id'] as String;
    await db.delete('rolls', where: 'id = ?', whereArgs: [rollId]);
    return playerId;
  }

  Future<void> completeGame(String gameId, DateTime completedAt) async {
    final db = await database;
    await db.update(
      'games',
      {
        'status': 'completed',
        'completed_at': completedAt.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [gameId],
    );
  }

  Future<void> discardInProgressGame() async {
    final db = await database;
    await db.delete('games', where: "status = 'in_progress'");
  }
}
