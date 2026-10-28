import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app/app.dart';
import 'core/reminder_service.dart';
import 'core/sync_coordinator.dart';
import 'core/yandex/yandex_disk_transport.dart';
import 'core/yandex/yandex_oauth_service.dart';
import 'data/app_database.dart';
import 'data/repositories/sync_repository.dart';
import 'state/finance_store.dart';
import 'state/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
    DeviceOrientation.portraitUp,
  ]);

  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  await initializeDateFormatting('ru');
  Intl.defaultLocale = 'ru';

  final database = await AppDatabase.open();
  final settings = await SettingsController.load();
  await ReminderService.init();
  if (settings.reminderEnabled) {
    await ReminderService.scheduleDaily(
      settings.reminderHour,
      settings.reminderMinute,
    );
  }
  final syncRepository = SyncRepository(database.database);
  final yandexService = await YandexOAuthService.load();
  final transport = YandexDiskTransport(
    oauth: yandexService,
    repository: syncRepository,
  );
  transport.passphraseProvider = () => settings.familyPassphrase;
  final syncService = SyncCoordinator(
    repository: syncRepository,
    transport: transport,
  );
  await syncService.initialize();

  final store = FinanceStore(database, syncRepository: syncRepository);
  transport.backupProvider = () async => store.backupData();
  syncService.onRemoteRows = store.applyRemoteRows;
  await store.load();
  await store.processRecurring();

  runApp(FinanceApp(
    store: store,
    settings: settings,
    syncRepository: syncRepository,
    syncService: syncService,
  ));
}
