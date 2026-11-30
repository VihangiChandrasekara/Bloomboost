import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_theme.dart';
import '../utils/app_icons.dart';
import 'dashboard_screen.dart';
import 'my_garden_screen.dart';
import 'plants_screen.dart';
import 'alerts_screen.dart';
import 'profile_screen.dart';
import 'recommendations_screen.dart';
import 'leaf_analysis_screen.dart';
import 'chatbot_screen.dart';

/// Inherited widget so any child screen can navigate to alerts/profile/suggestions
class ShellNavigator extends InheritedWidget {
  final void Function(int index) navigateTo;

  const ShellNavigator({
    super.key,
    required this.navigateTo,
    required super.child,
  });

  static ShellNavigator? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellNavigator>();

  @override
  bool updateShouldNotify(ShellNavigator old) => false;
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  // 0-4 are nav bar items; 5=Suggestions (header icon), 6=Alerts (header icon), 7=AI Assistant
  final List<Widget> _screens = const [
    DashboardScreen(),
    MyGardenScreen(),
    PlantsScreen(),
    LeafAnalysisScreen(),
    ProfileScreen(),
    RecommendationsScreen(),
    AlertsScreen(),
    ChatbotScreen(),
  ];

  final _navItems = const [
    ('Home', AppIcons.home, AppIcons.homeSelected),
    ('Garden', AppIcons.garden, AppIcons.gardenSelected),
    ('Plants', AppIcons.plants, AppIcons.plantsSelected),
    ('Health', Icons.health_and_safety_outlined, Icons.health_and_safety),
    ('Profile', AppIcons.profile, AppIcons.profileSelected),
  ];

  void _navigateTo(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    return ShellNavigator(
      navigateTo: _navigateTo,
      child: Scaffold(
        body: IndexedStack(index: _currentIndex, children: _screens),
        bottomNavigationBar: _BottomNav(
          currentIndex: _currentIndex,
          navItems: _navItems,
          onChanged: _navigateTo,
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final List<(String, IconData, IconData)> navItems;
  final ValueChanged<int> onChanged;

  const _BottomNav({
    required this.currentIndex,
    required this.navItems,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppTheme.g700.withValues(alpha: 0.08)),
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.g900.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          )
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(navItems.length, (index) {
            final isSelected = index == currentIndex;
            return GestureDetector(
              onTap: () => onChanged(index),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.g100 : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSelected ? navItems[index].$3 : navItems[index].$2,
                      size: 22,
                      color: isSelected ? AppTheme.g700 : AppTheme.muted,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      navItems[index].$1.toUpperCase(),
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: isSelected ? AppTheme.g700 : AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
