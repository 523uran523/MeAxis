import 'package:flutter/cupertino.dart';

import '../../../app/ui.dart';
import '../../../app/theme/app_theme.dart';
import '../history/history_screen.dart';
import '../management/management_screen.dart';
import '../review/review_screen.dart';
import '../settings/settings_screen.dart';
import '../stats/stats_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Ещё')),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _Tile(
            icon: CupertinoIcons.doc_text,
            label: 'Обзор',
            onTap: () => Navigator.of(context, rootNavigator: true).push(
              CupertinoPageRoute(builder: (_) => const ReviewScreen()),
            ),
          ),
          const SizedBox(height: 8),
          _Tile(
            icon: CupertinoIcons.clock,
            label: 'История',
            onTap: () => Navigator.of(context, rootNavigator: true).push(
              CupertinoPageRoute(builder: (_) => const HistoryScreen()),
            ),
          ),
          const SizedBox(height: 8),
          _Tile(
            icon: CupertinoIcons.chart_bar,
            label: 'Итоги',
            onTap: () => Navigator.of(context, rootNavigator: true).push(
              CupertinoPageRoute(builder: (_) => const StatsScreen()),
            ),
          ),
          const SizedBox(height: 8),
          _Tile(
            icon: CupertinoIcons.folder,
            label: 'Проекты и теги',
            onTap: () => Navigator.of(context, rootNavigator: true).push(
              CupertinoPageRoute(builder: (_) => const ManagementScreen()),
            ),
          ),
          const SizedBox(height: 8),
          _Tile(
            icon: CupertinoIcons.gear,
            label: 'Настройки',
            onTap: () => Navigator.of(context, rootNavigator: true).push(
              CupertinoPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Старые функции объединены здесь, чтобы главные экраны были простыми.',
            style: TextStyle(color: colors.secondaryLabel, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: colors.accent),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500))),
          Icon(CupertinoIcons.chevron_forward, size: 16, color: colors.tertiaryLabel),
        ],
      ),
    );
  }
}