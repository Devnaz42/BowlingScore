class PlayerGameStats {
  const PlayerGameStats({
    required this.strikes,
    required this.spares,
    required this.opens,
    required this.gutters,
  });

  final int strikes;
  final int spares;
  final int opens;
  final int gutters;
}

class BowlingScoring {
  /// Returns maximum valid pin count (0..10) for the next roll,
  /// or -1 if the 10-frame game is already complete.
  static int maxValidPins(List<int> prior) {
    var i = 0;
    for (var frame = 0; frame < 9; frame++) {
      if (i >= prior.length) return 10;
      if (prior[i] == 10) {
        i++;
      } else {
        if (i + 1 >= prior.length) return 10 - prior[i];
        i += 2;
      }
    }
    final t = prior.sublist(i);
    if (t.isEmpty) return 10;
    if (t.length == 1) {
      return t[0] == 10 ? 10 : 10 - t[0];
    }
    if (t.length == 2) {
      if (t[0] == 10) {
        return t[1] == 10 ? 10 : 10 - t[1];
      }
      if (t[0] + t[1] == 10) return 10;
      return -1;
    }
    return -1;
  }

  /// Whether the next roll is thrown at a fresh 10-pin rack
  /// (so knocking down 10 pins is a Strike 'X' rather than a Spare '/').
  static bool isFreshRack(List<int> prior) {
    var i = 0;
    for (var frame = 0; frame < 9; frame++) {
      if (i >= prior.length) return true;
      if (prior[i] == 10) {
        i++;
      } else {
        if (i + 1 >= prior.length) return false;
        i += 2;
      }
    }
    final t = prior.sublist(i);
    if (t.isEmpty) return true;
    if (t.length == 1) return t[0] == 10;
    if (t.length == 2) {
      if (t[0] == 10 && t[1] == 10) return true;
      if (t[0] < 10 && t[0] + t[1] == 10) return true;
      return false;
    }
    return false;
  }

  static bool isComplete(List<int> r) => maxValidPins(r) == -1;

  static bool isValidRoll(List<int> prior, int pins) {
    final max = maxValidPins(prior);
    return max >= 0 && pins >= 0 && pins <= max;
  }

  static List<int?> frameScores(List<int> r) {
    final out = <int?>[];
    var i = 0;
    var total = 0;
    for (var n = 0; n < 10; n++) {
      if (i >= r.length) break;
      if (n < 9) {
        if (r[i] == 10) {
          if (i + 2 >= r.length) break;
          total += 10 + r[i + 1] + r[i + 2];
          i++;
        } else {
          if (i + 1 >= r.length) break;
          final sum = r[i] + r[i + 1];
          if (sum == 10) {
            if (i + 2 >= r.length) break;
            total += 10 + r[i + 2];
          } else {
            total += sum;
          }
          i += 2;
        }
      } else {
        final t = r.sublist(i);
        if (t.length < 2) break;
        if ((t[0] == 10 || t[0] + t[1] == 10) && t.length < 3) break;
        total += t.take(3).fold(0, (a, b) => a + b);
        i = r.length;
      }
      out.add(total);
    }
    while (out.length < 10) {
      out.add(null);
    }
    return out;
  }

  /// Final total score once frame 10 is finalized, or null if incomplete.
  static int? total(List<int> r) => frameScores(r)[9];

  /// Latest finalized cumulative score during an ongoing or finished game.
  static int? runningTotal(List<int> r) {
    final scores = frameScores(r);
    for (var i = scores.length - 1; i >= 0; i--) {
      if (scores[i] != null) return scores[i];
    }
    return null;
  }

  static int completedFrames(List<int> r) {
    var i = 0;
    var count = 0;
    for (var frame = 0; frame < 9 && i < r.length; frame++) {
      if (r[i] == 10) {
        i++;
        count++;
      } else if (i + 1 < r.length) {
        i += 2;
        count++;
      } else {
        break;
      }
    }
    if (count == 9 && i < r.length) {
      final t = r.sublist(i);
      if (t.length >= 2 && ((t[0] != 10 && t[0] + t[1] != 10) || t.length >= 3)) {
        count = 10;
      }
    }
    return count;
  }

  /// Returns 1..10 for the player's current frame number.
  static int currentFrameNumber(List<int> r) {
    final completed = completedFrames(r);
    return completed >= 10 ? 10 : completed + 1;
  }

  static List<List<int>> frameRolls(List<int> r) {
    final out = <List<int>>[];
    var i = 0;
    for (var frame = 0; frame < 9 && i < r.length; frame++) {
      if (r[i] == 10) {
        out.add([10]);
        i++;
      } else {
        final end = i + 2 < r.length ? i + 2 : r.length;
        out.add(r.sublist(i, end));
        i = end;
      }
    }
    if (i < r.length) {
      out.add(r.sublist(i, i + 3 < r.length ? i + 3 : r.length));
    }
    while (out.length < 10) {
      out.add(<int>[]);
    }
    return out;
  }

  /// Official USBC box symbols for a frame:
  /// - Frames 0..8: returns 2 strings `[box1, box2]` (Strike is `['', 'X']`).
  /// - Frame 9 (10th): returns 3 strings `[box1, box2, box3]`.
  static List<String> frameBoxSymbols(List<int> frame, int frameIndex) {
    String pin(int v) => v == 0 ? '-' : '$v';
    if (frameIndex < 9) {
      if (frame.isEmpty) return const ['', ''];
      if (frame[0] == 10) return const ['', 'X'];
      if (frame.length == 1) return [pin(frame[0]), ''];
      final second = frame[0] + frame[1] == 10 ? '/' : pin(frame[1]);
      return [pin(frame[0]), second];
    }

    final boxes = ['', '', ''];
    if (frame.isNotEmpty) {
      boxes[0] = frame[0] == 10 ? 'X' : pin(frame[0]);
    }
    if (frame.length >= 2) {
      if (frame[0] == 10) {
        boxes[1] = frame[1] == 10 ? 'X' : pin(frame[1]);
      } else {
        boxes[1] = frame[0] + frame[1] == 10 ? '/' : pin(frame[1]);
      }
    }
    if (frame.length >= 3) {
      if (frame[0] == 10) {
        if (frame[1] == 10) {
          boxes[2] = frame[2] == 10 ? 'X' : pin(frame[2]);
        } else {
          boxes[2] = frame[1] + frame[2] == 10 ? '/' : pin(frame[2]);
        }
      } else if (frame[0] + frame[1] == 10) {
        boxes[2] = frame[2] == 10 ? 'X' : pin(frame[2]);
      }
    }
    return boxes;
  }

  /// Computes accurate strike, spare, open-frame, and gutter counts for a player.
  static PlayerGameStats stats(List<int> r) {
    final frames = frameRolls(r);
    var strikes = 0;
    var spares = 0;
    var opens = 0;
    final gutters = r.where((pins) => pins == 0).length;

    for (var idx = 0; idx < 10; idx++) {
      final f = frames[idx];
      if (f.isEmpty) continue;
      if (idx < 9) {
        if (f[0] == 10) {
          strikes++;
        } else if (f.length >= 2) {
          if (f[0] + f[1] == 10) {
            spares++;
          } else {
            opens++;
          }
        }
      } else {
        if (f[0] == 10) {
          strikes++;
          if (f.length >= 2) {
            if (f[1] == 10) {
              strikes++;
              if (f.length >= 3 && f[2] == 10) {
                strikes++;
              }
            } else if (f.length >= 3 && f[1] + f[2] == 10) {
              spares++;
            }
          }
        } else if (f.length >= 2) {
          if (f[0] + f[1] == 10) {
            spares++;
            if (f.length >= 3 && f[2] == 10) {
              strikes++;
            }
          } else {
            opens++;
          }
        }
      }
    }

    return PlayerGameStats(
      strikes: strikes,
      spares: spares,
      opens: opens,
      gutters: gutters,
    );
  }

  /// Detects celebratory bowling callout for a roll just thrown:
  /// returns 'PERFECT 300!', 'STRIKE!', 'DOUBLE!', 'TURKEY!', 'FOUR-BAGGER!',
  /// '`N` STRIKES!', 'SPARE!', or null for regular rolls.
  static String? detectRollCallout(List<int> priorRolls, int pins) {
    if (!isValidRoll(priorRolls, pins)) return null;
    final fresh = isFreshRack(priorRolls);
    final maxPins = maxValidPins(priorRolls);
    final next = [...priorRolls, pins];

    if (total(next) == 300) return 'PERFECT 300!';

    if (fresh && pins == 10) {
      var streak = 0;
      for (var i = next.length - 1; i >= 0; i--) {
        if (next[i] == 10 && isFreshRack(next.sublist(0, i))) {
          streak++;
        } else {
          break;
        }
      }
      if (streak == 1) return 'STRIKE!';
      if (streak == 2) return 'DOUBLE!';
      if (streak == 3) return 'TURKEY!';
      if (streak == 4) return 'FOUR-BAGGER!';
      return '$streak STRIKES!';
    }

    if (!fresh && pins == maxPins) {
      return 'SPARE!';
    }

    return null;
  }
}
