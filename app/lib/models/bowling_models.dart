import '../theme/bowling_theme.dart';
import 'bowling_scoring.dart';

class Player {
  Player({
    required this.id,
    required this.name,
    required this.avatar,
    required this.createdAt,
    this.archivedAt,
  });

  final String id;
  final String name;
  final String avatar;
  final DateTime createdAt;
  final DateTime? archivedAt;

  bool get isArchived => archivedAt != null;

  Player copyWith({
    String? name,
    String? avatar,
    DateTime? archivedAt,
  }) => Player(
    id: id,
    name: name ?? this.name,
    avatar: avatar ?? this.avatar,
    createdAt: createdAt,
    archivedAt: archivedAt ?? this.archivedAt,
  );

  Map<String, Object?> toDb() => {
    'id': id,
    'name': name,
    'avatar_id': avatar,
    'created_at': createdAt.toIso8601String(),
    'archived_at': archivedAt?.toIso8601String(),
  };

  factory Player.fromDb(Map<String, Object?> row) => Player(
    id: row['id'] as String,
    name: row['name'] as String,
    avatar: (row['avatar_id'] as String?) ?? '🎳',
    createdAt:
        DateTime.tryParse((row['created_at'] as String?) ?? '') ??
        DateTime.now(),
    archivedAt: row['archived_at'] == null
        ? null
        : DateTime.tryParse(row['archived_at'] as String),
  );
}

class GameParticipant {
  GameParticipant({
    required this.player,
    required this.position,
    required this.rolls,
  });

  final Player player;
  final int position;
  final List<int> rolls;

  int? get finalScore => BowlingScoring.total(rolls);
  int? get runningScore => BowlingScoring.runningTotal(rolls);
  bool get isComplete => BowlingScoring.isComplete(rolls);
  PlayerGameStats get stats => BowlingScoring.stats(rolls);
}

class GameRecord {
  GameRecord({
    required this.id,
    this.title,
    required this.status,
    required this.startedAt,
    this.completedAt,
    required this.participants,
  });

  final String id;
  final String? title;
  final String status; // 'in_progress' | 'completed'
  final DateTime startedAt;
  final DateTime? completedAt;
  final List<GameParticipant> participants;

  bool get isCompleted => status == 'completed';
  bool get isInProgress => status == 'in_progress';
  bool get allPlayersComplete =>
      participants.isNotEmpty && participants.every((p) => p.isComplete);

  String displayTitle(bool isId) {
    final custom = title?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    return '${formatGameSessionTitle(startedAt, isId)} · ${formatTimeShort(startedAt)}';
  }
}

class AppSettings {
  const AppSettings({
    this.languageCode = 'id',
    this.darkMode = true,
  });

  final String languageCode;
  final bool darkMode;

  AppSettings copyWith({String? languageCode, bool? darkMode}) => AppSettings(
    languageCode: languageCode ?? this.languageCode,
    darkMode: darkMode ?? this.darkMode,
  );
}
