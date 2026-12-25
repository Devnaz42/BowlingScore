import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'models/bowling_models.dart';
import 'screens/game_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/players_screen.dart';
import 'screens/result_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/setup_screen.dart';
import 'state/bowling_controller.dart';
import 'theme/bowling_theme.dart';

final navigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BowlingApp());
}

class BowlingApp extends StatefulWidget {
  const BowlingApp({super.key});

  @override
  State<BowlingApp> createState() => _BowlingAppState();
}

class _BowlingAppState extends State<BowlingApp> {
  final BowlingController _controller = BowlingController();
  late final ThemeData _darkTheme = buildBowlingTheme(true);
  late final ThemeData _lightTheme = buildBowlingTheme(false);

  @override
  void initState() {
    super.initState();
    _controller.loadAll();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openGameScreen() async {
    GameRecord? completedGame;
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    if (mounted) {
      await navigatorKey.currentState!.push(
        MaterialPageRoute(
          builder: (_) => GameScreen(
            controller: _controller,
            onGameCompleted: (game) => completedGame = game,
          ),
        ),
      );
    }
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    if (mounted && completedGame != null) {
      final finished = completedGame!;
      await navigatorKey.currentState!.push(
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            game: finished,
            isId: _controller.isId,
            onPlayAgain: _openSetup,
          ),
        ),
      );
    }
  }

  void _openSetup() {
    navigatorKey.currentState!.push(
      MaterialPageRoute(
        builder: (_) => SetupScreen(
          controller: _controller,
          onStart: (orderedPlayers, gameTitle) {
            _controller.startNewGame(orderedPlayers, title: gameTitle);
            navigatorKey.currentState!.pop();
            _openGameScreen();
          },
        ),
      ),
    );
  }

  void _openSettings() {
    navigatorKey.currentState!.push(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(controller: _controller),
      ),
    );
  }

  void _openHistory({bool replace = false}) {
    final route = MaterialPageRoute(
      builder: (_) => HistoryScreen(
        controller: _controller,
        onPlayAgain: _openSetup,
        onHome: () => navigatorKey.currentState!.popUntil((r) => r.isFirst),
        onPlayers: () => _openPlayers(replace: true),
      ),
    );
    if (replace) {
      navigatorKey.currentState!.pushReplacement(route);
    } else {
      navigatorKey.currentState!.push(route);
    }
  }

  void _openPlayers({bool replace = false}) {
    final route = MaterialPageRoute(
      builder: (_) => PlayersScreen(
        controller: _controller,
        onHome: () => navigatorKey.currentState!.popUntil((r) => r.isFirst),
        onHistory: () => _openHistory(replace: true),
      ),
    );
    if (replace) {
      navigatorKey.currentState!.pushReplacement(route);
    } else {
      navigatorKey.currentState!.push(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _controller.darkModeNotifier,
      builder: (context, isDark, _) => MaterialApp(
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        title: 'Skor Bowling',
        theme: isDark ? _darkTheme : _lightTheme,
        home: HomeScreen(
          controller: _controller,
          onSettings: _openSettings,
          onSetup: _openSetup,
          onResume: _openGameScreen,
          onHistory: _openHistory,
          onPlayers: _openPlayers,
        ),
      ),
    );
  }
}
