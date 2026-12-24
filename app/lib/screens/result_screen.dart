import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/bowling_models.dart';
import '../theme/bowling_theme.dart';
import '../widgets/arena_scoreboard.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.game,
    required this.isId,
    required this.onPlayAgain,
  });

  final GameRecord game;
  final bool isId;
  final VoidCallback onPlayAgain;

  Future<void> _openFullScoreboard(BuildContext context) async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    if (context.mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ScoreDetailScreen(game: game, isId: isId),
        ),
      );
    }
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  @override
  Widget build(BuildContext context) {
    final sorted = List<GameParticipant>.of(game.participants)
      ..sort((a, b) => (b.finalScore ?? 0).compareTo(a.finalScore ?? 0));
    final winner = sorted.isEmpty ? null : sorted.first;
    final winnerScore = winner?.finalScore ?? 0;
    final winnerStats = winner?.stats;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                ),
                Expanded(
                  child: Text(
                    isId ? 'PERMAINAN SELESAI' : 'GAME COMPLETE',
                    style: const TextStyle(
                      color: BowlingColors.lime,
                      letterSpacing: 1.4,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const Icon(Icons.sports_score_outlined),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              winner == null
                  ? (isId ? 'Permainan selesai!' : 'Game complete!')
                  : '${isId ? 'Kerja bagus' : 'Nice game'},\n${winner.player.name}! ✦',
              style: const TextStyle(
                fontSize: 30,
                height: 1.12,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${game.displayTitle(isId)} · ${formatDateShort(game.completedAt ?? game.startedAt)}',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    Text(
                      isId ? 'SKOR TERTINGGI' : 'HIGHEST SCORE',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.3,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '$winnerScore',
                      style: const TextStyle(
                        fontSize: 62,
                        fontWeight: FontWeight.w900,
                        color: BowlingColors.lime,
                      ),
                    ),
                    if (winnerStats != null)
                      Text(
                        '${winnerStats.strikes} strike · ${winnerStats.spares} spare · ${winnerStats.opens} open · ${winnerStats.gutters} gutter',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: BowlingColors.cyan,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isId ? 'Peringkat & statistik pemain' : 'Player ranking & stats',
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            ...sorted.asMap().entries.map((entry) {
              final rank = entry.key;
              final part = entry.value;
              final stats = part.stats;
              final medal = rank < 3 ? ['🥇', '🥈', '🥉'][rank] : '#${rank + 1}';
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 30,
                            child: Text(
                              medal,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            part.player.avatar,
                            style: const TextStyle(fontSize: 20),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              part.player.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            '${part.finalScore ?? 0}',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: BowlingColors.lime,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _StatChip(label: 'X Strike', value: '${stats.strikes}'),
                          _StatChip(label: '/ Spare', value: '${stats.spares}'),
                          _StatChip(label: 'Open', value: '${stats.opens}'),
                          _StatChip(label: '- Gutter', value: '${stats.gutters}'),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 14),
            FilledButton.icon(
              key: const Key('result_full_scoreboard_button'),
              onPressed: () => _openFullScoreboard(context),
              icon: const Icon(Icons.screen_rotation_alt_rounded, size: 18),
              label: Text(
                isId ? 'Lihat Scoreboard Lengkap' : 'View Full Scoreboard',
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                onPlayAgain();
              },
              icon: const Icon(Icons.add),
              label: Text(isId ? 'Main Lagi' : 'Play Again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Full-width landscape arena scoreboard (read-only) so all 10 frames are
/// visible at once without horizontal scrolling.
class ScoreDetailScreen extends StatelessWidget {
  const ScoreDetailScreen({
    super.key,
    required this.game,
    required this.isId,
  });

  final GameRecord game;
  final bool isId;

  @override
  Widget build(BuildContext context) {
    final topScore = game.participants.isEmpty
        ? null
        : game.participants
              .map((p) => p.finalScore ?? 0)
              .reduce((a, b) => a > b ? a : b);
    final winner = game.participants.isEmpty
        ? null
        : game.participants.firstWhere(
            (p) => (p.finalScore ?? 0) == topScore,
            orElse: () => game.participants.first,
          );

    return Scaffold(
      backgroundColor: BowlingColors.arenaDeep,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              BowlingColors.arenaIndigoTop,
              BowlingColors.arenaIndigoMid,
              BowlingColors.arenaDeep,
            ],
            stops: [0, 0.46, 1],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      key: const Key('score_detail_back_button'),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back, size: 19),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xff162835),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(34, 34),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isId ? 'SCOREBOARD LENGKAP' : 'FULL SCOREBOARD',
                            style: const TextStyle(
                              color: BowlingColors.lime,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                              fontSize: 10,
                            ),
                          ),
                          Text(
                            game.displayTitle(isId),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xff20343d),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0x5559d5e8)),
                      ),
                      child: Text(
                        '${formatDateShort(game.completedAt ?? game.startedAt)} · ${formatTimeShort(game.startedAt)}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: BowlingColors.cyan,
                        ),
                      ),
                    ),
                    if (winner != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x28ffc928),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: BowlingColors.arenaGold),
                        ),
                        child: Text(
                          '🏆 ${winner.player.name} · ${winner.finalScore ?? 0}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: BowlingColors.arenaGold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                ArenaScoreboardHeader(
                  isId: isId,
                  playerColWidth: 110,
                  totalColWidth: 56,
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: game.participants.length,
                    itemBuilder: (_, index) {
                      final part = game.participants[index];
                      final isWinner =
                          topScore != null && (part.finalScore ?? 0) == topScore;
                      return ArenaScoreboardRow(
                        participant: part,
                        isActive: isWinner,
                        playerColWidth: 110,
                        totalColWidth: 56,
                        rowHeight: 56,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
