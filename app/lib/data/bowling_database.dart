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

    // Attempt one-time migration from legacy SharedPreferences if present.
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

    // Seed initial default players for first launch.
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

  Future<Player> createPlayer({
    required String name,
    String avatar = '🎳',
  }) async {
    final db = await database;
    final now = DateTime.now();
    final player = Player(
      id: 'p_${now.microsecondsSinceEpoch}',
      name: name.trim(),
      avatar: avatar,
      createdAt: now,
    );
    await db.insert('players', player.toDb());
    return player;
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

  /// Archives player if referenced by any game (preserving history/averages),
  /// otherwise permanently deletes them.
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
      return true; // archived
    } else {
      await db.delete('players', where: 'id = ?', whereArgs: [playerId]);
      return false; // hard-deleted
    }
  }

  // ---------------- GAMES & ROLLS ----------------

  Future<GameRecord> startNewGame(
    List<Player> orderedPlayers, {
    String? title,
  }) async {
    final db = await database;
    final now = DateTime.now();
    final gameId = 'g_${now.microsecondsSinceEpoch}';
    final cleanTitle = title?.trim();

    await db.transaction((txn) async {
      // Any prior incomplete game is replaced by starting a fresh game
      await txn.delete('games', where: "status = 'in_progress'");

      await txn.insert('games', {
        'id': gameId,
        'title': (cleanTitle == null || cleanTitle.isEmpty) ? null : cleanTitle,
        'status': 'in_progress',
        'started_at': now.toIso8601String(),
        'completed_at': null,
      });

      for (var pos = 0; pos < orderedPlayers.length; pos++) {
        await txn.insert('game_players', {
          'game_id': gameId,
          'player_id': orderedPlayers[pos].id,
          'position': pos,
        });
      }
    });

    return (await loadGameById(gameId))!;
  }

  Future<GameRecord?> loadInProgressGame() async {
    final db = await database;
    final rows = await db.query(
      'games',
      where: "status = 'in_progress'",
      orderBy: 'started_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return loadGameById(rows.first['id'] as String);
  }

  Future<List<GameRecord>> loadCompletedGames() async {
    final db = await database;
    final rows = await db.query(
      'games',
      where: "status = 'completed'",
      orderBy: 'completed_at DESC, started_at DESC',
    );
    final result = <GameRecord>[];
    for (final row in rows) {
      final record = await loadGameById(row['id'] as String);
      if (record != null) result.add(record);
    }
    return result;
  }

  Future<GameRecord?> loadGameById(String gameId) async {
    final db = await database;
    final gameRows = await db.query(
      'games',
      where: 'id = ?',
      whereArgs: [gameId],
      limit: 1,
    );
    if (gameRows.isEmpty) return null;
    final gameRow = gameRows.first;

    final participantRows = await db.rawQuery('''
      SELECT gp.position, p.id, p.name, p.avatar_id, p.created_at, p.archived_at
      FROM game_players gp
      INNER JOIN players p ON p.id = gp.player_id
      WHERE gp.game_id = ?
      ORDER BY gp.position ASC
    ''', [gameId]);

    final rollRows = await db.query(
      'rolls',
      where: 'game_id = ?',
      whereArgs: [gameId],
      orderBy: 'id ASC',
    );

    final rollsByPlayer = <String, List<int>>{};
    for (final r in rollRows) {
      final pid = r['player_id'] as String;
      (rollsByPlayer[pid] ??= <int>[]).add(r['pins'] as int);
    }

    final participants = participantRows.map((row) {
      final player = Player.fromDb(row);
      return GameParticipant(
        player: player,
        position: row['position'] as int,
        rolls: List<int>.of(rollsByPlayer[player.id] ?? const []),
      );
    }).toList();

    return GameRecord(
      id: gameRow['id'] as String,
      title: gameRow['title'] as String?,
      status: gameRow['status'] as String,
      startedAt: DateTime.parse(gameRow['started_at'] as String),
      completedAt: gameRow['completed_at'] == null
          ? null
          : DateTime.tryParse(gameRow['completed_at'] as String),
      participants: participants,
    );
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

  /// Removes the globally last roll in an active game and returns the playerId
  /// whose roll was removed (so UI can return focus to that player).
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

  Future<GameRecord?> completeGame(String gameId) async {
    final db = await database;
    await db.update(
      'games',
      {
        'status': 'completed',
        'completed_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [gameId],
    );
    return loadGameById(gameId);
  }

  Future<void> discardInProgressGame() async {
    final db = await database;
    await db.delete('games', where: "status = 'in_progress'");
  }

  /// Returns list of final scores from COMPLETED games keyed by stable playerId.
  Future<Map<String, List<int>>> loadCompletedPlayerScores() async {
    final completed = await loadCompletedGames();
    final map = <String, List<int>>{};
    for (final game in completed) {
      for (final part in game.participants) {
        final score = part.finalScore;
        if (score != null) {
          (map[part.player.id] ??= <int>[]).add(score);
        }
      }
    }
    return map;
  }
}
