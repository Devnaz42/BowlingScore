import 'package:material_ui/material_ui.dart';

import '../models/bowling_scoring.dart';
import '../state/bowling_controller.dart';
import '../theme/bowling_theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.onSettings,
    required this.onSetup,
    required this.onResume,
    required this.onHistory,
    required this.onPlayers,
  });

  final BowlingController controller;
  final VoidCallback onSettings;
  final VoidCallback onSetup;
  final VoidCallback onResume;
  final VoidCallback onHistory;
  final VoidCallback onPlayers;

  Future<void> _confirmDiscardGame(BuildContext context) async {
    final isId = controller.isId;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isId ? 'Batalkan permainan berjalan?' : 'Discard active game?',
        ),
        content: Text(
          isId
              ? 'Skor permainan yang belum selesai ini akan dihapus. Riwayat permainan yang sudah selesai tetap aman.'
              : 'This unfinished game will be removed. Completed match history will remain safe.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(isId ? 'Kembali' : 'Keep'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xffe05353),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              await controller.discardActiveGame();
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: Text(isId ? 'Batalkan Game' : 'Discard Game'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final dark = controller.dark;
        final isId = controller.isId;
        final muted = dark ? const Color(0xff91a8b3) : const Color(0xff5d7180);
        final accent = dark ? BowlingColors.lime : const Color(0xff6b9912);
        final activeGame = controller.activeGame;
        final latestCompleted = controller.completedGames.isEmpty
            ? null
            : controller.completedGames.first;

        Widget circleAction(IconData icon, VoidCallback onTap, Key key) =>
            Material(
              color: Colors.transparent,
              child: InkWell(
                key: key,
                onTap: onTap,
                customBorder: const CircleBorder(),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xff162835) : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: dark
                          ? const Color(0xff526a79)
                          : const Color(0xffc6d5e0),
                    ),
                  ),
                  child: Icon(icon, size: 19),
                ),
              ),
            );

        return Scaffold(
          body: SafeArea(
            child: Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 104),
                  children: [
                    Row(
                      children: [
                        Text(
                          'LANE / 01',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                            color: accent,
                            fontSize: 12,
                          ),
                        ),
                        const Spacer(),
                        circleAction(
                          dark
                              ? Icons.light_mode_outlined
                              : Icons.dark_mode_outlined,
                          controller.toggleDarkMode,
                          const Key('home_theme_button'),
                        ),
                        const SizedBox(width: 8),
                        circleAction(
                          Icons.settings_outlined,
                          onSettings,
                          const Key('home_settings_button'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      isId
                          ? 'Skor akurat.\nFokus ke strike.'
                          : 'Score every roll.\nFocus on the strike.',
                      style: const TextStyle(
                        fontSize: 30,
                        height: 1.12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isId
                          ? 'Papan skor bowling untuk satu lane, sampai 6 pemain.'
                          : 'A bowling scoreboard for one lane, up to 6 players.',
                      style: TextStyle(color: muted, height: 1.45),
                    ),
                    if (activeGame != null || latestCompleted != null) ...[
                      const SizedBox(height: 16),
                      _StatusHighlightCard(
                        dark: dark,
                        isId: isId,
                        muted: muted,
                        inProgress: activeGame != null,
                        title: (activeGame ?? latestCompleted)!.displayTitle(
                          isId,
                        ),
                        subtitle: activeGame != null
                            ? '${activeGame.participants.length} ${isId ? 'pemain' : 'players'} · Frame ${BowlingScoring.currentFrameNumber(activeGame.participants.first.rolls)}'
                            : '${latestCompleted!.participants.length} ${isId ? 'pemain' : 'players'} · ${formatDateShort(latestCompleted.startedAt)}',
                        onAction: activeGame != null ? onResume : onHistory,
                        onDiscard: activeGame != null
                            ? () => _confirmDiscardGame(context)
                            : null,
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('home_new_game_button'),
                        onPressed: onSetup,
                        icon: const Icon(Icons.add, size: 19),
                        label: Text(isId ? 'Permainan Baru' : 'New Game'),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isId ? 'Rata-rata pemain' : 'Player averages',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: onPlayers,
                          child: Text(
                            isId ? 'KELOLA →' : 'MANAGE →',
                            style: TextStyle(color: muted, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (controller.players.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            isId
                                ? 'Belum ada pemain. Tambahkan di menu Pemain.'
                                : 'No players yet. Add one in Players.',
                          ),
                        ),
                      )
                    else
                      ...controller.players.take(4).map((p) {
                        final avg = controller.averageForPlayer(p.id);
                        final gamesCount =
                            controller.playerScores[p.id]?.length ?? 0;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: dark
                                ? const Color(0xff111e29)
                                : Colors.white,
                            border: Border.all(
                              color: dark
                                  ? const Color(0xff2b414e)
                                  : const Color(0xffd4e0e8),
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              Text(
                                p.avatar,
                                style: const TextStyle(fontSize: 20),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      gamesCount == 0
                                          ? (isId
                                                ? 'Belum ada game selesai'
                                                : 'No completed games yet')
                                          : '$gamesCount ${isId ? 'game selesai' : 'completed games'}',
                                      style: TextStyle(
                                        color: muted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                avg?.toString() ?? '—',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: avg != null
                                      ? accent
                                      : Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                            ],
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
                    activeIndex: 1,
                    isId: isId,
                    onHistory: onHistory,
                    onHome: () {},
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

class _StatusHighlightCard extends StatelessWidget {
  const _StatusHighlightCard({
    required this.dark,
    required this.isId,
    required this.muted,
    required this.inProgress,
    required this.title,
    required this.subtitle,
    required this.onAction,
    this.onDiscard,
  });

  final bool dark;
  final bool isId;
  final Color muted;
  final bool inProgress;
  final String title;
  final String subtitle;
  final VoidCallback onAction;
  final VoidCallback? onDiscard;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: dark ? const Color(0xff13252e) : Colors.white,
        border: Border.all(color: BowlingColors.lime),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0xff20343d)
                      : const Color(0xffe0f2f2),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  '• ${inProgress ? (isId ? 'PERMAINAN BERJALAN' : 'GAME IN PROGRESS') : (isId ? 'PERMAINAN SELESAI' : 'LAST COMPLETED GAME')}',
                  style: TextStyle(
                    fontSize: 11,
                    color: dark ? BowlingColors.cyan : BowlingColors.cyanLight,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              if (onDiscard != null)
                TextButton.icon(
                  key: const Key('home_discard_game_button'),
                  onPressed: onDiscard,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xffff7a7a),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.close_rounded, size: 15),
                  label: Text(
                    isId ? 'Batalkan' : 'Discard',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(
                inProgress
                    ? Icons.sports_score_rounded
                    : Icons.check_circle_outline,
                color: BowlingColors.lime,
                size: 28,
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: BowlingColors.lime),
                minimumSize: const Size(0, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                inProgress
                    ? (isId ? 'Lanjutkan Permainan →' : 'Resume Game →')
                    : (isId
                          ? 'Lihat Riwayat Pertandingan →'
                          : 'View Match History →'),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: dark
                      ? BowlingColors.lime
                      : BowlingColors.limeDarkText,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
