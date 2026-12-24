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
              '${formatGameSessionTitle(game.startedAt, isId)} · ${formatDateShort(game.completedAt ?? game.startedAt)}',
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
            FilledButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ScoreDetailScreen(game: game, isId: isId),
                ),
              ),
              child: Text(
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
    return Scaffold(
      backgroundColor: BowlingColors.arenaDeep,
      appBar: AppBar(
        backgroundColor: BowlingColors.arenaDeep,
        foregroundColor: Colors.white,
        title: Text(isId ? 'Scoreboard Lengkap' : 'Full Scoreboard'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Text(
            '${formatGameSessionTitle(game.startedAt, isId)} · ${formatDateShort(game.completedAt ?? game.startedAt)}',
            style: const TextStyle(
              color: BowlingColors.cyan,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: 720,
              child: Column(
                children: [
                  ArenaScoreboardHeader(isId: isId),
                  ...game.participants.map(
                    (part) => ArenaScoreboardRow(
                      participant: part,
                      rowHeight: 58,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
