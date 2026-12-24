import 'package:app/models/bowling_scoring.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UAS & PRD Acceptance Tests', () {
    test('perfect game (12 strikes) scores 300', () {
      final rolls = List<int>.filled(12, 10);
      expect(BowlingScoring.total(rolls), 300);
      expect(BowlingScoring.runningTotal(rolls), 300);
      expect(BowlingScoring.isComplete(rolls), isTrue);
      final stats = BowlingScoring.stats(rolls);
      expect(stats.strikes, 12);
      expect(stats.spares, 0);
      expect(stats.opens, 0);
      expect(stats.gutters, 0);
    });

    test('nine then zero each frame scores 90', () {
      final rolls = List<int>.generate(20, (i) => i.isEven ? 9 : 0);
      expect(BowlingScoring.total(rolls), 90);
      expect(BowlingScoring.isComplete(rolls), isTrue);
      final stats = BowlingScoring.stats(rolls);
      expect(stats.opens, 10);
      expect(stats.gutters, 10);
    });

    test('spare 5+5 every frame with 5 bonus scores 150', () {
      final rolls = <int>[
        for (var i = 0; i < 9; i++) ...[5, 5],
        5,
        5,
        5,
      ];
      expect(BowlingScoring.total(rolls), 150);
      expect(BowlingScoring.isComplete(rolls), isTrue);
      final stats = BowlingScoring.stats(rolls);
      expect(stats.spares, 10);
      expect(stats.strikes, 0);
    });

    test('second roll cannot exceed remaining pins (7 then 5 rejected)', () {
      final rolls = [7];
      expect(BowlingScoring.isValidRoll(rolls, 5), isFalse);
      expect(BowlingScoring.isValidRoll(rolls, 3), isTrue);
      expect(BowlingScoring.maxValidPins(rolls), 3);
      expect(BowlingScoring.isFreshRack(rolls), isFalse);
    });

    test('tenth frame X-7-5 rejected and X-7-3 accepted', () {
      final base = [
        for (var i = 0; i < 9; i++) ...[0, 0],
        10,
        7,
      ];
      expect(BowlingScoring.isValidRoll(base, 5), isFalse);
      expect(BowlingScoring.isValidRoll(base, 3), isTrue);
      expect(BowlingScoring.isFreshRack(base), isFalse);
    });
  });

  group('Frame transition & edge-case validation', () {
    test('first roll of frame 2 allows 0..10 after open frame 1', () {
      final afterFrame1 = [7, 2];
      expect(BowlingScoring.maxValidPins(afterFrame1), 10);
      expect(BowlingScoring.isFreshRack(afterFrame1), isTrue);
      expect(BowlingScoring.isValidRoll(afterFrame1, 10), isTrue);
      expect(BowlingScoring.isValidRoll(afterFrame1, 8), isTrue);
      expect(BowlingScoring.runningTotal(afterFrame1), 9);
    });

    test('tenth frame allows 0..10 after 9 open frames', () {
      final after9Open = List<int>.generate(18, (i) => i.isEven ? 9 : 0);
      expect(BowlingScoring.isComplete(after9Open), isFalse);
      expect(BowlingScoring.maxValidPins(after9Open), 10);
      expect(BowlingScoring.isFreshRack(after9Open), isTrue);
      expect(BowlingScoring.isValidRoll(after9Open, 10), isTrue);
      expect(BowlingScoring.currentFrameNumber(after9Open), 10);
    });

    test('tenth frame open ends after 2 rolls', () {
      final finished = [
        for (var i = 0; i < 9; i++) ...[0, 0],
        4,
        3,
      ];
      expect(BowlingScoring.isComplete(finished), isTrue);
      expect(BowlingScoring.isValidRoll(finished, 0), isFalse);
      expect(BowlingScoring.total(finished), 7);
    });

    test('gutter then 10 is spare (not strike) and allows bonus in frame 10', () {
      expect(BowlingScoring.isFreshRack([0]), isFalse);
      expect(BowlingScoring.isValidRoll([0], 10), isTrue);
      final frame10GutterSpare = [
        for (var i = 0; i < 9; i++) ...[0, 0],
        0,
        10,
      ];
      expect(BowlingScoring.isComplete(frame10GutterSpare), isFalse);
      expect(BowlingScoring.isFreshRack(frame10GutterSpare), isTrue);
      expect(BowlingScoring.isValidRoll(frame10GutterSpare, 10), isTrue);
    });
  });

  group('Official USBC frame box symbols', () {
    test('frames 1..9 symbols', () {
      expect(BowlingScoring.frameBoxSymbols([], 0), ['', '']);
      expect(BowlingScoring.frameBoxSymbols([10], 0), ['', 'X']);
      expect(BowlingScoring.frameBoxSymbols([7], 0), ['7', '']);
      expect(BowlingScoring.frameBoxSymbols([7, 2], 0), ['7', '2']);
      expect(BowlingScoring.frameBoxSymbols([9, 0], 0), ['9', '-']);
      expect(BowlingScoring.frameBoxSymbols([0, 0], 0), ['-', '-']);
      expect(BowlingScoring.frameBoxSymbols([5, 5], 0), ['5', '/']);
      expect(BowlingScoring.frameBoxSymbols([0, 10], 0), ['-', '/']);
    });

    test('frame 10 symbols cover all combinations', () {
      expect(BowlingScoring.frameBoxSymbols([10, 10, 10], 9), ['X', 'X', 'X']);
      expect(BowlingScoring.frameBoxSymbols([10, 10, 9], 9), ['X', 'X', '9']);
      expect(BowlingScoring.frameBoxSymbols([10, 10, 0], 9), ['X', 'X', '-']);
      expect(BowlingScoring.frameBoxSymbols([10, 7, 3], 9), ['X', '7', '/']);
      expect(BowlingScoring.frameBoxSymbols([10, 7, 2], 9), ['X', '7', '2']);
      expect(BowlingScoring.frameBoxSymbols([10, 0, 10], 9), ['X', '-', '/']);
      expect(BowlingScoring.frameBoxSymbols([5, 5, 10], 9), ['5', '/', 'X']);
      expect(BowlingScoring.frameBoxSymbols([5, 5, 0], 9), ['5', '/', '-']);
      expect(BowlingScoring.frameBoxSymbols([0, 10, 10], 9), ['-', '/', 'X']);
      expect(BowlingScoring.frameBoxSymbols([9, 0], 9), ['9', '-', '']);
    });
  });

  group('Arena callout detection', () {
    test('detects STRIKE, DOUBLE, TURKEY, FOUR-BAGGER, SPARE, PERFECT 300', () {
      expect(BowlingScoring.detectRollCallout([], 10), 'STRIKE!');
      expect(BowlingScoring.detectRollCallout([10], 10), 'DOUBLE!');
      expect(BowlingScoring.detectRollCallout([10, 10], 10), 'TURKEY!');
      expect(BowlingScoring.detectRollCallout([10, 10, 10], 10), 'FOUR-BAGGER!');
      expect(
        BowlingScoring.detectRollCallout(List<int>.filled(11, 10), 10),
        'PERFECT 300!',
      );
      expect(BowlingScoring.detectRollCallout([7], 3), 'SPARE!');
      // Gutter then 10 is a SPARE, not a STRIKE
      expect(BowlingScoring.detectRollCallout([0], 10), 'SPARE!');
      expect(BowlingScoring.detectRollCallout([7], 2), isNull);
    });
  });
}
