import 'package:material_ui/material_ui.dart';

import '../models/bowling_models.dart';
import '../models/bowling_scoring.dart';
import '../theme/bowling_theme.dart';

/// Authentic bowling alley scoreboard header (`PLAYER | 1 .. 10 | TOTAL`).
class ArenaScoreboardHeader extends StatelessWidget {
  const ArenaScoreboardHeader({
    super.key,
    required this.isId,
    this.playerColWidth = 92,
    this.totalColWidth = 48,
  });

  final bool isId;
  final double playerColWidth;
  final double totalColWidth;

  @override
  Widget build(BuildContext context) {
    const labelStyle = TextStyle(
      color: Colors.white70,
      fontSize: 10,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.8,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: playerColWidth,
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(isId ? 'PEMAIN' : 'PLAYER', style: labelStyle),
            ),
          ),
          ...List.generate(
            10,
            (i) => Expanded(
              flex: i == 9 ? 14 : 10,
              child: Center(
                child: Text(
                  '${i + 1}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: totalColWidth,
            child: Center(
              child: Text(isId ? 'TOTAL' : 'TOTAL', style: labelStyle),
            ),
          ),
        ],
      ),
    );
  }
}

/// Authentic bowling alley scoreboard lane row for one player:
/// - Frames 1–9: 2 top sub-boxes (`R1 | R2`, strike `X` in upper-right box) + bottom cumulative score.
/// - Frame 10: 3 top sub-boxes (`R1 | R2 | R3`) + bottom cumulative score.
/// - Rightmost column: live running total (latest finalized frame score).
class ArenaScoreboardRow extends StatelessWidget {
  const ArenaScoreboardRow({
    super.key,
    required this.participant,
    this.isActive = false,
    this.onTap,
    this.playerColWidth = 92,
    this.totalColWidth = 48,
    this.rowHeight = 52,
  });

  final GameParticipant participant;
  final bool isActive;
  final VoidCallback? onTap;
  final double playerColWidth;
  final double totalColWidth;
  final double rowHeight;

  @override
  Widget build(BuildContext context) {
    final rolls = participant.rolls;
    final frameRolls = BowlingScoring.frameRolls(rolls);
    final frameScores = BowlingScoring.frameScores(rolls);
    final running = BowlingScoring.runningTotal(rolls);
    final currentFrameIdx = BowlingScoring.currentFrameNumber(rolls) - 1;
    final completed = BowlingScoring.isComplete(rolls);

    final bgColor = isActive
        ? BowlingColors.arenaGold
        : BowlingColors.arenaBlue;
    final borderColor = isActive
        ? const Color(0xffffe27a)
        : const Color(0xff4c5cd6);
    final primaryText = isActive ? const Color(0xff0f1424) : Colors.white;
    final dividerColor = isActive
        ? const Color(0x44000000)
        : const Color(0x44ffffff);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: rowHeight,
          margin: const EdgeInsets.symmetric(vertical: 3),
          decoration: BoxDecoration(
            color: bgColor,
            gradient: isActive
                ? const LinearGradient(
                    colors: [Color(0xffffd84d), Color(0xfff5b915)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  )
                : const LinearGradient(
                    colors: [Color(0xff202b8a), Color(0xff141c5e)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
            border: Border.all(color: borderColor, width: isActive ? 1.5 : 1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              // Player column
              SizedBox(
                width: playerColWidth,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    children: [
                      Text(
                        participant.player.avatar,
                        style: const TextStyle(fontSize: 17),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          participant.player.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: primaryText,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Frames 1..10
              ...List.generate(10, (frameIdx) {
                final symbols = BowlingScoring.frameBoxSymbols(
                  frameRolls[frameIdx],
                  frameIdx,
                );
                final score = frameScores[frameIdx];
                final isCurrentFrame =
                    isActive && !completed && frameIdx == currentFrameIdx;
                return Expanded(
                  flex: frameIdx == 9 ? 14 : 10,
                  child: _ArenaFrameCell(
                    symbols: symbols,
                    score: score,
                    isActiveRow: isActive,
                    isCurrentFrame: isCurrentFrame,
                    dividerColor: dividerColor,
                    primaryText: primaryText,
                  ),
                );
              }),
              // Running / Final Total column
              Container(
                width: totalColWidth,
                decoration: BoxDecoration(
                  color: isActive
                      ? const Color(0x1f000000)
                      : const Color(0x33070b2b),
                  border: Border(left: BorderSide(color: dividerColor)),
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(7),
                  ),
                ),
                child: Center(
                  child: Text(
                    running?.toString() ?? '—',
                    style: TextStyle(
                      color: isActive ? const Color(0xff0f1424) : BowlingColors.lime,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArenaFrameCell extends StatelessWidget {
  const _ArenaFrameCell({
    required this.symbols,
    required this.score,
    required this.isActiveRow,
    required this.isCurrentFrame,
    required this.dividerColor,
    required this.primaryText,
  });

  final List<String> symbols;
  final int? score;
  final bool isActiveRow;
  final bool isCurrentFrame;
  final Color dividerColor;
  final Color primaryText;

  Color _symbolColor(String symbol) {
    if (symbol == 'X') {
      return isActiveRow ? const Color(0xffb71c1c) : BowlingColors.lime;
    }
    if (symbol == '/') {
      return isActiveRow ? const Color(0xff0d47a1) : BowlingColors.cyan;
    }
    if (symbol == '-') {
      return isActiveRow ? Colors.black54 : Colors.white54;
    }
    return primaryText;
  }

  @override
  Widget build(BuildContext context) {
    final isTenth = symbols.length == 3;
    return Container(
      decoration: BoxDecoration(
        color: isCurrentFrame ? const Color(0x28ffffff) : null,
        border: Border(
          left: BorderSide(color: dividerColor),
        ),
      ),
      child: Column(
        children: [
          // Upper roll sub-boxes (2 boxes for frames 1–9, 3 boxes for frame 10)
          SizedBox(
            height: 20,
            child: Row(
              children: List.generate(symbols.length, (slot) {
                final sym = symbols[slot];
                // Traditional bowling monitor styling:
                // Frame 1-9: right box (slot 1) has left+bottom border; left slot has bottom border
                // Frame 10: all 3 boxes separated with crisp bottom+left borders
                final hasInnerBoxBg =
                    (isTenth && sym.isNotEmpty) || (!isTenth && slot == 1);
                return Expanded(
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: hasInnerBoxBg
                          ? (isActiveRow
                                ? const Color(0x14000000)
                                : const Color(0x24000000))
                          : null,
                      border: Border(
                        left: slot > 0
                            ? BorderSide(color: dividerColor, width: 0.8)
                            : BorderSide.none,
                        bottom: BorderSide(color: dividerColor, width: 0.8),
                      ),
                    ),
                    child: Text(
                      sym,
                      style: TextStyle(
                        color: _symbolColor(sym),
                        fontSize: 10,
                        fontWeight: (sym == 'X' || sym == '/')
                            ? FontWeight.w900
                            : FontWeight.w700,
                        height: 1,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          // Lower cumulative score area
          Expanded(
            child: Center(
              child: Text(
                score?.toString() ?? '',
                style: TextStyle(
                  color: primaryText,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
