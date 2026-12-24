import 'package:material_ui/material_ui.dart';

import '../state/bowling_controller.dart';
import '../theme/bowling_theme.dart';
import 'result_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({
    super.key,
    required this.controller,
    required this.onPlayAgain,
    required this.onHome,
    required this.onPlayers,
  });

  final BowlingController controller;
  final VoidCallback onPlayAgain;
  final VoidCallback onHome;
  final VoidCallback onPlayers;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final isId = controller.isId;
        final history = controller.completedGames;

        return Scaffold(
          body: SafeArea(
            child: Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 100),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            controller.tr('PERJALANAN SKOR', 'SCORE JOURNEY'),
                            style: const TextStyle(
                              color: BowlingColors.lime,
                              fontSize: 12,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: controller.toggleDarkMode,
                          icon: CircleAvatar(
                            radius: 18,
                            child: Icon(
                              controller.dark
                                  ? Icons.light_mode_outlined
                                  : Icons.dark_mode_outlined,
                              size: 17,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      controller.tr(
                        'Riwayat &\nrata-rata',
                        'History &\naverages',
                      ),
                      style: const TextStyle(
                        fontSize: 29,
                        height: 1.08,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      controller.tr(
                        'Semua game selesai tersimpan permanen di SQLite lokal.',
                        'All completed games saved locally in SQLite.',
                      ),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (controller.players.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        controller.tr(
                          'Rata-rata per pemain',
                          'Average per player',
                        ),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 86,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: controller.players.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, idx) {
                            final p = controller.players[idx];
                            final scores = controller.playerScores[p.id] ?? [];
                            final avg = controller.averageForPlayer(p.id);
                            return Container(
                              width: 126,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Theme.of(context).dividerColor,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Text(p.avatar),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          p.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        avg?.toString() ?? '—',
                                        style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w900,
                                          color: BowlingColors.lime,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '(${scores.length}x)',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Text(
                      controller.tr('Daftar pertandingan', 'Completed matches'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (history.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Text(
                            controller.tr(
                              'Belum ada permainan selesai.',
                              'No completed games yet.',
                            ),
                          ),
                        ),
                      )
                    else
                      ...history.map((game) {
                        final date = formatDateShort(
                          game.completedAt ?? game.startedAt,
                        );
                        return Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ResultScreen(
                                  game: game,
                                  isId: isId,
                                  onPlayAgain: onPlayAgain,
                                ),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              formatGameSessionTitle(
                                                game.startedAt,
                                                isId,
                                              ),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 17,
                                              ),
                                            ),
                                            Text(
                                              '$date · ${game.participants.length} ${controller.tr('pemain', 'players')}',
                                              style: TextStyle(
                                                color: Theme.of(
                                                  context,
                                                ).colorScheme.onSurfaceVariant,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Chip(
                                        label: Text(
                                          controller.tr('SELESAI', 'COMPLETE'),
                                          style: const TextStyle(fontSize: 10),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(),
                                  ...game.participants.map(
                                    (part) => Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),
                                      child: Row(
                                        children: [
                                          Text(part.player.avatar),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(part.player.name),
                                          ),
                                          Text(
                                            '${part.finalScore ?? 0}',
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w900,
                                              color: BowlingColors.lime,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                  ],
                ),
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: 14,
                  child: BowlingBottomNav(
                    activeIndex: 0,
                    isId: isId,
                    onHistory: () {},
                    onHome: onHome,
                    onPlayers: onPlayers,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
