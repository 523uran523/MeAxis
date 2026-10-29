import 'package:flutter/cupertino.dart';

import '../features/onboarding/onboarding_sheet.dart';
import '../features/focus/today/today_screen.dart';
import '../features/focus/more/more_screen.dart';
import '../features/meaxis/meaxis_dashboard_screen.dart';
import '../features/meaxis/unified_goals_screen.dart';
import '../features/monthly_plan/monthly_plan_screen.dart';
import '../features/accounts/accounts_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/transactions/transactions_screen.dart';
import 'theme/app_theme.dart';

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  static const _destinations = <_RootDestination>[
    _RootDestination(
      icon: CupertinoIcons.calendar,
      label: 'Месяц',
      screen: MonthlyPlanScreen(),
    ),
    _RootDestination(
      icon: CupertinoIcons.list_bullet,
      label: 'Операции',
      screen: TransactionsScreen(),
    ),
    _RootDestination(
      icon: CupertinoIcons.creditcard,
      label: 'Счета',
      screen: AccountsScreen(),
    ),
    _RootDestination(
      icon: CupertinoIcons.alarm,
      label: 'Фокус',
      screen: MoreScreen(),
    ),
    _RootDestination(
      icon: CupertinoIcons.house_alt,
      label: 'Главная',
      screen: MeAxisDashboardScreen(),
    ),
    _RootDestination(
      icon: CupertinoIcons.chart_bar,
      label: 'Отчёты',
      screen: ReportsScreen(),
    ),
    _RootDestination(
      icon: CupertinoIcons.compass,
      label: 'ReadyGoals',
      screen: UnifiedGoalsScreen(),
    ),
    _RootDestination(
      icon: CupertinoIcons.gear,
      label: 'Настройки',
      screen: SettingsScreen(),
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showFinanceOnboarding(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final size = MediaQuery.of(context).size;
    final useSidebar = size.width >= 700;

    if (!useSidebar) {
      return CupertinoTabScaffold(
        tabBar: CupertinoTabBar(
          currentIndex: _index,
          onTap: (index) => setState(() => _index = index),
          backgroundColor: colors.bar,
          activeColor: colors.accent,
          inactiveColor: colors.secondaryLabel,
          border: Border(
            top: BorderSide(color: colors.separator, width: 0.5),
          ),
          items: _destinations
              .map(
                (destination) => BottomNavigationBarItem(
                  icon: Icon(destination.icon, size: 23),
                  label: destination.label,
                ),
              )
              .toList(growable: false),
        ),
        tabBuilder: (context, index) => CupertinoTabView(
          builder: (context) => _destinations[index].screen,
        ),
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
                  for (var i = 0; i < _destinations.length; i++)
                    _SidebarDestination(
                      destination: _destinations[i],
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
                    children:
                        _destinations.map((d) => d.screen).toList(growable: false),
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
            Icon(
              destination.icon,
              size: 24,
              color: selected ? colors.accent : colors.secondaryLabel,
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

