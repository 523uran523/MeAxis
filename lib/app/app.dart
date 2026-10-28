import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../core/sync_service.dart';
import '../app/ui.dart';
import '../core/widget_service.dart';
import '../data/repositories/sync_repository.dart';
import '../state/finance_store.dart';
import '../state/settings_controller.dart';
import '../features/lock/lock_screen.dart';
import 'root_shell.dart';
import 'theme/app_theme.dart';

class FinanceApp extends StatefulWidget {
  const FinanceApp({
    super.key,
    required this.store,
    required this.settings,
    required this.syncRepository,
    required this.syncService,
  });

  final FinanceStore store;
  final SettingsController settings;
  final SyncRepository syncRepository;
  final SyncService syncService;

  @override
  State<FinanceApp> createState() => _FinanceAppState();
}

class _FinanceAppState extends State<FinanceApp> with WidgetsBindingObserver {
  late Brightness _platformBrightness;
  bool _unlocked = false;
  bool _backupChecked = false;

  @override
  void initState() {
    super.initState();
    _platformBrightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    WidgetsBinding.instance.addObserver(this);
    widget.store.addListener(_updateWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateWidget());
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAutoBackup());
  }

  void _checkAutoBackup() {
    if (_backupChecked || !mounted) return;
    _backupChecked = true;
    final last = widget.settings.lastAutoBackupAt;
    final overdue = last == null ||
        DateTime.now().difference(last).inDays >= 7;
    if (!overdue) return;
    final message = last == null
        ? 'Автобэкап ещё не создавался. Сделайте резервную копию в настройках.'
        : 'Последняя резервная копия была ${DateTime.now().difference(last).inDays} дн. назад.';
    showAppAlert(
      context,
      title: 'Резервная копия',
      message: message,
    );
  }

  void _updateWidget() {
    WidgetService.update(widget.store);
  }

  @override
  void dispose() {
    widget.store.removeListener(_updateWidget);
    WidgetsBinding.instance.removeObserver(this);
    widget.syncService.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      widget.store.processRecurring();
    }
    if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden) &&
        widget.settings.lockEnabled) {
      setState(() => _unlocked = false);
    }
  }

  @override
  void didChangePlatformBrightness() {
    setState(() {
      _platformBrightness =
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: widget.store),
        ChangeNotifierProvider.value(value: widget.settings),
        Provider<SyncRepository>.value(value: widget.syncRepository),
        Provider<SyncService>.value(value: widget.syncService),
      ],
      child: AnimatedBuilder(
        animation: widget.settings,
        builder: (context, _) {
          final brightness = switch (widget.settings.themeMode) {
            AppThemeMode.system => _platformBrightness,
            AppThemeMode.light => Brightness.light,
            AppThemeMode.dark => Brightness.dark,
          };

          return CupertinoApp(
            title: 'Finance',
            debugShowCheckedModeBanner: false,
            theme: buildCupertinoTheme(brightness),
            locale: const Locale('ru', 'RU'),
            supportedLocales: const [
              Locale('ru', 'RU'),
              Locale('en', 'US'),
            ],
            localizationsDelegates: const [
              GlobalCupertinoLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            home: widget.settings.lockEnabled && !_unlocked
                ? LockScreen(onUnlocked: () => setState(() => _unlocked = true))
                : const RootShell(),
          );
        },
      ),
    );
  }
}
