import 'package:flutter/foundation.dart';

import '../data/bowling_database.dart';
import '../models/bowling_models.dart';

class BowlingController extends ChangeNotifier {
  BowlingController({BowlingDatabase? database})
    : _db = database ?? BowlingDatabase.instance;

  final BowlingDatabase _db;

  bool initialized = false;
  AppSettings settings = const AppSettings();
  List<Player> players = [];
  GameRecord? activeGame;
  List<GameRecord> completedGames = [];
  Map<String, List<int>> playerScores = {};

  bool get dark => settings.darkMode;
  String get language => settings.languageCode;
  bool get isId => language == 'id';
  String tr(String id, String en) => isId ? id : en;

  Future<void> loadAll() async {
    settings = await _db.loadSettings();
    players = await _db.loadActivePlayers();
    activeGame = await _db.loadInProgressGame();
    completedGames = await _db.loadCompletedGames();
    playerScores = await _db.loadCompletedPlayerScores();
    initialized = true;
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    settings = settings.copyWith(darkMode: value);
    notifyListeners();
    await _db.saveSettings(settings);
  }

  Future<void> toggleDarkMode() => setDarkMode(!settings.darkMode);

  Future<void> setLanguage(String code) async {
    settings = settings.copyWith(languageCode: code);
    notifyListeners();
    await _db.saveSettings(settings);
  }

  Future<Player> addPlayer(String name, {String avatar = '🎳'}) async {
    final created = await _db.createPlayer(name: name, avatar: avatar);
    players = await _db.loadActivePlayers();
    notifyListeners();
    return created;
  }

  Future<void> updatePlayer(Player updated) async {
    await _db.updatePlayer(updated);
    players = await _db.loadActivePlayers();
    if (activeGame != null) {
      activeGame = await _db.loadGameById(activeGame!.id);
    }
    completedGames = await _db.loadCompletedGames();
    notifyListeners();
  }

  Future<bool> deleteOrArchivePlayer(String playerId) async {
    final archived = await _db.deleteOrArchivePlayer(playerId);
    players = await _db.loadActivePlayers();
    notifyListeners();
    return archived;
  }

  Future<GameRecord> startNewGame(
    List<Player> orderedPlayers, {
    String? title,
  }) async {
    activeGame = await _db.startNewGame(orderedPlayers, title: title);
    notifyListeners();
    return activeGame!;
  }

  Future<void> recordRoll(String playerId, int pins) async {
    final game = activeGame;
    if (game == null) return;
    final participant = game.participants.firstWhere(
      (p) => p.player.id == playerId,
    );
    await _db.addRoll(
      gameId: game.id,
      playerId: playerId,
      priorRolls: participant.rolls,
      pins: pins,
    );
    activeGame = await _db.loadGameById(game.id);
    notifyListeners();
  }

  /// Removes the globally last roll of the active game and returns the playerId
  /// whose roll was undone.
  Future<String?> undoLastRoll() async {
    final game = activeGame;
    if (game == null) return null;
    final undonePlayerId = await _db.undoLastRoll(game.id);
    if (undonePlayerId != null) {
      activeGame = await _db.loadGameById(game.id);
      notifyListeners();
    }
    return undonePlayerId;
  }

  Future<GameRecord?> completeActiveGame() async {
    final game = activeGame;
    if (game == null) return null;
    final finished = await _db.completeGame(game.id);
    activeGame = null;
    completedGames = await _db.loadCompletedGames();
    playerScores = await _db.loadCompletedPlayerScores();
    notifyListeners();
    return finished;
  }

  Future<void> discardActiveGame() async {
    await _db.discardInProgressGame();
    activeGame = null;
    notifyListeners();
  }

  int? averageForPlayer(String playerId) {
    final scores = playerScores[playerId];
    if (scores == null || scores.isEmpty) return null;
    final sum = scores.reduce((a, b) => a + b);
    return (sum / scores.length).round();
  }
}
