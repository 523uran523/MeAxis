import 'package:flutter/cupertino.dart';

import '../l10n/app_localizations.dart';
import '../features/finance/home/finance_home_screen.dart';
import '../features/focus/tasks/tasks_screen.dart';
import '../features/meaxis/insights_screen.dart';
import '../features/meaxis/meaxis_dashboard_screen.dart';
import '../features/meaxis/settings_home_screen.dart';
import '../features/onboarding/onboarding_sheet.dart';
import 'theme/app_theme.dart';

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  List<_RootDestination> _destinations(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return [
      _RootDestination(
        icon: CupertinoIcons.house_alt,
        label: l10n.tabHome,
        screen: MeAxisDashboardScreen(),
      ),
      _RootDestination(
        icon: CupertinoIcons.checkmark_square,
        label: l10n.tabTasks,
        screen: TasksScreen(initialView: 'list'),
      ),
      _RootDestination(
        icon: CupertinoIcons.creditcard,
        label: l10n.tabFinance,
        screen: FinanceHomeScreen(),
      ),
      _RootDestination(
        icon: CupertinoIcons.chart_bar,
        label: l10n.tabInsights,
        screen: InsightsScreen(),
      ),
      _RootDestination(
        icon: CupertinoIcons.ellipsis_circle,
        label: l10n.tabMore,
        screen: SettingsHomeScreen(),
      ),
    ];
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showMeAxisOnboarding(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final size = MediaQuery.of(context).size;
    final destinations = _destinations(context);
    final useSidebar = size.width >= 700;

    if (!useSidebar) {
      return CupertinoTabScaffold(
        tabBar: CupertinoTabBar(
          currentIndex: _index,
          onTap: (index) => setState(() => _index = index),
          backgroundColor: colors.bar,
          activeColor: colors.accent,
          inactiveColor: colors.secondaryLabel,
          border: Border(top: BorderSide(color: colors.separator, width: 0.5)),
          items: destinations
              .map(
                (destination) => BottomNavigationBarItem(
                  icon: Icon(destination.icon, size: 23),
                  label: destination.label,
                ),
              )
              .toList(growable: false),
        ),
        tabBuilder: (context, index) =>
            CupertinoTabView(builder: (context) => destinations[index].screen),
      );
    }

    final sidebarWidth = size.width >= 1100 ? 96.0 : 72.0;
    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      child: SafeArea(
        child: Row(
          children: [
            Container(
              width: sidebarWidth,
              decoration: BoxDecoration(
                color: colors.bar,
                border: Border(
                  right: BorderSide(color: colors.separator, width: 0.5),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  for (var i = 0; i < destinations.length; i++)
                    _SidebarDestination(
                      destination: destinations[i],
                      selected: i == _index,
                      expanded: sidebarWidth >= 96,
                      onTap: () => setState(() => _index = i),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: IndexedStack(
                    index: _index,
                    children: destinations
                        .map((d) => d.screen)
                        .toList(growable: false),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RootDestination {
  const _RootDestination({
    required this.icon,
    required this.label,
    required this.screen,
  });

  final IconData icon;
  final String label;
  final Widget screen;
}

class _SidebarDestination extends StatelessWidget {
  const _SidebarDestination({
    required this.destination,
    required this.selected,
    required this.expanded,
    required this.onTap,
  });

  final _RootDestination destination;
  final bool selected;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
      child: CupertinoButton(
        padding: const EdgeInsets.symmetric(vertical: 8),
        onPressed: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              label: destination.label,
              button: true,
              selected: selected,
              child: Icon(
                destination.icon,
                size: 24,
                color: selected ? colors.accent : colors.secondaryLabel,
              ),
            ),
            if (expanded) ...[
              const SizedBox(height: 4),
              Text(
                destination.label,
                style: TextStyle(
                  fontSize: 11,
                  color: selected ? colors.accent : colors.secondaryLabel,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
