import 'package:app/models/bowling_models.dart';
import 'package:app/widgets/arena_scoreboard.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'ArenaScoreboardRow renders X, /, -, numbers, Frame 10 3 boxes, and live running total',
    (tester) async {
      final player = Player(
        id: 'p1',
        name: 'Komang',
        avatar: '🎳',
        createdAt: DateTime(2026, 12, 24),
      );
      // Frame 1: Strike (X)
      // Frame 2: Spare (5, 5 -> 5 | /) => Frame 1 = 20
      // Frame 3: Open with gutter (9, 0 -> 9 | -) => Frame 2 = 39, Frame 3 = 48
      final participant = GameParticipant(
        player: player,
        position: 0,
        rolls: [10, 5, 5, 9, 0],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 720,
              child: ArenaScoreboardRow(
                participant: participant,
                isActive: true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Komang'), findsOneWidget);
      expect(find.text('X'), findsOneWidget);
      expect(find.text('/'), findsOneWidget);
      expect(find.text('-'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
      expect(find.text('39'), findsOneWidget);
      // Frame 3 score (48) + live running total column (48)
      expect(find.text('48'), findsNWidgets(2));
    },
  );

  testWidgets('ArenaScoreboardRow renders Frame 10 three strikes (300)', (
    tester,
  ) async {
    final player = Player(
      id: 'p2',
      name: 'Andi',
      avatar: '🐯',
      createdAt: DateTime(2026, 12, 24),
    );
    final participant = GameParticipant(
      player: player,
      position: 0,
      rolls: List<int>.filled(12, 10),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 720,
            child: ArenaScoreboardRow(participant: participant),
          ),
        ),
      ),
    );

    expect(find.text('X'), findsNWidgets(12));
    // Frame 10 cell (300) + Total column (300)
    expect(find.text('300'), findsNWidgets(2));
  });
}
