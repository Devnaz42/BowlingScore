import 'package:material_ui/material_ui.dart';

class BowlingColors {
  static const lime = Color(0xffc7f36b);
  static const limeDarkText = Color(0xff102015);
  static const cyan = Color(0xff59d5e8);
  static const cyanLight = Color(0xff087e92);
  static const orange = Color(0xffffad65);
  static const arenaGold = Color(0xffffc928);
  static const arenaBlue = Color(0xff1b2372);
  static const arenaDeep = Color(0xff090b1b);
  static const arenaIndigoTop = Color(0xff3930b7);
  static const arenaIndigoMid = Color(0xff17104f);

  static const avatars = ['🎳', '🐯', '🐼', '🦊', '🐸', '⭐'];
}

ThemeData buildBowlingTheme(bool dark) {
  final bg = dark ? const Color(0xff081019) : const Color(0xffeef3f7);
  final panel = dark ? const Color(0xff111e29) : Colors.white;
  final ink = dark ? const Color(0xffeef7f8) : const Color(0xff14232e);
  final line = dark ? const Color(0xff2b414e) : const Color(0xffd4e0e8);

  return ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: BowlingColors.lime,
      brightness: dark ? Brightness.dark : Brightness.light,
    ).copyWith(surface: panel, onSurface: ink),
    cardTheme: CardThemeData(
      color: panel,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: line),
      ),
    ),
    textTheme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light)
        .textTheme
        .apply(bodyColor: ink, displayColor: ink),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: BowlingColors.lime,
        foregroundColor: BowlingColors.limeDarkText,
        minimumSize: const Size(0, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
  );
}

String formatGameSessionTitle(DateTime dateTime, bool isId) {
  final daysId = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  final daysEn = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  final day = isId
      ? daysId[dateTime.weekday - 1]
      : daysEn[dateTime.weekday - 1];
  final hour = dateTime.hour;
  final part = isId
      ? (hour < 11
            ? 'pagi'
            : hour < 15
            ? 'siang'
            : hour < 19
            ? 'sore'
            : 'malam')
      : (hour < 12
            ? 'morning'
            : hour < 17
            ? 'afternoon'
            : 'evening');
  return '$day $part';
}

String formatDateShort(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

String formatTimeShort(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

class BowlingBottomNav extends StatelessWidget {
  const BowlingBottomNav({
    super.key,
    required this.activeIndex,
    required this.isId,
    required this.onHistory,
    required this.onHome,
    required this.onPlayers,
  });

  /// 0 = History, 1 = Home, 2 = Players
  final int activeIndex;
  final bool isId;
  final VoidCallback onHistory;
  final VoidCallback onHome;
  final VoidCallback onPlayers;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 58,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: dark ? const Color(0xff14232e) : const Color(0xfff9fbff),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildSlot(
            context,
            icon: Icons.history,
            label: isId ? 'Riwayat' : 'History',
            active: activeIndex == 0,
            onTap: onHistory,
          ),
          _buildSlot(
            context,
            icon: Icons.home_outlined,
            label: isId ? 'Beranda' : 'Home',
            active: activeIndex == 1,
            onTap: onHome,
          ),
          _buildSlot(
            context,
            icon: Icons.person_pin_outlined,
            label: isId ? 'Pemain' : 'Players',
            active: activeIndex == 2,
            onTap: onPlayers,
          ),
        ],
      ),
    );
  }

  Widget _buildSlot(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = dark ? BowlingColors.lime : const Color(0xff5b870a);
    final inactiveColor = dark
        ? const Color(0xff91a8b3)
        : const Color(0xff5d7180);

    final child = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: active ? activeColor : inactiveColor),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? activeColor : inactiveColor,
            ),
          ),
          if (active)
            Container(
              width: 34,
              height: 3,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                color: BowlingColors.orange,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );

    if (!active) return Expanded(child: child);
    return Expanded(
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: dark ? const Color(0xff203543) : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: child,
      ),
    );
  }
}
