import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../core/sync_service.dart';
import '../app/ui.dart';
import '../core/widget_service.dart';
import '../core/licensing/license_service.dart';
import '../data/repositories/sync_repository.dart';
import '../state/finance_store.dart';
import '../state/focus_store.dart';
import '../state/settings_controller.dart';
import '../features/licensing/license_screen.dart';
import '../features/lock/lock_screen.dart';
import '../l10n/app_localizations.dart';
import 'root_shell.dart';
import 'theme/app_theme.dart';

class MeAxisApp extends StatefulWidget {
  const MeAxisApp({
    super.key,
    required this.store,
    required this.focusStore,
    required this.settings,
    required this.license,
    required this.syncRepository,
    required this.syncService,
  });

  final FinanceStore store;
  final FocusStore focusStore;
  final SettingsController settings;
  final LicenseService license;
  final SyncRepository syncRepository;
  final SyncService syncService;

  @override
  State<MeAxisApp> createState() => _MeAxisAppState();
}

class _MeAxisAppState extends State<MeAxisApp> with WidgetsBindingObserver {
  late Brightness _platformBrightness;
  late final Listenable _appState;
  bool _unlocked = false;
  bool _backupChecked = false;

  @override
  void initState() {
    super.initState();
    _platformBrightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    _appState = Listenable.merge([widget.settings, widget.license]);
    WidgetsBinding.instance.addObserver(this);
    widget.store.addListener(_updateWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateWidget());
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAutoBackup());
  }

  void _checkAutoBackup() {
    if (_backupChecked || !mounted) return;
    _backupChecked = true;
    final last = widget.settings.lastAutoBackupAt;
    final overdue = last == null || DateTime.now().difference(last).inDays >= 7;
    if (!overdue) return;
    final message = last == null
        ? 'Автобэкап ещё не создавался. Сделайте резервную копию в настройках.'
        : 'Последняя резервная копия была ${DateTime.now().difference(last).inDays} дн. назад.';
    showAppAlert(context, title: 'Резервная копия', message: message);
  }

  void _updateWidget() {
    if (!mounted) return;
    WidgetService.update(widget.store, focus: widget.focusStore).catchError((
      Object e,
      StackTrace st,
    ) {
      debugPrint('WidgetService.update failed: $e\n$st');
    });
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
      widget.license.refresh();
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
        ChangeNotifierProvider.value(value: widget.license),
        Provider<SyncRepository>.value(value: widget.syncRepository),
        Provider<SyncService>.value(value: widget.syncService),
      ],
      child: AnimatedBuilder(
        animation: _appState,
        builder: (context, _) {
          final brightness = switch (widget.settings.themeMode) {
            AppThemeMode.system => _platformBrightness,
            AppThemeMode.light => Brightness.light,
            AppThemeMode.dark => Brightness.dark,
          };

          return CupertinoApp(
            title: 'MeAxis',
            debugShowCheckedModeBanner: false,
            theme: buildCupertinoTheme(brightness),
            locale: widget.settings.preferredLocale
                    ?? WidgetsBinding.instance.platformDispatcher.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            home: widget.settings.lockEnabled && !_unlocked
                ? LockScreen(onUnlocked: () => setState(() => _unlocked = true))
                : widget.license.isLocked
                ? LicenseScreen(service: widget.license, gate: true)
                : const RootShell(),
            builder: (context, child) =>
                SafeArea(child: child ?? const SizedBox.shrink()),
          );
        },
      ),
    );
  }
}
