import 'package:flutter/foundation.dart';

import '../data/bowling_database.dart';
import '../models/bowling_models.dart';
import '../models/bowling_scoring.dart';

class BowlingController extends ChangeNotifier {
  BowlingController({BowlingDatabase? database})
    : _db = database ?? BowlingDatabase.instance;

  final BowlingDatabase _db;

  /// Dedicated notifier for MaterialApp theme so roll/game updates never
  /// trigger a full-app ThemeData rebuild.
  final ValueNotifier<bool> darkModeNotifier = ValueNotifier<bool>(true);

  /// Serialized background write queue so optimistic UI updates are instant
  /// (0 ms) while SQLite writes always execute in exact chronological order.
  Future<void> _writeQueue = Future.value();

  bool initialized = false;
  AppSettings settings = const AppSettings();
  List<Player> players = [];
  GameRecord? activeGame;
  final List<String> _activeRollOrder = [];
  List<GameRecord> completedGames = [];
  Map<String, List<int>> playerScores = {};

  bool get dark => settings.darkMode;
  String get language => settings.languageCode;
  bool get isId => language == 'id';
  String tr(String id, String en) => isId ? id : en;

  @override
  void dispose() {
    darkModeNotifier.dispose();
    super.dispose();
  }

  Future<void> _enqueueWrite(Future<void> Function() task) {
    _writeQueue = _writeQueue.then((_) => task()).catchError((_) {});
    return _writeQueue;
  }

  void _rebuildPlayerScores() {
    final map = <String, List<int>>{};
    for (final game in completedGames) {
      for (final part in game.participants) {
        final score = part.finalScore;
        if (score != null) {
          (map[part.player.id] ??= <int>[]).add(score);
        }
      }
    }
    playerScores = map;
  }

  Future<void> loadAll() async {
    final results = await Future.wait([
      _db.loadSettings(),
      _db.loadActivePlayers(),
      _db.loadInProgressGameWithOrder(),
      _db.loadCompletedGames(),
    ]);
    settings = results[0] as AppSettings;
    players = results[1] as List<Player>;
    final activeTuple = results[2] as (GameRecord?, List<String>);
    activeGame = activeTuple.$1;
    _activeRollOrder
      ..clear()
      ..addAll(activeTuple.$2);
    completedGames = results[3] as List<GameRecord>;
    _rebuildPlayerScores();
    darkModeNotifier.value = settings.darkMode;
    initialized = true;
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    if (settings.darkMode == value) return;
    settings = settings.copyWith(darkMode: value);
    darkModeNotifier.value = value;
    notifyListeners();
    await _enqueueWrite(() => _db.saveSettings(settings));
  }

  Future<void> toggleDarkMode() => setDarkMode(!settings.darkMode);

  Future<void> setLanguage(String code) async {
    if (settings.languageCode == code) return;
    settings = settings.copyWith(languageCode: code);
    notifyListeners();
    await _enqueueWrite(() => _db.saveSettings(settings));
  }

  Future<Player> addPlayer(String name, {String avatar = '🎳'}) async {
    final now = DateTime.now();
    final created = Player(
      id: 'p_${now.microsecondsSinceEpoch}',
      name: name.trim(),
      avatar: avatar,
      createdAt: now,
    );
    players = [...players, created];
    notifyListeners();
    _enqueueWrite(() => _db.insertPlayer(created));
    return created;
  }

  Future<void> updatePlayer(Player updated) async {
    final clean = updated.copyWith(name: updated.name.trim());
    players = players.map((p) => p.id == clean.id ? clean : p).toList();
    if (activeGame != null) {
      activeGame = GameRecord(
        id: activeGame!.id,
        title: activeGame!.title,
        status: activeGame!.status,
        startedAt: activeGame!.startedAt,
        completedAt: activeGame!.completedAt,
        participants: activeGame!.participants
            .map(
              (pt) => pt.player.id == clean.id
                  ? GameParticipant(
                      player: clean,
                      position: pt.position,
                      rolls: pt.rolls,
                    )
                  : pt,
            )
            .toList(),
      );
    }
    completedGames = completedGames
        .map(
          (g) => GameRecord(
            id: g.id,
            title: g.title,
            status: g.status,
            startedAt: g.startedAt,
            completedAt: g.completedAt,
            participants: g.participants
                .map(
                  (pt) => pt.player.id == clean.id
                      ? GameParticipant(
                          player: clean,
                          position: pt.position,
                          rolls: pt.rolls,
                        )
                      : pt,
                )
                .toList(),
          ),
        )
        .toList();
    notifyListeners();
    _enqueueWrite(() => _db.updatePlayer(clean));
  }

  Future<void> deleteOrArchivePlayer(String playerId) async {
    players = players.where((p) => p.id != playerId).toList();
    notifyListeners();
    _enqueueWrite(() => _db.deleteOrArchivePlayer(playerId));
  }

  GameRecord startNewGame(
    List<Player> orderedPlayers, {
    String? title,
  }) {
    final now = DateTime.now();
    final cleanTitle = title?.trim();
    final game = GameRecord(
      id: 'g_${now.microsecondsSinceEpoch}',
      title: (cleanTitle == null || cleanTitle.isEmpty) ? null : cleanTitle,
      status: 'in_progress',
      startedAt: now,
      participants: List.generate(
        orderedPlayers.length,
        (pos) => GameParticipant(
          player: orderedPlayers[pos],
          position: pos,
          rolls: <int>[],
        ),
      ),
    );
    activeGame = game;
    _activeRollOrder.clear();
    notifyListeners();
    _enqueueWrite(() => _db.insertNewGame(game));
    return game;
  }

  /// Instant optimistic roll update (0 ms UI latency) with serialized SQLite save.
  void recordRoll(String playerId, int pins) {
    final game = activeGame;
    if (game == null) return;
    final participant = game.participants.firstWhere(
      (p) => p.player.id == playerId,
    );
    if (!BowlingScoring.isValidRoll(participant.rolls, pins)) return;

    final priorSnapshot = List<int>.of(participant.rolls);
    participant.rolls.add(pins);
    _activeRollOrder.add(playerId);
    notifyListeners();

    _enqueueWrite(
      () => _db.addRoll(
        gameId: game.id,
        playerId: playerId,
        priorRolls: priorSnapshot,
        pins: pins,
      ),
    );
  }

  /// Instant optimistic global undo (0 ms UI latency) returning the playerId
  /// whose roll was removed.
  String? undoLastRoll() {
    final game = activeGame;
    if (game == null || _activeRollOrder.isEmpty) return null;
    final playerId = _activeRollOrder.removeLast();
    final idx = game.participants.indexWhere((p) => p.player.id == playerId);
    if (idx >= 0 && game.participants[idx].rolls.isNotEmpty) {
      game.participants[idx].rolls.removeLast();
    }
    notifyListeners();

    _enqueueWrite(() => _db.undoLastRoll(game.id));
    return playerId;
  }

  GameRecord? completeActiveGame() {
    final game = activeGame;
    if (game == null) return null;
    final completedAt = DateTime.now();
    final finished = GameRecord(
      id: game.id,
      title: game.title,
      status: 'completed',
      startedAt: game.startedAt,
      completedAt: completedAt,
      participants: game.participants
          .map(
            (pt) => GameParticipant(
              player: pt.player,
              position: pt.position,
              rolls: List<int>.of(pt.rolls),
            ),
          )
          .toList(),
    );

    activeGame = null;
    _activeRollOrder.clear();
    completedGames = [finished, ...completedGames];
    _rebuildPlayerScores();
    notifyListeners();

    _enqueueWrite(() => _db.completeGame(finished.id, completedAt));
    return finished;
  }

  void discardActiveGame() {
    activeGame = null;
    _activeRollOrder.clear();
    notifyListeners();
    _enqueueWrite(() => _db.discardInProgressGame());
  }

  int? averageForPlayer(String playerId) {
    final scores = playerScores[playerId];
    if (scores == null || scores.isEmpty) return null;
    final sum = scores.reduce((a, b) => a + b);
    return (sum / scores.length).round();
  }
}
