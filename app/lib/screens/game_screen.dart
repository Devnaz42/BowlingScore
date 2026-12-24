import 'package:material_ui/material_ui.dart';

import '../models/bowling_models.dart';
import '../models/bowling_scoring.dart';
import '../state/bowling_controller.dart';
import '../theme/bowling_theme.dart';
import '../widgets/arena_scoreboard.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.controller,
    required this.onGameCompleted,
  });

  final BowlingController controller;
  final ValueChanged<GameRecord> onGameCompleted;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  int activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _syncInitialActivePlayer();
  }

  void _syncInitialActivePlayer() {
    final game = widget.controller.activeGame;
    if (game == null || game.participants.isEmpty) return;
    final unfinished = <int>[];
    for (var i = 0; i < game.participants.length; i++) {
      if (!game.participants[i].isComplete) unfinished.add(i);
    }
    if (unfinished.isEmpty) {
      activeIndex = 0;
      return;
    }
    final minCompleted = unfinished
        .map((i) => BowlingScoring.completedFrames(game.participants[i].rolls))
        .reduce((a, b) => a < b ? a : b);
    activeIndex = unfinished.firstWhere(
      (i) =>
          BowlingScoring.completedFrames(game.participants[i].rolls) ==
          minCompleted,
      orElse: () => unfinished.first,
    );
  }

  Future<void> _handleRoll(int pins) async {
    final game = widget.controller.activeGame;
    if (game == null || game.participants.isEmpty) return;
    final clampedIndex = activeIndex.clamp(0, game.participants.length - 1);
    final currentParticipant = game.participants[clampedIndex];
    if (!BowlingScoring.isValidRoll(currentParticipant.rolls, pins)) return;

    final framesBefore = BowlingScoring.completedFrames(
      currentParticipant.rolls,
    );
    await widget.controller.recordRoll(currentParticipant.player.id, pins);
    if (!mounted) return;

    final updatedGame = widget.controller.activeGame;
    if (updatedGame == null) return;
    final updatedParticipant = updatedGame.participants[clampedIndex];
    final framesAfter = BowlingScoring.completedFrames(
      updatedParticipant.rolls,
    );

    if (framesAfter > framesBefore && updatedGame.participants.length > 1) {
      final unfinished = <int>[];
      for (var i = 0; i < updatedGame.participants.length; i++) {
        if (!updatedGame.participants[i].isComplete) unfinished.add(i);
      }
      if (unfinished.isNotEmpty) {
        final nextFrame = unfinished
            .map(
              (i) => BowlingScoring.completedFrames(
                updatedGame.participants[i].rolls,
              ),
            )
            .reduce((a, b) => a < b ? a : b);

        for (var step = 1; step <= updatedGame.participants.length; step++) {
          final candidate = (clampedIndex + step) % updatedGame.participants.length;
          final candRolls = updatedGame.participants[candidate].rolls;
          if (!BowlingScoring.isComplete(candRolls) &&
              BowlingScoring.completedFrames(candRolls) == nextFrame) {
            setState(() => activeIndex = candidate);
            return;
          }
        }
      }
    }
    setState(() {});
  }

  Future<void> _handleUndo() async {
    final undonePlayerId = await widget.controller.undoLastRoll();
    if (!mounted || undonePlayerId == null) return;
    final game = widget.controller.activeGame;
    if (game == null) return;
    final idx = game.participants.indexWhere(
      (p) => p.player.id == undonePlayerId,
    );
    setState(() {
      if (idx >= 0) activeIndex = idx;
    });
  }

  Future<void> _handleComplete() async {
    final finished = await widget.controller.completeActiveGame();
    if (!mounted || finished == null) return;
    widget.onGameCompleted(finished);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final game = widget.controller.activeGame;
        if (game == null || game.participants.isEmpty) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final isId = widget.controller.isId;
        final safeActive = activeIndex.clamp(0, game.participants.length - 1);
        final activeParticipant = game.participants[safeActive];
        final activeRolls = activeParticipant.rolls;
        final maxPins = BowlingScoring.maxValidPins(activeRolls);
        final isFresh = BowlingScoring.isFreshRack(activeRolls);
        final isPlayerDone = maxPins < 0;
        final currentFrame = BowlingScoring.currentFrameNumber(activeRolls);
        final hasAnyRoll = game.participants.any((p) => p.rolls.isNotEmpty);
        final allComplete = game.allPlayersComplete;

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
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    // Left: Arena Scoreboard
                    Expanded(
                      flex: 11,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              IconButton(
                                key: const Key('game_back_button'),
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(Icons.arrow_back, size: 19),
                                style: IconButton.styleFrom(
                                  backgroundColor: const Color(0xff162835),
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(34, 34),
                                  padding: EdgeInsets.zero,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'ARENA SCOREBOARD',
                                    style: TextStyle(
                                      color: BowlingColors.lime,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.5,
                                      fontSize: 10,
                                    ),
                                  ),
                                  Text(
                                    formatGameSessionTitle(game.startedAt, isId),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xff20343d),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: const Color(0x5559d5e8),
                                  ),
                                ),
                                child: Text(
                                  'FRAME $currentFrame',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: BowlingColors.cyan,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ArenaScoreboardHeader(isId: isId),
                          Expanded(
                            child: ListView.builder(
                              itemCount: game.participants.length,
                              itemBuilder: (_, index) => ArenaScoreboardRow(
                                participant: game.participants[index],
                                isActive: index == safeActive,
                                onTap: () => setState(() => activeIndex = index),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Right: Smart Bowling Pin Keypad
                    SizedBox(
                      width: 236,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xff101c28),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xff2f4659)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Text(
                                  activeParticipant.player.avatar,
                                  style: const TextStyle(fontSize: 20),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    activeParticipant.player.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isPlayerDone
                                  ? (isId
                                        ? 'Semua 10 frame selesai'
                                        : 'All 10 frames complete')
                                  : (isId
                                        ? 'Frame $currentFrame · $maxPins pin tersisa'
                                        : 'Frame $currentFrame · $maxPins pins standing'),
                              style: const TextStyle(
                                color: BowlingColors.cyan,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            // Numeric keypad 0 (-) to 9
                            _KeypadRow(
                              pins: const [0, 1, 2, 3, 4],
                              maxValidPins: maxPins,
                              onTapPin: _handleRoll,
                            ),
                            const SizedBox(height: 5),
                            _KeypadRow(
                              pins: const [5, 6, 7, 8, 9],
                              maxValidPins: maxPins,
                              onTapPin: _handleRoll,
                            ),
                            const SizedBox(height: 6),
                            // Dedicated Strike (X) / Spare (/) action button
                            SizedBox(
                              height: 38,
                              child: FilledButton(
                                key: Key(
                                  isFresh ? 'pin_strike_btn' : 'pin_spare_btn',
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: isFresh
                                      ? BowlingColors.lime
                                      : BowlingColors.cyan,
                                  foregroundColor: BowlingColors.limeDarkText,
                                  disabledBackgroundColor: const Color(
                                    0xff1a2936,
                                  ),
                                  disabledForegroundColor: Colors.white30,
                                  minimumSize: const Size(0, 38),
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                ),
                                onPressed: isPlayerDone
                                    ? null
                                    : () => _handleRoll(maxPins),
                                child: Text(
                                  isPlayerDone
                                      ? (isId ? 'FRAME SELESAI' : 'COMPLETE')
                                      : isFresh
                                      ? 'X  STRIKE (10)'
                                      : '/  SPARE ($maxPins)',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ),
                            const Spacer(),
                            // Undo & Finish actions
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 36,
                                    child: OutlinedButton.icon(
                                      key: const Key('game_undo_button'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        disabledForegroundColor: Colors.white30,
                                        minimumSize: const Size(0, 36),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        side: const BorderSide(
                                          color: Color(0xff4a6375),
                                        ),
                                      ),
                                      onPressed: hasAnyRoll ? _handleUndo : null,
                                      icon: const Icon(Icons.undo, size: 15),
                                      label: Text(
                                        isId ? 'Undo' : 'Undo',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: SizedBox(
                                    height: 36,
                                    child: FilledButton(
                                      key: const Key('game_finish_button'),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: BowlingColors.orange,
                                        foregroundColor:
                                            BowlingColors.limeDarkText,
                                        disabledBackgroundColor: const Color(
                                          0xff1a2936,
                                        ),
                                        disabledForegroundColor: Colors.white30,
                                        minimumSize: const Size(0, 36),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                      onPressed: allComplete
                                          ? _handleComplete
                                          : null,
                                      child: Text(
                                        isId ? 'Selesai' : 'Finish',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _KeypadRow extends StatelessWidget {
  const _KeypadRow({
    required this.pins,
    required this.maxValidPins,
    required this.onTapPin,
  });

  final List<int> pins;
  final int maxValidPins;
  final ValueChanged<int> onTapPin;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < pins.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: SizedBox(
              height: 36,
              child: FilledButton(
                key: Key('pin_btn_${pins[i]}'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xff182866),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xff132033),
                  disabledForegroundColor: Colors.white24,
                  minimumSize: const Size(0, 36),
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(7),
                    side: BorderSide(
                      color: (maxValidPins >= 0 && pins[i] <= maxValidPins)
                          ? const Color(0xff788dff)
                          : const Color(0xff233447),
                    ),
                  ),
                ),
                onPressed: (maxValidPins >= 0 && pins[i] <= maxValidPins)
                    ? () => onTapPin(pins[i])
                    : null,
                child: Text(
                  pins[i] == 0 ? '−' : '${pins[i]}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
