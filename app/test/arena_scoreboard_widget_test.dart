import 'package:app/models/bowling_models.dart';
import 'package:app/screens/result_screen.dart';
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

  test('GameRecord.displayTitle uses custom title or fallback with time', () {
    final started = DateTime(2026, 12, 24, 12, 15); // Thursday afternoon
    final named = GameRecord(
      id: 'g1',
      title: 'Turnamen Kelas 5A',
      status: 'completed',
      startedAt: started,
      participants: const [],
    );
    expect(named.displayTitle(true), 'Turnamen Kelas 5A');
    expect(named.displayTitle(false), 'Turnamen Kelas 5A');

    final untitled = GameRecord(
      id: 'g2',
      title: '   ',
      status: 'in_progress',
      startedAt: started,
      participants: const [],
    );
    expect(untitled.displayTitle(true), 'Kamis siang · 12:15');
    expect(untitled.displayTitle(false), 'Thursday afternoon · 12:15');
  });

  testWidgets('ScoreDetailScreen renders full landscape board with game title', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final game = GameRecord(
      id: 'g3',
      title: 'Bowling Malam Minggu',
      status: 'completed',
      startedAt: DateTime(2026, 12, 24, 19, 30),
      completedAt: DateTime(2026, 12, 24, 20, 15),
      participants: [
        GameParticipant(
          player: Player(
            id: 'p1',
            name: 'Komang',
            avatar: '🎳',
            createdAt: DateTime(2026, 12, 24),
          ),
          position: 0,
          rolls: List<int>.filled(12, 10),
        ),
        GameParticipant(
          player: Player(
            id: 'p2',
            name: 'Andi',
            avatar: '🐯',
            createdAt: DateTime(2026, 12, 24),
          ),
          position: 1,
          rolls: List<int>.generate(20, (i) => i.isEven ? 9 : 0),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(home: ScoreDetailScreen(game: game, isId: true)),
    );

    expect(find.text('Bowling Malam Minggu'), findsOneWidget);
    expect(find.text('SCOREBOARD LENGKAP'), findsOneWidget);
    expect(find.text('🏆 Komang · 300'), findsOneWidget);
    expect(find.text('300'), findsNWidgets(2));
    // Komang's Frame 3 (90) + Andi's Frame 10 (90) + Andi's Total (90)
    expect(find.text('90'), findsNWidgets(3));
  });
}
