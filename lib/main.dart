import 'package:flutter/foundation.dart' show kIsWeb, PlatformDispatcher;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'app/app.dart';
import 'core/error_log_service.dart';
import 'core/licensing/license_service.dart';
import 'core/meaxis/meaxis_sync_transport.dart';
import 'core/reminder_service.dart';
import 'core/sync_coordinator.dart';
import 'core/task_reminder_service.dart';
import 'data/app_database.dart';
import 'data/repositories/sync_repository.dart';
import 'state/finance_store.dart';
import 'state/focus_store.dart';
import 'state/lists_store.dart';
import 'state/requests_store.dart';
import 'state/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
    DeviceOrientation.portraitUp,
  ]);

  // Initialize sqflite_ffi for all platforms to get full SQLite with FTS5
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWebNoWebWorker;
  } else {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  await initializeDateFormatting('ru');
  Intl.defaultLocale = 'ru';

  final database = await AppDatabase.open();
  final settings = await SettingsController.load();
  final license = await LicenseService.load();
  if (!kIsWeb) {
    await ReminderService.init();
    // Registers the tap-action handler (done/snooze) on the same plugin, so it
    // must run after the plain init above.
    await TaskReminderService.init();
    if (settings.reminderEnabled) {
      await ReminderService.scheduleDaily(
        settings.reminderHour,
        settings.reminderMinute,
      );
    }
  }
  final syncRepository = SyncRepository(database.database);
  final transport = MeAxisSyncTransport(
    settings: settings,
    repository: syncRepository,
  );
  final syncService = SyncCoordinator(
    repository: syncRepository,
    transport: transport,
  );
  await syncService.initialize();

  // The sync rows carry `device_id`, so the settings copy must exist before
  // the first push, otherwise every row would be stamped with an empty id.
  final deviceId = await syncRepository.getOrCreateDeviceId();
  if (settings.syncDeviceId != deviceId) {
    await settings.setSyncDeviceId(deviceId);
  }

  final store = FinanceStore(
    database,
    syncRepository: syncRepository,
    settings: settings,
  );
  final focusStore = FocusStore(database, settings);
  final listsStore = ListsStore(
    database,
    financeStore: store,
    settings: settings,
  );
  final requestsStore = RequestsStore(
    database,
    financeStore: store,
    settings: settings,
  );

  transport.rowsProvider = () async => <Map<String, Object?>>[
    ...await store.syncRows(),
    ...await focusStore.syncRows(),
    ...await listsStore.syncRows(),
    ...await requestsStore.syncRows(),
  ];
  transport.backupProvider = () async => store.backupData();
  syncService.onRemoteRows = (rows) async {
    await store.applyRemoteRows(rows);
    await focusStore.applyRemoteRows(rows);
    await listsStore.applyRemoteRows(rows);
    await requestsStore.applyRemoteRows(rows);
  };

  await store.load();
  await focusStore.load();
  await listsStore.load();
  await requestsStore.load();
  await store.processRecurring();
  if (!kIsWeb) {
    // Re-arm the task notifications after a reboot: Android drops scheduled
    // alarms when the device restarts, the rows in the database stay valid.
    await focusStore.rescheduleTaskNotifications();
  }

  PackageInfo? packageInfo;
  try {
    packageInfo = await PackageInfo.fromPlatform();
  } catch (_) {
    // Version display is cosmetic: a platform without package metadata
    // should still start.
  }

  FlutterError.onError = (details) {
    debugPrint('FlutterError: ${details.exceptionAsString()}');
    debugPrint(details.stack.toString());
    ErrorLogService.log(
      'FlutterError',
      details.exception,
      details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Platform error: $error');
    debugPrint(stack.toString());
    ErrorLogService.log('PlatformDispatcher', error, stack);
    return true;
  };

  runApp(
    Provider<Database>.value(
      value: database.database,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: focusStore),
          ChangeNotifierProvider.value(value: listsStore),
          ChangeNotifierProvider.value(value: requestsStore),
          ChangeNotifierProvider.value(value: license),
          Provider<PackageInfo?>.value(value: packageInfo),
        ],
        child: MeAxisApp(
          store: store,
          focusStore: focusStore,
          settings: settings,
          license: license,
          syncRepository: syncRepository,
          syncService: syncService,
        ),
      ),
    ),
  );
}
