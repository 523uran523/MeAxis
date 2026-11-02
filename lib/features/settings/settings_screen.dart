import 'package:flutter/cupertino.dart';
import 'package:local_auth/local_auth.dart';

import '../focus/management/management_screen.dart';
import '../focus/settings/settings_screen.dart' as focus_settings;

import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../core/backup_service.dart';
import '../../core/auto_backup_service.dart';

import 'package:intl/intl.dart';

import '../../core/reminder_service.dart';
import '../categories/categories_screen.dart';
import 'csv_import.dart';
import '../goals/goals_screen.dart';
import '../members/members_screen.dart';
import '../loans/loans_screen.dart';
import '../loans/debts_screen.dart';
import '../recurring/recurring_screen.dart';
import '../onboarding/onboarding_sheet.dart';
import '../licensing/license_screen.dart';
import '../licensing/legal_screen.dart';
import '../../core/sync_service.dart';
import '../../core/yandex/yandex_oauth_service.dart';
import '../../core/licensing/license_service.dart';
import '../../core/update/update_service.dart';
import '../../data/repositories/sync_repository.dart';
import '../../data/models/category.dart';
import '../../state/finance_store.dart';
import '../../state/settings_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _pinController;
  final TextEditingController _settingsSearchController =
      TextEditingController();
  String _settingsQuery = '';
  int _syncTick = 0;
  String _generalGroup = 'data';
  int _autoBackupCount = 0;
  DateTime? _autoBackupLatest;
  DateTime? _lastBackupAt;
  DateTime? _lastImportAt;

  YandexOAuthService? _yandex;
  final TextEditingController _yandexClientController = TextEditingController();
  final TextEditingController _yandexRedirectController =
      TextEditingController();
  final TextEditingController _yandexCodeController = TextEditingController();
  String? _yandexCodeVerifier;
  bool _yandexLoading = false;

  @override
  void initState() {
    super.initState();
    _pinController = TextEditingController();
    _settingsSearchController.addListener(() {
      if (!mounted) return;
      setState(() => _settingsQuery = _settingsSearchController.text.trim());
    });
    _loadYandex();
    _loadAutoBackupStatus();
    UpdateService.instance.init();
  }

  Future<void> _loadAutoBackupStatus() async {
    final status = await AutoBackupService.status();
    final settings = context.read<SettingsController>();
    if (!mounted) return;
    setState(() {
      _autoBackupCount = status.count;
      _autoBackupLatest = status.latest;
      _lastBackupAt = settings.lastBackupAt;
      _lastImportAt = settings.lastImportAt;
    });
  }

  Future<void> _loadYandex() async {
    final service = await YandexOAuthService.load();
    if (!mounted) return;
    setState(() {
      _yandex = service;
      _yandexClientController.text = service.clientId ?? '';
      _yandexRedirectController.text = service.redirectUri ?? '';
    });
  }

  @override
  void dispose() {
    _pinController.dispose();
    _settingsSearchController.dispose();
    _yandexClientController.dispose();
    _yandexRedirectController.dispose();
    _yandexCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final store = context.watch<FinanceStore>();
    final license = context.watch<LicenseService>();
    final colors = context.colors;
    final sync = context.read<SyncService>();

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Настройки'),
        backgroundColor: colors.bar,
      ),
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: CupertinoSearchTextField(
                      controller: _settingsSearchController,
                      placeholder: 'Поиск по настройкам',
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final g in const [
                          'data',
                          'appearance',
                          'sync',
                          'general',
                          'about',
                          'focus',
                        ])
                          Semantics(
                            label: '${_generalGroupLabel(g)} category',
                            button: true,
                            child: CupertinoButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              minimumSize: Size.zero,
                              color: _generalGroup == g
                                  ? _groupColor(g)
                                  : context.colors.card,
                              borderRadius: BorderRadius.circular(999),
                              onPressed: () {
                                _loadAutoBackupStatus();
                                setState(() => _generalGroup = g);
                              },
                              child: Text(
                                _generalGroupLabel(g),
                                style: TextStyle(
                                  color: _generalGroup == g
                                      ? const Color(0xFFFFFFFF)
                                      : context.colors.label,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _StatusBadge(
                          icon: sync.status == SyncStatus.unauthenticated
                              ? CupertinoIcons.cloud
                              : CupertinoIcons.checkmark_alt,
                          label: _syncLabel(sync.status),
                          color: sync.status == SyncStatus.error
                              ? colors.red
                              : colors.accent,
                        ),
                        _StatusBadge(
                          icon: CupertinoIcons.doc_on_doc,
                          label: _autoBackupCount == 0
                              ? 'Backup: 0'
                              : 'Backup: $_autoBackupCount',
                          color: _autoBackupCount == 0
                              ? colors.secondaryLabel
                              : colors.accent,
                        ),
                        _StatusBadge(
                          icon: license.isPremium
                              ? CupertinoIcons.checkmark_seal_fill
                              : CupertinoIcons.checkmark_seal,
                          label: license.isPremium ? 'Premium' : 'Demo',
                          color: license.isPremium
                              ? colors.green
                              : colors.orange,
                        ),
                        _StatusBadge(
                          icon: CupertinoIcons.person_2,
                          label: 'Members ${store.members.length}',
                          color: colors.accent,
                        ),
                      ],
                    ),
                  ),
                  if (_generalGroup == 'focus')
                    const focus_settings.FocusSettingsPanel()
                  else if (_generalGroupSectionVisible('data', [
                    'данные',
                    'data',
                    'категории',
                    'счета',
                    'участники',
                    'кредиты',
                    'долги',
                    'цели',
                    'регулярные',
                    'теги',
                    'backup',
                    'резерв',
                    'csv',
                    'баланс',
                    'курсы',
                    'правила',
                    'автобэкап',
                  ]))
                    CupertinoListSection.insetGrouped(
                      header: const Text('Данные'),
                      children: [
                        CupertinoListTile(
                          title: const Text('Категории'),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) => const CategoriesScreen(),
                              fullscreenDialog: true,
                            ),
                          ),
                        ),
                        CupertinoListTile(
                          title: const Text('Участники семьи'),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) => const MembersScreen(),
                              fullscreenDialog: true,
                            ),
                          ),
                        ),
                        CupertinoListTile(
                          title: const Text('Кредиты'),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) => const LoansScreen(),
                              fullscreenDialog: true,
                            ),
                          ),
                        ),
                        CupertinoListTile(
                          title: const Text('Долги'),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) => const DebtsScreen(),
                              fullscreenDialog: true,
                            ),
                          ),
                        ),
                        CupertinoListTile(
                          title: const Text('Цели и накопления'),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) => const GoalsScreen(),
                              fullscreenDialog: true,
                            ),
                          ),
                        ),
                        CupertinoListTile(
                          title: const Text('Регулярные платежи'),
                          subtitle: const Text('ЗП, кредиты, коммуналка'),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) => const RecurringScreen(),
                              fullscreenDialog: true,
                            ),
                          ),
                        ),
                        CupertinoListTile(
                          title: const Text('Управление тегами'),
                          subtitle: const Text(
                            'Добавление, переименование, удаление',
                          ),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () =>
                              Navigator.of(context, rootNavigator: true).push(
                                CupertinoPageRoute(
                                  builder: (_) => const ManagementScreen(
                                    initialTab: 'tags',
                                  ),
                                ),
                              ),
                        ),
                        CupertinoListTile(
                          title: const Text(
                            '\u0410\u0432\u0442\u043e\u043a\u043e\u043f\u0438\u0438',
                          ),
                          subtitle: Text(
                            _autoBackupCount == 0
                                ? '\u041d\u0435\u0442 \u0430\u0432\u0442\u043e\u043a\u043e\u043f\u0438\u0439'
                                : '$_autoBackupCount, \u043f\u043e\u0441\u043b\u0435\u0434\u043d\u044f\u044f: ${_autoBackupLatest != null ? DateFormat('dd.MM.yyyy HH:mm').format(_autoBackupLatest!) : '\u043d\u0435\u0442 \u0434\u0430\u0442\u044b'}',
                          ),
                          trailing: CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () async {
                              await _loadAutoBackupStatus();
                              if (mounted) {
                                await showAppAlert(
                                  context,
                                  title: '\u0410\u0432\u0442\u043e\u043a\u043e\u043f\u0438\u0438',
                                  message:
                                      '\u041d\u0430\u0439\u0434\u0435\u043d\u043e: $_autoBackupCount',
                                );
                              }
                            },
                            child: const Text('Проверить резервные копии'),
                          ),
                        ),
                        CupertinoListTile(
                          title: const Text('Последний бэкап/импорт'),
                          subtitle: Text(
                            'Бэкап: ${_lastBackupAt != null ? DateFormat('dd.MM.yyyy HH:mm').format(_lastBackupAt!) : 'нет'}\n'
                            'Импорт: ${_lastImportAt != null ? DateFormat('dd.MM.yyyy HH:mm').format(_lastImportAt!) : 'нет'}',
                          ),
                        ),
                        CupertinoListTile(
                          title: const Text('Экспорт данных (JSON)'),
                          onTap: () async {
                            try {
                              final data = await store.backupData();
                              final ok = await BackupService.saveJson(data);
                              if (ok) {
                                await context
                                    .read<SettingsController>()
                                    .markBackupNow();
                                if (mounted) {
                                  setState(() {
                                    _lastBackupAt = context
                                        .read<SettingsController>()
                                        .lastBackupAt;
                                  });
                                }
                              }
                              if (ok && context.mounted) {
                                await showAppAlert(
                                  context,
                                  title: 'Сохранено',
                                  message: 'Резервная копия создана',
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                await showAppAlert(
                                  context,
                                  title: 'Ошибка',
                                  message: e.toString(),
                                );
                              }
                            }
                          },
                        ),
                        if (!_isChildRestricted(context))
                          CupertinoListTile(
                            title: const Text('Слить данные из файла (merge)'),
                            onTap: () async {
                              try {
                                final data = await BackupService.pickJson();
                                if (data == null) return;
                                if (!context.mounted) return;
                                final safetyData = await store.backupData();
                                FinanceStore.validateFinanceBackup(safetyData);
                                final safetyPath =
                                    await BackupService.saveEmergencyJson(
                                      safetyData,
                                    ) ??
                                    await BackupService.saveAutoJson(
                                      safetyData,
                                    );
                                if (safetyPath == null) {
                                  throw const FormatException(
                                    'Не удалось создать аварийную копию',
                                  );
                                }
                                await BackupService.validateEmergencyBackup(
                                  safetyPath,
                                );
                                try {
                                  FinanceStore.validateFinanceBackup(data);
                                  await store.mergeFromBackup(data);
                                } catch (e) {
                                  try {
                                    final previous =
                                        await BackupService.readJsonFile(
                                          safetyPath,
                                        );
                                    await store.restoreFromBackup(previous);
                                  } catch (_) {
                                    await store.load();
                                  }
                                  if (context.mounted) {
                                    await showAppAlert(
                                      context,
                                      title: 'Ошибка',
                                      message:
                                          'Слияние отменено, данные сохранены. Копия безопасности: ${safetyPath ?? 'не создана'}. $e',
                                    );
                                  }
                                  return;
                                }
                                await context
                                    .read<SettingsController>()
                                    .markImportNow();
                                if (mounted) {
                                  setState(() {
                                    _lastImportAt = context
                                        .read<SettingsController>()
                                        .lastImportAt;
                                  });
                                }
                                if (context.mounted) {
                                  await showAppAlert(
                                    context,
                                    title: 'Готово',
                                    message: 'Данные объединены',
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  await showAppAlert(
                                    context,
                                    title: 'Ошибка',
                                    message: e.toString(),
                                  );
                                }
                              }
                            },
                          ),
                        if (!_isChildRestricted(context))
                          CupertinoListTile(
                            title: const Text('Восстановить из JSON'),
                            onTap: () async {
                              try {
                                final data = await BackupService.pickJson();
                                if (data == null) return;
                                if (!context.mounted) return;
                                final ok = await showAppConfirm(
                                  context,
                                  title: 'Восстановить?',
                                  message: 'Текущие данные будут заменены резервной копией.',
                                  destructive: true,
                                );
                                if (ok) {
                                  final safetyData = await store.backupData();
                                  FinanceStore.validateFinanceBackup(
                                    safetyData,
                                  );
                                  final safetyPath =
                                      await BackupService.saveEmergencyJson(
                                        safetyData,
                                      ) ??
                                      await BackupService.saveAutoJson(
                                        safetyData,
                                      );
                                  if (safetyPath == null) {
                                    throw const FormatException(
                                      'Не удалось создать аварийную копию',
                                    );
                                  }
                                  await BackupService.validateEmergencyBackup(
                                    safetyPath,
                                  );
                                  try {
                                    FinanceStore.validateFinanceBackup(data);
                                    await store.restoreFromBackup(data);
                                  } catch (e) {
                                    try {
                                      final previous =
                                          await BackupService.readJsonFile(
                                            safetyPath,
                                          );
                                      await store.restoreFromBackup(previous);
                                    } catch (_) {
                                      await store.load();
                                    }
                                    if (context.mounted) {
                                      await showAppAlert(
                                        context,
                                        title: 'Ошибка восстановления',
                                        message:
                                            'Данные сохранены. Копия безопасности: ${safetyPath ?? 'не создана'}. $e',
                                      );
                                    }
                                    return;
                                  }
                                  await context
                                      .read<SettingsController>()
                                      .markImportNow();
                                  if (mounted) {
                                    setState(() {
                                      _lastImportAt = context
                                          .read<SettingsController>()
                                          .lastImportAt;
                                    });
                                  }
                                  if (context.mounted) {
                                    await showAppAlert(
                                      context,
                                      title: 'Готово',
                                      message: 'Данные восстановлены',
                                    );
                                  }
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  await showAppAlert(
                                    context,
                                    title: 'Ошибка',
                                    message: e.toString(),
                                  );
                                }
                              }
                            },
                          ),
                        if (!_isChildRestricted(context))
                          CupertinoListTile(
                            title: const Text('Импорт операций (CSV)'),
                            onTap: () =>
                                importTransactionsFromCsv(context, store),
                          ),
                        CupertinoListTile(
                          title: const Text('Пересчитать балансы по операциям'),
                          onTap: () async {
                            await store.rebuildBalances();
                            if (context.mounted) {
                              await showAppAlert(
                                context,
                                title: 'Готово',
                                message: 'Балансы пересчитаны',
                              );
                            }
                          },
                        ),
                        if (!_isChildRestricted(context))
                          CupertinoListTile(
                            title: const Text(
                              'Очистить транзакции (оставить счета/категории)',
                            ),
                            onTap: () async {
                              final ok = await showAppConfirm(
                                context,
                                title: 'Очистить транзакции?',
                                message: 'Все операции будут удалены. Счета и категории останутся.',
                                destructive: true,
                                confirmLabel: 'Очистить',
                              );
                              if (!ok || !context.mounted) return;
                              await store.clearTransactions();
                              if (context.mounted) {
                                setState(() => _syncTick++);
                                await showAppAlert(
                                  context,
                                  title: 'Готово',
                                  message: 'Транзакции очищены',
                                );
                              }
                            },
                          ),
                        if (store.canUndoTransactionDelete)
                          CupertinoListTile(
                            title: const Text('Отменить удаление транзакции'),
                            onTap: () async {
                              await store.undoLastTransactionDelete();
                              if (context.mounted) {
                                setState(() => _syncTick++);
                                await showAppAlert(
                                  context,
                                  title: 'Готово',
                                  message: 'Последняя транзакция восстановлена',
                                );
                              }
                            },
                          ),
                        if (store.canUndoDebtDelete)
                          CupertinoListTile(
                            title: const Text('Отменить удаление долга'),
                            onTap: () async {
                              await store.undoLastDebtDelete();
                              if (context.mounted) {
                                setState(() => _syncTick++);
                                await showAppAlert(
                                  context,
                                  title: 'Готово',
                                  message: 'Последний долг восстановлен',
                                );
                              }
                            },
                          ),
                        if (store.canUndoGoalDelete)
                          CupertinoListTile(
                            title: const Text('Отменить удаление цели'),
                            onTap: () async {
                              await store.undoLastGoalDelete();
                              if (context.mounted) {
                                setState(() => _syncTick++);
                                await showAppAlert(
                                  context,
                                  title: 'Готово',
                                  message: 'Последняя цель восстановлена',
                                );
                              }
                            },
                          ),
                        CupertinoListTile(
                          title: const Text('Экспорт операций (CSV)'),
                          onTap: () async {
                            try {
                              final ok =
                                  await BackupService.saveTransactionsCsv(
                                    store.transactions,
                                    accounts: store.accounts,
                                    categories: store.categories,
                                  );
                              if (ok && context.mounted) {
                                await showAppAlert(
                                  context,
                                  title: 'Сохранено',
                                  message: 'CSV файл создан',
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                await showAppAlert(
                                  context,
                                  title: 'Ошибка',
                                  message: e.toString(),
                                );
                              }
                            }
                          },
                        ),
                        CupertinoListTile(
                          title: const Text(
                            'Совокупный баланс (базовая валюта RUB)',
                          ),
                          additionalInfo: Text(
                            formatMoney(
                              store.totalBalanceInBaseMinor(
                                settings.exchangeRates,
                              ),
                            ),
                          ),
                        ),
                        CupertinoListTile(
                          title: const Text('Курсы валют (USD, EUR)'),
                          subtitle: const Text('Настройка и синхронизация'),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () => _editExchangeRates(context, settings),
                        ),
                        ...settings.categoryRules.map((rule) {
                          final cat = store.categoryById(rule.categoryId);
                          return CupertinoListTile(
                            title: Text(rule.keyword),
                            subtitle: Text(cat?.name ?? rule.categoryId),
                            trailing: Semantics(
                              label: 'Удалить',
                              button: true,
                              child: SizedBox(
                                width: 44,
                                height: 44,
                                child: CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  child: const Icon(CupertinoIcons.delete),
                                  onPressed: () async {
                                    final idx = settings.categoryRules.indexOf(
                                      rule,
                                    );
                                    await settings.removeCategoryRuleAt(idx);
                                    if (mounted) setState(() {});
                                  },
                                ),
                              ),
                            ),
                          );
                        }),
                        CupertinoListTile(
                          title: const Text('Добавить правило'),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () =>
                              _addCategoryRule(context, settings, store),
                        ),
                        CupertinoListTile(
                          title: const Text('Последняя копия'),
                          additionalInfo: Text(
                            settings.lastAutoBackupAt == null
                                ? 'никогда'
                                : '${DateTime.now().difference(settings.lastAutoBackupAt!).inDays} дн. назад',
                          ),
                        ),
                        CupertinoListTile(
                          title: const Text('Сделать автобэкап сейчас'),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () async {
                            final data = await store.backupData();
                            final path = await BackupService.saveAutoJson(data);
                            if (path != null) {
                              await settings.markAutoBackupNow();
                              if (context.mounted) {
                                await showAppAlert(
                                  context,
                                  title: 'Автобэкап сохранён',
                                  message: path,
                                );
                              }
                            } else if (context.mounted) {
                              await showAppAlert(
                                context,
                                title: 'Ошибка',
                                message: 'Не удалось записать файл',
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  if (_generalGroupSectionVisible('appearance', [
                    'внешний вид',
                    'appearance',
                    'тема',
                    'theme',
                    'currency',
                    'валюта',
                    'интерфейс',
                    'interface',
                  ]))
                    CupertinoListSection.insetGrouped(
                      header: const Text('Внешний вид'),
                      children: [
                        CupertinoListTile(
                          title: const Text('Тема'),
                          additionalInfo: Text(settings.themeMode.label),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () => _pickThemeMode(context, settings),
                        ),
                        CupertinoListTile(
                          title: const Text('Валюта по умолчанию'),
                          additionalInfo: Text(settings.defaultCurrency),
                          onTap: () => _pickCurrency(context, settings),
                        ),
                        CupertinoListTile(
                          title: const Text('Интерфейс'),
                          additionalInfo: Text(settings.interfaceMode.label),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () => _pickInterfaceMode(context, settings),
                        ),
                      ],
                    ),
                  if (_generalGroupSectionVisible('sync', [
                    'синхронизация',
                    'sync',
                    'семейн',
                    'family',
                    'passphrase',
                    'яндекс',
                    'yandex',
                  ]))
                    CupertinoListSection.insetGrouped(
                      header: const Text('Синхронизация'),
                      children: [
                        StreamBuilder<SyncStatus>(
                          stream: context.read<SyncService>().statusStream,
                          initialData: context.read<SyncService>().status,
                          builder: (context, snapshot) {
                            final status =
                                snapshot.data ??
                                context.read<SyncService>().status;
                            return CupertinoListTile(
                              title: const Text('Статус синхронизации'),
                              subtitle: Text(_syncStatusLabel(status)),
                              additionalInfo: Text(
                                context.read<SyncService>().deviceId ?? '-',
                              ),
                            );
                          },
                        ),
                        CupertinoListTile(
                          title: const Text('Ожидающие изменения'),
                          trailing: FutureBuilder<int>(
                            key: ValueKey(_syncTick),
                            future: context
                                .read<SyncRepository>()
                                .pendingCount(),
                            builder: (context, snapshot) {
                              return Text('${snapshot.data ?? 0}');
                            },
                          ),
                        ),
                        CupertinoListTile(
                          title: const Text('Синхронизировать'),
                          subtitle: const Text(
                            'Локальная очередь и облачный backend, когда он подключён',
                          ),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () async {
                            final service = context.read<SyncService>();
                            final result = await service.syncNow();
                            if (!context.mounted) return;
                            setState(() => _syncTick++);
                            await showAppAlert(
                              context,
                              title: result.success
                                  ? 'Готово'
                                  : 'Синхронизация недоступна',
                              message: result.success
                                  ? 'Отправлено: ${result.pushed}, получено: ${result.pulled}'
                                  : (result.error ?? 'Backend не подключён'),
                            );
                          },
                        ),
                        CupertinoListTile(
                          title: const Text('Парольная фраза для шифрования'),
                          subtitle: const Text(
                            'Используется при отправке данных в облако',
                          ),
                          additionalInfo: Text(
                            settings.familyPassphrase == null
                                ? 'Не задана'
                                : 'Задана',
                          ),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () => _editFamilyPassphrase(context, settings),
                        ),
                        if (_yandex != null)
                          CupertinoListTile(
                            title: const Text('Яндекс ID'),
                            subtitle: Text(_yandex!.statusMessage()),
                            trailing: const CupertinoListTileChevron(),
                            onTap: () => _openYandexSettings(context),
                          ),
                      ],
                    ),
                  if (_generalGroupSectionVisible('general', [
                    'общие',
                    'general',
                    'напоминание',
                    'reminder',
                    'pin',
                    'безопасность',
                    'security',
                    'биометрия',
                    'biometric',
                    'онбординг',
                    'onboarding',
                    'язык',
                    'language',
                  ]))
                    CupertinoListSection.insetGrouped(
                      header: const Text('Общие'),
                      children: [
                        CupertinoListTile(
                          title: const Text('Ежедневное напоминание'),
                          trailing: CupertinoSwitch(
                            value: settings.reminderEnabled,
                            onChanged: (v) async {
                              await settings.setReminder(v);
                              if (v) {
                                await ReminderService.scheduleDaily(
                                  settings.reminderHour,
                                  settings.reminderMinute,
                                );
                              } else {
                                await ReminderService.cancel();
                              }
                            },
                          ),
                        ),
                        CupertinoListTile(
                          title: const Text('Время'),
                          additionalInfo: Text(
                            '${settings.reminderHour.toString().padLeft(2, '0')}:${settings.reminderMinute.toString().padLeft(2, '0')}',
                          ),
                          onTap: () => _pickReminderTime(context, settings),
                        ),
                        CupertinoListTile(
                          title: const Text('PIN-код'),
                          additionalInfo: Text(
                            settings.hasPin ? 'Включён' : 'Выключен',
                          ),
                          onTap: () async {
                            if (settings.hasPin) {
                              final ok = await showAppConfirm(
                                context,
                                title: 'Отключить PIN-код?',
                                message: 'После отключения приложение будет открываться без пароля.',
                                destructive: true,
                                confirmLabel: 'Отключить',
                              );
                              if (ok) await settings.disableLock();
                            } else {
                              _showSetPin(context, settings);
                            }
                          },
                        ),
                        if (settings.hasPin) ...[
                          CupertinoListTile(
                            title: const Text('Сменить PIN-код'),
                            trailing: const CupertinoListTileChevron(),
                            onTap: () => _showSetPin(context, settings),
                          ),
                          CupertinoListTile(
                            title: const Text('Биометрия'),
                            trailing: CupertinoSwitch(
                              value: settings.biometricEnabled,
                              onChanged: (value) async {
                                if (value) {
                                  try {
                                    final auth = LocalAuthentication();
                                    final can =
                                        await auth.canCheckBiometrics ||
                                        await auth.isDeviceSupported();
                                    if (!can) {
                                      if (context.mounted) {
                                        await showAppAlert(
                                          context,
                                          title: 'Недоступно',
                                          message: 'На устройстве нет доступной биометрии.',
                                        );
                                      }
                                      return;
                                    }
                                    final ok = await auth.authenticate(
                                      localizedReason:
                                          'Подтвердите биометрию для MeAxis',
                                      biometricOnly: false,
                                      persistAcrossBackgrounding: true,
                                    );
                                    if (!ok) return;
                                  } catch (e) {
                                    if (context.mounted) {
                                      await showAppAlert(
                                        context,
                                        title: 'Ошибка',
                                        message:
                                            'Не удалось проверить биометрию: $e',
                                      );
                                    }
                                    return;
                                  }
                                }
                                await settings.setBiometricEnabled(value);
                              },
                            ),
                          ),
                        ],
                        CupertinoListTile(
                          title: const Text('Онбординг'),
                          subtitle: const Text('Показать снова'),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () async {
                            await settings.resetOnboarding();
                            if (context.mounted) {
                              showMeAxisOnboarding(context);
                            }
                          },
                        ),
                      ],
                    ),
                  if (_generalGroupSectionVisible('about', [
                    'лицензия',
                    'license',
                    'обновления',
                    'update',
                    'приложение',
                    'about',
                    'документы',
                    'legal',
                  ]))
                    CupertinoListSection.insetGrouped(
                      header: const Text('Лицензия/О приложении'),
                      children: [
                        CupertinoListTile(
                          title: Text(_licenseTitle(license)),
                          subtitle: Text(_licenseSubtitle(license)),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () =>
                              Navigator.of(context, rootNavigator: true).push(
                                CupertinoPageRoute(
                                  builder: (_) =>
                                      LicenseScreen(service: license),
                                ),
                              ),
                        ),
                        CupertinoListTile(
                          title: const Text('Сервер обновлений'),
                          subtitle: Text(UpdateService.instance.updateServerLabel),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () async {
                            final picked = await showCupertinoModalPopup<String?>(
                              context: context,
                              builder: (mc) => CupertinoActionSheet(
                                title: const Text('Сервер обновлений'),
                                actions: [
                                  CupertinoActionSheetAction(
                                    onPressed: () => Navigator.of(mc).pop(UpdateService.primaryServerId),
                                    child: const Text('VPS PRIMARY'),
                                  ),
                                  CupertinoActionSheetAction(
                                    onPressed: () => Navigator.of(mc).pop(UpdateService.secondaryServerId),
                                    child: const Text('TEST TECNO'),
                                  ),
                                ],
                                cancelButton: CupertinoActionSheetAction(
                                  onPressed: () => Navigator.of(mc).pop(),
                                  isDestructiveAction: true,
                                  child: const Text('Отмена'),
                                ),
                              ),
                            );
                            if (picked != null) await UpdateService.instance.setUpdateServer(picked);
                            if (mounted) setState(() {});
                          },
                        ),
                        AnimatedBuilder(
                          animation: UpdateService.instance,
                          builder: (context, _) {
                            final u = UpdateService.instance;
                            String statusText;
                            switch (u.status) {
                              case UpdateStatus.checking:
                                statusText = 'Проверка...';
                                break;
                              case UpdateStatus.downloading:
                                statusText =
                                    'Скачивание ${(u.downloadProgress * 100).toStringAsFixed(0)}%';
                                break;
                              case UpdateStatus.verifying:
                                statusText = 'Проверка файла...';
                                break;
                              case UpdateStatus.upToDate:
                                statusText = 'Установлена актуальная версия';
                                break;
                              case UpdateStatus.available:
                                statusText =
                                    'Доступно: ${u.info?.latestVersionName ?? ''}';
                                break;
                              case UpdateStatus.readyToInstall:
                                statusText = 'Готово к установке';
                                break;
                              case UpdateStatus.permissionRequired:
                                statusText = 'Нужно разрешение на установку';
                                break;
                              case UpdateStatus.error:
                                statusText = u.error ?? 'Ошибка';
                                break;
                              default:
                                statusText = 'Не проверялось';
                            }
                            return CupertinoListTile(
                              title: const Text('Проверить обновления'),
                              subtitle: Text(statusText),
                              trailing:
                                  u.status == UpdateStatus.checking ||
                                      u.status == UpdateStatus.downloading ||
                                      u.status == UpdateStatus.verifying
                                  ? const CupertinoActivityIndicator()
                                  : const CupertinoListTileChevron(),
                              onTap: () async {
                                await u.check(force: true);
                                if (!mounted) return;
                                if (u.hasUpdate) {
                                  final go = await showAppConfirm(
                                    context,
                                    title: 'Доступно обновление',
                                    message:
                                        '${u.info?.latestVersionName ?? ''}\n${u.info?.changelog ?? ''}',
                                    confirmLabel: 'Обновить',
                                  );
                                  if (go) await u.downloadAndInstall();
                                } else if (u.status == UpdateStatus.upToDate) {
                                  await showAppAlert(
                                    context,
                                    title: 'Актуально',
                                    message: 'Установлена актуальная версия',
                                  );
                                } else if (u.status == UpdateStatus.error) {
                                  await showAppAlert(
                                    context,
                                    title: 'Ошибка',
                                    message:
                                        u.error ??
                                        'Не удалось проверить обновления',
                                  );
                                }
                                if (mounted) setState(() {});
                              },
                            );
                          },
                        ),
                        if (UpdateService.instance.hasUpdate)
                          AnimatedBuilder(
                            animation: UpdateService.instance,
                            builder: (context, _) {
                              final u = UpdateService.instance;
                              return CupertinoListTile(
                                title: Text(
                                  'Обновить до ${u.info?.latestVersionName ?? ''}',
                                ),
                                subtitle: const Text('Скачать и установить'),
                                trailing:
                                    u.status == UpdateStatus.downloading ||
                                        u.status == UpdateStatus.verifying
                                    ? const CupertinoActivityIndicator()
                                    : const CupertinoListTileChevron(),
                                onTap: () async {
                                  await u.downloadAndInstall();
                                  if (!mounted) return;
                                  if (u.status ==
                                      UpdateStatus.permissionRequired) {
                                    await showAppAlert(
                                      context,
                                      title: 'Разрешение',
                                      message: 'Разрешите установку приложений для MeAxis в системе.',
                                    );
                                  } else if (u.status == UpdateStatus.error) {
                                    await showAppAlert(
                                      context,
                                      title: 'Ошибка',
                                      message:
                                          u.error ??
                                          'Не удалось скачать обновление',
                                    );
                                  }
                                  if (mounted) setState(() {});
                                },
                              );
                            },
                          ),
                        const CupertinoListTile(
                          title: Text('MeAxis'),
                          subtitle: Text(
                            'Задачи, время и деньги · версия 0.2.0',
                          ),
                        ),
                        CupertinoListTile(
                          title: const Text('Документы'),
                          subtitle: const Text(
                            'Политика и пользовательское соглашение',
                          ),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () =>
                              Navigator.of(context, rootNavigator: true).push(
                                CupertinoPageRoute(
                                  builder: (_) => const LegalScreen(),
                                ),
                              ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editFamilyPassphrase(
    BuildContext context,
    SettingsController settings,
  ) async {
    final controller = TextEditingController(
      text: settings.familyPassphrase ?? '',
    );
    final result = await showCupertinoDialog<String?>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Парольная фраза'),
        content: CupertinoTextField(
          controller: controller,
          placeholder: 'Фраза (не показывается)',
          obscureText: true,
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('Отмена'),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Сохранить'),
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null) await settings.setFamilyPassphrase(result);
  }

  Future<void> _editExchangeRates(
    BuildContext context,
    SettingsController settings,
  ) async {
    final usdController = TextEditingController(
      text: (settings.exchangeRates['USD'] ?? 1).toString(),
    );
    final eurController = TextEditingController(
      text: (settings.exchangeRates['EUR'] ?? 1).toString(),
    );
    await showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: 360,
          color: context.colors.card,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Курсы валют',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  CupertinoListTile(
                    title: const Text('Синхронизировать с интернетом'),
                    trailing: CupertinoSwitch(
                      value: settings.autoSyncExchangeRates,
                      onChanged: (value) async {
                        await settings.setAutoSyncExchangeRates(value);
                        if (value && context.mounted) {
                          final ok = await settings
                              .syncExchangeRatesFromInternet();
                          if (context.mounted) {
                            await showAppAlert(
                              context,
                              title: ok ? 'Готово' : 'Ошибка',
                              message: ok
                                  ? 'Курсы обновлены'
                                  : 'Не удалось загрузить курсы',
                            );
                          }
                        }
                        if (context.mounted) setModalState(() {});
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: CupertinoTextField(
                      placeholder: 'Курс 1 USD = ? RUB',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      controller: usdController,
                      onChanged: (value) {
                        final rate = double.tryParse(
                          value.replaceAll(',', '.'),
                        );
                        if (rate != null) settings.setExchangeRate('USD', rate);
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: CupertinoTextField(
                      placeholder: 'Курс 1 EUR = ? RUB',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      controller: eurController,
                      onChanged: (value) {
                        final rate = double.tryParse(
                          value.replaceAll(',', '.'),
                        );
                        if (rate != null) settings.setExchangeRate('EUR', rate);
                      },
                    ),
                  ),
                  const Spacer(),
                  PrimaryButton(
                    label: 'Готово',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    usdController.dispose();
    eurController.dispose();
  }

  Future<void> _openYandexSettings(BuildContext context) async {
    final service = _yandex;
    if (service == null) return;
    await showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.85,
          color: context.colors.background,
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    'Яндекс ID',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  CupertinoListSection.insetGrouped(
                    header: const Text('Яндекс ID'),
                    children: [
                      CupertinoListTile(
                        title: const Text('Статус'),
                        subtitle: Text(service.statusMessage()),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: CupertinoTextField(
                          controller: _yandexClientController,
                          placeholder: 'YANDEX_CLIENT_ID',
                          onChanged: (value) => service.clientId = value,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: CupertinoTextField(
                          controller: _yandexRedirectController,
                          placeholder:
                              'https://.../callback или finance://oauth/yandex',
                          onChanged: (value) => service.redirectUri = value,
                        ),
                      ),
                      CupertinoListTile(
                        title: const Text('Сохранить настройки'),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () async {
                          service.clientId = _yandexClientController.text;
                          service.redirectUri = _yandexRedirectController.text;
                          if (context.mounted) {
                            await showAppAlert(
                              context,
                              title: 'Сохранено',
                              message: service.statusMessage(),
                            );
                          }
                          setModalState(() {});
                        },
                      ),
                      CupertinoListTile(
                        title: const Text('Подключить Яндекс'),
                        trailing: _yandexLoading
                            ? const CupertinoActivityIndicator()
                            : const CupertinoListTileChevron(),
                        onTap: () async {
                          if (service.clientId == null ||
                              service.redirectUri == null) {
                            await showAppAlert(
                              context,
                              title: 'Вход не настроен',
                              message: service.statusMessage(),
                            );
                            return;
                          }
                          setModalState(() => _yandexLoading = true);
                          try {
                            final verifier = service.createCodeVerifier();
                            final challenge = service.createCodeChallenge(
                              verifier,
                            );
                            _yandexCodeVerifier = verifier;
                            await service.launchAuthorize(challenge);
                            if (context.mounted) {
                              await showAppAlert(
                                context,
                                title: 'Браузер открыт',
                                message: 'Войдите в Яндекс и вставьте сюда code или redirect URL.',
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              await showAppAlert(
                                context,
                                title: 'Ошибка',
                                message: e.toString(),
                              );
                            }
                          } finally {
                            if (context.mounted) {
                              setModalState(() => _yandexLoading = false);
                            }
                          }
                        },
                      ),
                      if (_yandexCodeVerifier != null) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: CupertinoTextField(
                            controller: _yandexCodeController,
                            placeholder: 'Вставьте code или redirect URL',
                          ),
                        ),
                        CupertinoListTile(
                          title: const Text('Завершить вход'),
                          trailing: _yandexLoading
                              ? const CupertinoActivityIndicator()
                              : const CupertinoListTileChevron(),
                          onTap: () async {
                            if (_yandexCodeVerifier == null) return;
                            setModalState(() => _yandexLoading = true);
                            try {
                              final input = _yandexCodeController.text.trim();
                              Uri uri;
                              if (input.startsWith('http')) {
                                uri = Uri.parse(input);
                              } else {
                                uri = Uri.parse(
                                  'https://example.com/callback?code=$input',
                                );
                              }
                              await service.handleCallbackUri(
                                uri,
                                _yandexCodeVerifier!,
                              );
                              final profile = await service.fetchProfile();
                              if (context.mounted) {
                                await showAppAlert(
                                  context,
                                  title: 'Подключено',
                                  message:
                                      service.statusMessage() +
                                      (profile.email == null
                                          ? ''
                                          : '\n${profile.email}'),
                                );
                                setModalState(() {});
                              }
                            } catch (e) {
                              if (context.mounted) {
                                await showAppAlert(
                                  context,
                                  title: 'Ошибка входа',
                                  message: e.toString(),
                                );
                              }
                            } finally {
                              if (context.mounted) {
                                setModalState(() => _yandexLoading = false);
                              }
                            }
                          },
                        ),
                      ],
                      if (service.isSignedIn)
                        CupertinoListTile(
                          title: const Text('Отключить Яндекс'),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () async {
                            await service.signOut();
                            _yandexCodeVerifier = null;
                            _yandexCodeController.clear();
                            setModalState(() {});
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: 'Готово',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _pickThemeMode(
    BuildContext context,
    SettingsController settings,
  ) async {
    final result = await showCupertinoModalPopup<AppThemeMode>(
      context: context,
      barrierColor: context.colors.background,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Тема'),
        actions: AppThemeMode.values.map((m) {
          final selected = m == settings.themeMode;
          return CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(m),
            isDefaultAction: selected,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  Icon(
                    CupertinoIcons.checkmark,
                    size: 16,
                    color: context.colors.accent,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(m.label),
              ],
            ),
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          child: const Text('Отмена'),
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
    if (result != null) await settings.setThemeMode(result);
  }

  Future<void> _pickInterfaceMode(
    BuildContext context,
    SettingsController settings,
  ) async {
    final result = await showCupertinoModalPopup<AppInterfaceMode>(
      context: context,
      barrierColor: context.colors.background,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Интерфейс'),
        actions: AppInterfaceMode.values.map((m) {
          final selected = m == settings.interfaceMode;
          return CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(m),
            isDefaultAction: selected,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  Icon(
                    CupertinoIcons.checkmark,
                    size: 16,
                    color: context.colors.accent,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(m.label),
              ],
            ),
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          child: const Text('Отмена'),
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
    if (result != null) await settings.setInterfaceMode(result);
  }

  bool _sectionVisible(List<String> keywords) {
    if (_settingsQuery.isEmpty) return true;
    final q = _settingsQuery.toLowerCase();
    return keywords.any(
      (k) => k.toLowerCase().contains(q) || q.contains(k.toLowerCase()),
    );
  }

  bool _generalGroupSectionVisible(String group, List<String> keywords) {
    if (_settingsQuery.isNotEmpty) return _sectionVisible(keywords);
    return _generalGroup == group;
  }

  String _generalGroupLabel(String value) {
    return switch (value) {
      'data' => 'Данные',
      'appearance' => 'Внешний вид',
      'sync' => 'Синхронизация',
      'general' => 'Безопасность и общие',
      'about' => 'О приложении',
      'focus' => 'Фокус и задачи',
      _ => 'Данные',
    };
  }

  Color _groupColor(String value) {
    switch (value) {
      case 'data':
        return const Color(0xFF007AFF);
      case 'appearance':
        return const Color(0xFF8E44AD);
      case 'sync':
        return const Color(0xFF2ECC71);
      case 'general':
        return const Color(0xFF7F8C8D);
      case 'about':
        return const Color(0xFF9B59B6);
      case 'focus':
        return const Color(0xFFFF9500);
      default:
        return const Color(0xFF95A5A6);
    }
  }

  String _syncLabel(SyncStatus status) {
    switch (status) {
      case SyncStatus.idle:
        return 'Idle';
      case SyncStatus.syncing:
        return 'Syncing';
      case SyncStatus.success:
        return 'Connected';
      case SyncStatus.offline:
        return 'Offline';
      case SyncStatus.error:
        return 'Error';
      case SyncStatus.unauthenticated:
        return 'Local';
    }
  }

  Future<void> _pickGeneralGroup() async {
    final result = await showCupertinoModalPopup<String>(
      context: context,
      barrierColor: context.colors.background,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Группа настроек'),
        actions: ['data', 'appearance', 'sync', 'general', 'about', 'focus']
            .map((g) {
              final selected = g == _generalGroup;
              final label = _generalGroupLabel(g);
              return CupertinoActionSheetAction(
                onPressed: () => Navigator.of(ctx).pop(g),
                isDefaultAction: selected,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (selected) ...[
                      Icon(
                        CupertinoIcons.checkmark,
                        size: 16,
                        color: context.colors.accent,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(label),
                  ],
                ),
              );
            })
            .toList(),
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          child: const Text('Отмена'),
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
    if (result != null && mounted) setState(() => _generalGroup = result);
  }

  String _licenseTitle(LicenseService license) => switch (license.state) {
    LicenseState.premium => 'Premium',
    LicenseState.premiumExpired => 'Лицензия истекла',
    LicenseState.demoExpired => 'Требуется активация',
    LicenseState.demo => 'Пробный период',
  };

  String _licenseSubtitle(LicenseService license) => switch (license.state) {
    LicenseState.premium => 'Активна · ${license.license?.name ?? 'Premium'}',
    LicenseState.premiumExpired => 'Активируйте новый ключ',
    LicenseState.demoExpired => 'Демо закончилось',
    LicenseState.demo => 'Осталось ${license.demoDaysLeft} дн. из 30',
  };

  String _syncStatusLabel(SyncStatus status) => switch (status) {
    SyncStatus.idle => 'Ожидание',
    SyncStatus.syncing => 'Синхронизация…',
    SyncStatus.success => 'Успешно',
    SyncStatus.error => 'Ошибка',
    SyncStatus.offline => 'Офлайн',
    SyncStatus.unauthenticated => 'Локальный режим (аккаунт не подключён)',
  };

  Future<void> _addCategoryRule(
    BuildContext context,
    SettingsController settings,
    FinanceStore store,
  ) async {
    final keywordController = TextEditingController();
    final keyword = await showCupertinoDialog<String>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Ключевое слово'),
        content: CupertinoTextField(
          controller: keywordController,
          placeholder: 'Например, пятёрочка',
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('Отмена'),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Далее'),
            onPressed: () =>
                Navigator.of(dialogContext).pop(keywordController.text.trim()),
          ),
        ],
      ),
    );
    keywordController.dispose();
    if (keyword == null || keyword.isEmpty) return;

    final category = await showCupertinoModalPopup<Category>(
      context: context,
      barrierColor: context.colors.background,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Категория'),
        actions: store.categoriesByType(CategoryType.expense).map((c) {
          return CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(c),
            child: Text(c.name),
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          child: const Text('Отмена'),
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
    if (category == null) return;
    await settings.addCategoryRule(keyword, category.id);
    if (mounted) setState(() {});
  }

  Future<void> _pickCurrency(
    BuildContext context,
    SettingsController settings,
  ) async {
    final result = await showCupertinoModalPopup<String>(
      context: context,
      barrierColor: context.colors.background,
      builder: (_) => CupertinoActionSheet(
        title: const Text('Валюта'),
        actions: ['RUB', 'USD', 'EUR'].map((c) {
          return CupertinoActionSheetAction(
            child: Text(c),
            onPressed: () => Navigator.of(context).pop(c),
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          child: const Text('Отмена'),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
    );
    if (result != null) await settings.setDefaultCurrency(result);
  }

  Future<void> _pickReminderTime(
    BuildContext context,
    SettingsController settings,
  ) async {
    var hour = settings.reminderHour;
    var minute = settings.reminderMinute;
    await showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (_) => Container(
        height: 300,
        color: context.colors.card,
        child: Column(
          children: [
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                initialDateTime: DateTime(2020, 1, 1, hour, minute),
                onDateTimeChanged: (d) {
                  hour = d.hour;
                  minute = d.minute;
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: PrimaryButton(
                label: 'Сохранить',
                onPressed: () async {
                  await settings.setReminder(true, hour: hour, minute: minute);
                  await ReminderService.scheduleDaily(hour, minute);
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSetPin(BuildContext context, SettingsController settings) {
    _pinController.clear();
    showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Установить PIN'),
        content: CupertinoTextField(
          controller: _pinController,
          placeholder: '4 цифры',
          obscureText: true,
          keyboardType: TextInputType.number,
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('Отмена'),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Сохранить'),
            onPressed: () async {
              final pin = _pinController.text.trim();
              if (pin.length < 4) return;
              await settings.setPin(pin);
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            },
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

bool _isChildRestricted(BuildContext context) {
  try {
    return !context.read<FinanceStore>().hasActiveAdult;
  } catch (_) {
    return false;
  }
}
