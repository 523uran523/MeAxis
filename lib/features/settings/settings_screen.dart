import '../../l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:local_auth/local_auth.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../focus/management/management_screen.dart';
import '../focus/settings/settings_screen.dart' as focus_settings;

import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/app_mode.dart';
import '../../core/calculators/money_scope.dart';
import '../../data/models/member.dart';
import '../../core/utils/app_utils.dart';
import '../../core/backup_service.dart';
import '../../core/auto_backup_service.dart';

import 'package:intl/intl.dart';

import '../../core/reminder_service.dart';
import '../../core/exact_alarm_service.dart';
import '../categories/categories_screen.dart';
import '../import/csv_import_screen.dart';
import '../goals/goals_screen.dart';
import '../members/members_screen.dart';
import '../loans/loans_screen.dart';
import '../loans/debts_screen.dart';
import '../recurring/recurring_screen.dart';
import '../onboarding/onboarding_sheet.dart';
import '../licensing/license_screen.dart';
import '../licensing/legal_screen.dart';
import 'sync_settings_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'permission_health_screen.dart';
import 'share_snapshot_screen.dart';
import 'bluetooth_sync_screen.dart';
import 'lan_sync_screen.dart';
import 'auto_sync_screen.dart';
import '../../core/error_log_service.dart';
import '../../core/sync_service.dart';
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
  late final TextEditingController _pinConfirmController;
  final TextEditingController _settingsSearchController =
      TextEditingController();
  String _settingsQuery = '';
  int _syncTick = 0;
  String _generalGroup = 'data';
  int _autoBackupCount = 0;
  DateTime? _autoBackupLatest;
  DateTime? _lastBackupAt;
  DateTime? _lastImportAt;

  @override
  void initState() {
    super.initState();
    _pinController = TextEditingController();
    _pinConfirmController = TextEditingController();
    _settingsSearchController.addListener(() {
      if (!mounted) return;
      setState(() => _settingsQuery = _settingsSearchController.text.trim());
    });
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

  @override
  void dispose() {
    _pinController.dispose();
    _pinConfirmController.dispose();
    _settingsSearchController.dispose();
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
        middle:  Text(AppLocalizations.of(context)!.settingsTitle),
        backgroundColor: colors.bar,
        border: null,
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints:  BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: AppSpacing.page,
              children: [
                CupertinoSearchTextField(
                  controller: _settingsSearchController,
                  placeholder: AppLocalizations.of(context)!.settingsSearchPlaceholder,
                  prefixIcon:  Icon(CupertinoIcons.search, size: 18),
                ),
                 SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final group in _groupOrder)
                      AppChip(
                        label: _generalGroupLabel(group),
                        selected: _generalGroup == group,
                        color: _groupColor(group),
                        onTap: () {
                          _loadAutoBackupStatus();
                          setState(() => _generalGroup = group);
                        },
                      ),
                  ],
                ),
                 SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    Pill(
                      _syncLabel(sync.status),
                      icon: sync.status == SyncStatus.unauthenticated
                          ? CupertinoIcons.cloud
                          : CupertinoIcons.checkmark_alt,
                      color: sync.status == SyncStatus.error
                          ? colors.red
                          : colors.accent,
                    ),
                    Pill(
                      AppLocalizations.of(context)!.settingsBackupCount(count: _autoBackupCount),
                      icon: CupertinoIcons.doc_on_doc,
                      color: _autoBackupCount == 0
                          ? colors.secondaryLabel
                          : colors.accent,
                    ),
                    Pill(
                      license.isPremium ? 'Premium' : 'Demo',
                      icon: license.isPremium
                          ? CupertinoIcons.checkmark_seal_fill
                          : CupertinoIcons.checkmark_seal,
                      color: license.isPremium ? colors.green : colors.orange,
                    ),
                    Pill(
                      AppLocalizations.of(context)!.settingsMemberCount(count: store.members.length),
                      icon: CupertinoIcons.person_2,
                      color: colors.accent,
                    ),
                  ],
                ),
                 SizedBox(height: AppSpacing.xl),
                if (_generalGroup == 'focus' && _settingsQuery.isEmpty)
                   focus_settings.FocusSettingsPanel(),
                if (_generalGroupSectionVisible('data', [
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
                  AppSection(
                    title: AppLocalizations.of(context)!.commonData,
                    children: [
                      AppListTile(
                        title: 'Категории',
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) =>  CategoriesScreen(),
                            fullscreenDialog: true,
                          ),
                        ),
                      ),
                      AppListTile(
                        title: 'Участники семьи',
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) =>  MembersScreen(),
                            fullscreenDialog: true,
                          ),
                        ),
                      ),
                      AppListTile(
                        title: 'Кредиты',
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) =>  LoansScreen(),
                            fullscreenDialog: true,
                          ),
                        ),
                      ),
                      AppListTile(
                        title: 'Долги',
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) =>  DebtsScreen(),
                            fullscreenDialog: true,
                          ),
                        ),
                      ),
                      AppListTile(
                        title: 'Цели и накопления',
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) =>  GoalsScreen(),
                            fullscreenDialog: true,
                          ),
                        ),
                      ),
                      AppListTile(
                        title: 'Регулярные платежи',
                        subtitle: 'ЗП, кредиты, коммуналка',
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) =>  RecurringScreen(),
                            fullscreenDialog: true,
                          ),
                        ),
                      ),
                      AppListTile(
                        title: 'Управление тегами',
                        subtitle: 'Добавление, переименование, удаление',
                        onTap: () =>
                            Navigator.of(context, rootNavigator: true).push(
                              CupertinoPageRoute(
                                builder: (_) =>
                                     ManagementScreen(initialTab: 'tags'),
                              ),
                            ),
                      ),
                      AppListTile(
                        title: '\u0410\u0432\u0442\u043e\u043a\u043e\u043f\u0438\u0438',
                        subtitle: _autoBackupCount == 0
                            ? '\u041d\u0435\u0442 \u0430\u0432\u0442\u043e\u043a\u043e\u043f\u0438\u0439'
                            : '$_autoBackupCount, \u043f\u043e\u0441\u043b\u0435\u0434\u043d\u044f\u044f: ${_autoBackupLatest != null ? DateFormat('dd.MM.yyyy HH:mm').format(_autoBackupLatest!) : '\u043d\u0435\u0442 \u0434\u0430\u0442\u044b'}',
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
                          child:  Text('Проверить резервные копии'),
                        ),
                      ),
                      AppListTile(
                        title: 'Последний бэкап/импорт',
                        subtitle:
                            'Бэкап: ${_lastBackupAt != null ? DateFormat('dd.MM.yyyy HH:mm').format(_lastBackupAt!) : 'нет'}\n'
                            'Импорт: ${_lastImportAt != null ? DateFormat('dd.MM.yyyy HH:mm').format(_lastImportAt!) : 'нет'}',
                      ),
                      AppListTile(
                        title: 'Экспорт данных (JSON)',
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
                                title: AppLocalizations.of(context)!.commonError,
                                message: e.toString(),
                              );
                            }
                          }
                        },
                      ),
                      if (!_isChildRestricted(context))
                        AppListTile(
                          title: 'Слить данные из файла (merge)',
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
                                  await BackupService.saveAutoJson(safetyData);
                              if (safetyPath == null) {
                                throw  FormatException(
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
                                    title: AppLocalizations.of(context)!.commonError,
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
                                  title: AppLocalizations.of(context)!.commonFinish,
                                  message: 'Данные объединены',
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                await showAppAlert(
                                  context,
                                  title: AppLocalizations.of(context)!.commonError,
                                  message: e.toString(),
                                );
                              }
                            }
                          },
                        ),
                      if (!_isChildRestricted(context))
                        AppListTile(
                          title: 'Восстановить из JSON',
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
                                FinanceStore.validateFinanceBackup(safetyData);
                                final safetyPath =
                                    await BackupService.saveEmergencyJson(
                                      safetyData,
                                    ) ??
                                    await BackupService.saveAutoJson(
                                      safetyData,
                                    );
                                if (safetyPath == null) {
                                  throw  FormatException(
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
                                    title: AppLocalizations.of(context)!.commonFinish,
                                    message: 'Данные восстановлены',
                                  );
                                }
                              }
                            } catch (e) {
                              if (context.mounted) {
                                await showAppAlert(
                                  context,
                                  title: AppLocalizations.of(context)!.commonError,
                                  message: e.toString(),
                                );
                              }
                            }
                          },
                        ),
                      if (!_isChildRestricted(context))
                        AppListTile(
                          title: 'Импорт операций (CSV)',
                          onTap: () =>
                              Navigator.push(context, MaterialPageRoute(builder: (_) => CsvImportScreen(store: store))),
                        ),
                      AppListTile(
                        title: 'Пересчитать балансы по операциям',
                        onTap: () async {
                          await store.rebuildBalances();
                          if (context.mounted) {
                            await showAppAlert(
                              context,
                              title: AppLocalizations.of(context)!.commonFinish,
                              message: 'Балансы пересчитаны',
                            );
                          }
                        },
                      ),
                      if (!_isChildRestricted(context))
                        AppListTile(
                          title:
                              'Очистить транзакции (оставить счета/категории)',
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
                                title: AppLocalizations.of(context)!.commonFinish,
                                message: 'Транзакции очищены',
                              );
                            }
                          },
                        ),
                      if (store.canUndoTransactionDelete)
                        AppListTile(
                          title: 'Отменить удаление транзакции',
                          onTap: () async {
                            await store.undoLastTransactionDelete();
                            if (context.mounted) {
                              setState(() => _syncTick++);
                              await showAppAlert(
                                context,
                                title: AppLocalizations.of(context)!.commonFinish,
                                message: 'Последняя транзакция восстановлена',
                              );
                            }
                          },
                        ),
                      if (store.canUndoDebtDelete)
                        AppListTile(
                          title: 'Отменить удаление долга',
                          onTap: () async {
                            await store.undoLastDebtDelete();
                            if (context.mounted) {
                              setState(() => _syncTick++);
                              await showAppAlert(
                                context,
                                title: AppLocalizations.of(context)!.commonFinish,
                                message: 'Последний долг восстановлен',
                              );
                            }
                          },
                        ),
                      if (store.canUndoGoalDelete)
                        AppListTile(
                          title: 'Отменить удаление цели',
                          onTap: () async {
                            await store.undoLastGoalDelete();
                            if (context.mounted) {
                              setState(() => _syncTick++);
                              await showAppAlert(
                                context,
                                title: AppLocalizations.of(context)!.commonFinish,
                                message: 'Последняя цель восстановлена',
                              );
                            }
                          },
                        ),
                      AppListTile(
                        title: 'Экспорт операций (CSV)',
                        onTap: () async {
                          try {
                            final ok = await BackupService.saveTransactionsCsv(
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
                                title: AppLocalizations.of(context)!.commonError,
                                message: e.toString(),
                              );
                            }
                          }
                        },
                      ),
                      AppListTile(
                        title: 'Экспорт диагностического лога',
                        subtitle: 'Отправить локальный лог ошибок (без отправки)',
                        onTap: () async {
                          final logFile = await ErrorLogService().currentFile();
                          if (logFile == null) {
                            if (context.mounted) {
                              await showAppAlert(
                                context,
                                title: 'Пусто',
                                message: 'Лог ошибок пока пуст',
                              );
                            }
                            return;
                          }
                          if (context.mounted) {
                            await SharePlus.instance.share(
                              ShareParams(
                                files: [XFile(logFile.path)],
                                text: 'MeAxis diagnostic log',
                                subject: 'MeAxis Diagnostic Log',
                              ),
                            );
                          }
                        },
                      ),
                      AppListTile(
                        title: 'Поделиться снапшотом (пароль + файл)',
                        subtitle: 'Зашифрованный полный бэкап для передачи партнёру',
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) =>  ShareSnapshotScreen(),
                          ),
                        ),
                      ),
                      AppListTile(
                        title: 'Bluetooth синхронизация',
                        subtitle: 'Передача снапшота по Bluetooth LE (рядом)',
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) =>  BluetoothSyncScreen(),
                          ),
                        ),
                      ),
                      AppListTile(
                        title: 'LAN синхронизация',
                        subtitle: 'Передача снапшота по локальной сети (Wi-Fi)',
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) =>  LanSyncScreen(),
                          ),
                        ),
                      ),
                      AppListTile(
                        title: 'Авто-синхронизация',
                        subtitle: 'Автоматическая передача по приоритету транспортов',
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) =>  AutoSyncScreen(),
                          ),
                        ),
                      ),
                      AppListTile(
                        title: 'Совокупный баланс (базовая валюта RUB)',
                        info: formatMoney(
                          store.totalBalanceInBaseMinor(settings.exchangeRates),
                        ),
                      ),
                      AppListTile(
                        title: 'Язык интерфейса',
                        subtitle: settings.preferredLocale == null
                            ? 'Системный (${Localizations.localeOf(context).languageCode})'
                            : settings.preferredLocale!.languageCode,
                        onTap: () async {
                          final choice = await showCupertinoModalPopup<String>(
                            context: context,
                            builder: (ctx) => CupertinoActionSheet(
                              title:  Text('Язык интерфейса'),
                              actions: [
                                CupertinoActionSheetAction(
                                  onPressed: () => Navigator.pop(ctx, 'ru'),
                                  child:  Text('Русский'),
                                ),
                                CupertinoActionSheetAction(
                                  onPressed: () => Navigator.pop(ctx, 'en'),
                                  child:  Text('English'),
                                ),
                                CupertinoActionSheetAction(
                                  onPressed: () => Navigator.pop(ctx, ''),
                                  child:  Text('Системный'),
                                ),
                              ],
                              cancelButton: CupertinoActionSheetAction(
                                onPressed: () => Navigator.pop(ctx, 'cancel'),
                                child:  Text(AppLocalizations.of(context)!.commonCancel),
                              ),
                            ),
                          );
                          if (!context.mounted || choice == null || choice == 'cancel') return;
                          if (choice.isEmpty) {
                            await settings.setPreferredLocale(null);
                          } else {
                            await settings.setPreferredLocale(choice == 'ru' ?  Locale('ru', 'RU') :  Locale('en', 'US'));
                          }
                        },
                      ),
                      AppListTile(
                        title: 'Курсы валют (USD, EUR)',
                        subtitle: 'Настройка и синхронизация',
                        onTap: () => _editExchangeRates(context, settings),
                      ),
                      ...settings.categoryRules.map((rule) {
                        final cat = store.categoryById(rule.categoryId);
                        return AppListTile(
                          title: rule.keyword,
                          subtitle: cat?.name ?? rule.categoryId,
                          trailing: Semantics(
                            label: AppLocalizations.of(context)!.commonDelete,
                            button: true,
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: CupertinoButton(
                                padding: EdgeInsets.zero,
                                child:  Icon(CupertinoIcons.delete),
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
                      AppListTile(
                        title: 'Добавить правило',
                        onTap: () => _addCategoryRule(context, settings, store),
                      ),
                      AppListTile(
                        title: 'Последняя копия',
                        info: settings.lastAutoBackupAt == null
                            ? 'никогда'
                            : '${DateTime.now().difference(settings.lastAutoBackupAt!).inDays} дн. назад',
                      ),
                      AppListTile(
                        title: 'Сделать автобэкап сейчас',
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
                              title: AppLocalizations.of(context)!.commonError,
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
                  'режим',
                  'кто я',
                  'участник',
                ]))
                  AppSection(
                    title: 'Внешний вид',
                    children: [
                      AppListTile(
                        title: 'Режим работы',
                        subtitle: settings.appMode.description(context),
                        info: settings.appMode.shortLabel(context),
                        onTap: () => _pickAppMode(context, settings),
                      ),
                      if (settings.appMode.needsActiveMember)
                        AppListTile(
                          title: 'Кто я',
                          subtitle: 'Для быстрого ввода, задач и запросов',
                          info:
                              context.watch<FinanceStore>().activeMember?.name ??
                              'Не выбрано',
                          onTap: () => _pickActiveMember(context, settings),
                        ),
                      AppListTile(
                        title: 'Тема',
                        info: settings.themeMode.label(context),
                        onTap: () => _pickThemeMode(context, settings),
                      ),
                      AppListTile(
                        title: 'Валюта по умолчанию',
                        info: settings.defaultCurrency,
                        onTap: () => _pickCurrency(context, settings),
                      ),
                      AppListTile(
                        title: 'Интерфейс',
                        info: settings.interfaceMode.label(context),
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
                  'аккаунт',
                  'пространство',
                ]))
                  AppSection(
                    title: 'Синхронизация',
                    children: [
                      StreamBuilder<SyncStatus>(
                        stream: context.read<SyncService>().statusStream,
                        initialData: context.read<SyncService>().status,
                        builder: (context, snapshot) {
                          final status =
                              snapshot.data ??
                              context.read<SyncService>().status;
                          return AppListTile(
                            title: 'Статус синхронизации',
                            subtitle: _syncStatusLabel(status),
                            info: context.read<SyncService>().deviceId ?? '-',
                          );
                        },
                      ),
                      AppListTile(
                        title: 'Ожидающие изменения',
                        trailing: FutureBuilder<int>(
                          key: ValueKey(_syncTick),
                          future: context.read<SyncRepository>().pendingCount(),
                          builder: (context, snapshot) {
                            return Text('${snapshot.data ?? 0}');
                          },
                        ),
                      ),
                      AppListTile(
                        title: 'Синхронизировать',
                        subtitle: 'Локальная очередь и облачный backend, когда он подключён',
                        onTap: () async {
                          final service = context.read<SyncService>();
                          final result = await service.syncNow();
                          if (!context.mounted) return;
                          setState(() => _syncTick++);
                          await showAppAlert(
                            context,
                            title: result.success
                                ? AppLocalizations.of(context)!.commonFinish
                                : 'Синхронизация недоступна',
                            message: result.success
                                ? 'Отправлено: ${result.pushed}, получено: ${result.pulled}'
                                : (result.error ?? 'Backend не подключён'),
                          );
                        },
                      ),
                      AppListTile(
                        title: 'Парольная фраза для шифрования',
                        subtitle: 'Используется при отправке данных в облако',
                        info: settings.familyPassphrase == null
                            ? 'Не задана'
                            : 'Задана',
                        onTap: () => _editFamilyPassphrase(context, settings),
                      ),
                      AppListTile(
                        title: 'Аккаунт и пространство',
                        subtitle: settings.hasSyncAccount
                            ? '${settings.syncEmail ?? 'Аккаунт подключён'} · '
                                  '${settings.syncServerUrl}'
                            : 'Не подключено · ${settings.syncServerUrl}',
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) =>  SyncSettingsScreen(),
                          ),
                        ),
                      ),
                      AppListTile(
                        title: 'Яндекс Диск',
                        subtitle: 'В разработке',
                        info: AppLocalizations.of(context)!.commonUnavailable,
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
                  AppSection(
                    title: 'Общие',
                    children: [
                      AppListTile(
                        title: 'Ежедневное напоминание',
                        trailing: CupertinoSwitch(
                          value: settings.reminderEnabled,
                          onChanged: (v) async {
                            await settings.setReminder(v);
                            if (v) {
                              if (!await ExactAlarmService
                                  .canScheduleExactAlarms()) {
                                await ExactAlarmService
                                    .requestExactAlarmPermission();
                              }
                              await ReminderService.scheduleDaily(
                                settings.reminderHour,
                                settings.reminderMinute,
                                locale: Localizations.localeOf(context),
                              );
                            } else {
                              await ReminderService.cancel();
                            }
                          },
                        ),
                      ),
                      AppListTile(
                        title: 'Точные будильники',
                        subtitle: 'Нужны, чтобы напоминание приходило ровно в срок',
                        onTap: () async {
                          if (await ExactAlarmService.canScheduleExactAlarms()) {
                            if (!mounted) return;
                            await showAppAlert(
                              context,
                              title: 'Доступ выдан',
                              message: 'Приложение может ставить точные будильники.',
                            );
                          } else {
                            await ExactAlarmService.requestExactAlarmPermission();
                          }
                        },
                      ),
                      AppListTile(
                        title: 'Время',
                        info:
                            '${settings.reminderHour.toString().padLeft(2, '0')}:${settings.reminderMinute.toString().padLeft(2, '0')}',
                        onTap: () => _pickReminderTime(context, settings),
                      ),
                      AppListTile(
                        title: 'PIN-код',
                        info: settings.hasPin ? 'Включён' : 'Выключен',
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
                        AppListTile(
                          title: 'Сменить PIN-код',
                          onTap: () => _showSetPin(context, settings),
                        ),
                        AppListTile(
                          title: 'Биометрия',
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
                                        title: AppLocalizations.of(context)!.commonUnavailable,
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
                                      title: AppLocalizations.of(context)!.commonError,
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
                      AppListTile(
                        title: 'Проверка разрешений',
                        subtitle:
                            'Уведомления, точные будильники, Do Not Disturb',
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) =>
                                 PermissionHealthScreen(),
                          ),
                        ),
                      ),
                      AppListTile(
                        title: 'Онбординг',
                        subtitle: 'Показать снова',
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
                  AppSection(
                    title: 'Лицензия/О приложении',
                    children: [
                      AppListTile(
                        title: _licenseTitle(license),
                        subtitle: _licenseSubtitle(license),
                        onTap: () =>
                            Navigator.of(context, rootNavigator: true).push(
                              CupertinoPageRoute(
                                builder: (_) => LicenseScreen(service: license),
                              ),
                            ),
                      ),
                      AppListTile(
                        title: 'Сервер обновлений',
                        subtitle: UpdateService.instance.updateServerLabel,
                        onTap: () async {
                          final picked = await showAppActionSheet<String>(
                            context,
                            title: 'Сервер обновлений',
                            options:  [
                              UpdateService.primaryServerId,
                              UpdateService.secondaryServerId,
                            ],
                            labelOf: (id) => id == UpdateService.primaryServerId
                                ? 'VPS PRIMARY'
                                : 'TEST TECNO',
                            selected:
                                UpdateService.instance.selectedUpdateServerId,
                          );
                          if (picked != null)
                            await UpdateService.instance.setUpdateServer(
                              picked,
                            );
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
                              statusText = u.error ?? AppLocalizations.of(context)!.commonError;
                              break;
                            default:
                              statusText = 'Не проверялось';
                          }
                          return AppListTile(
                            title: 'Проверить обновления',
                            subtitle: statusText,
                            trailing:
                                u.status == UpdateStatus.checking ||
                                    u.status == UpdateStatus.downloading ||
                                    u.status == UpdateStatus.verifying
                                ?  CupertinoActivityIndicator()
                                :  CupertinoListTileChevron(),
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
                                  title: AppLocalizations.of(context)!.commonError,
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
                            return AppListTile(
                              title:
                                  'Обновить до ${u.info?.latestVersionName ?? ''}',
                              subtitle: 'Скачать и установить',
                              trailing:
                                  u.status == UpdateStatus.downloading ||
                                      u.status == UpdateStatus.verifying
                                  ?  CupertinoActivityIndicator()
                                  :  CupertinoListTileChevron(),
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
                                    title: AppLocalizations.of(context)!.commonError,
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
                      AppListTile(
                        title: 'MeAxis',
                        subtitle: _aboutSubtitle(context),
                      ),
                      AppListTile(
                        title: 'Документы',
                        subtitle: 'Политика и пользовательское соглашение',
                        onTap: () =>
                            Navigator.of(context, rootNavigator: true).push(
                              CupertinoPageRoute(
                                builder: (_) =>  LegalScreen(),
                              ),
                            ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editFamilyPassphrase(
    BuildContext context,
    SettingsController settings,
  ) async {
    final result = await showAppTextInput(
      context,
      title: 'Парольная фраза',
      initial: settings.familyPassphrase ?? '',
      hint: 'Фраза для шифрования',
      obscureText: true,
      confirmLabel: AppLocalizations.of(context)!.commonSave,
    );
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
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final colors = AppColors(CupertinoTheme.brightnessOf(ctx));
          return Container(
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius:  BorderRadius.vertical(
                top: Radius.circular(AppRadius.sheet),
              ),
            ),
            padding: EdgeInsets.only(
              top: AppSpacing.sm,
              bottom: MediaQuery.of(ctx).padding.bottom + AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                 SheetHandle(),
                Padding(
                  padding:  EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Text(
                    'Курсы валют',
                    style: TextStyle(
                      fontSize: AppText.headline,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: colors.label,
                    ),
                  ),
                ),
                Padding(
                  padding:  EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: AppListTile(
                    title: 'Синхронизировать с интернетом',
                    trailing: CupertinoSwitch(
                      value: settings.autoSyncExchangeRates,
                      onChanged: (value) async {
                        await settings.setAutoSyncExchangeRates(value);
                        if (value) {
                          final ok = await settings
                              .syncExchangeRatesFromInternet();
                          if (ctx.mounted) {
                            await showAppAlert(
                              ctx,
                              title: ok ? AppLocalizations.of(context)!.commonFinish : AppLocalizations.of(context)!.commonError,
                              message: ok
                                  ? 'Курсы обновлены'
                                  : 'Не удалось загрузить курсы',
                            );
                          }
                        }
                        if (ctx.mounted) setModalState(() {});
                      },
                    ),
                  ),
                ),
                Padding(
                  padding:  EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  child: AppField(
                    controller: usdController,
                    label: 'Курс USD',
                    hint: 'Сколько рублей за 1 USD',
                    keyboardType:  TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (value) {
                      final rate = double.tryParse(value.replaceAll(',', '.'));
                      if (rate != null) settings.setExchangeRate('USD', rate);
                    },
                  ),
                ),
                Padding(
                  padding:  EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  child: AppField(
                    controller: eurController,
                    label: 'Курс EUR',
                    hint: 'Сколько рублей за 1 EUR',
                    keyboardType:  TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (value) {
                      final rate = double.tryParse(value.replaceAll(',', '.'));
                      if (rate != null) settings.setExchangeRate('EUR', rate);
                    },
                  ),
                ),
                Padding(
                  padding:  EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    0,
                  ),
                  child: PrimaryButton(
                    label: AppLocalizations.of(context)!.commonFinish,
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    usdController.dispose();
    eurController.dispose();
  }

  Future<void> _pickThemeMode(
    BuildContext context,
    SettingsController settings,
  ) async {
    final result = await showAppActionSheet<AppThemeMode>(
      context,
      title: 'Тема',
      options: AppThemeMode.values,
      labelOf: (mode) => mode.label(context),
      selected: settings.themeMode,
    );
    if (result != null) await settings.setThemeMode(result);
  }

  Future<void> _pickInterfaceMode(
    BuildContext context,
    SettingsController settings,
  ) async {
    final result = await showAppActionSheet<AppInterfaceMode>(
      context,
      title: 'Интерфейс',
      options: AppInterfaceMode.values,
      labelOf: (mode) => mode.label(context),
      selected: settings.interfaceMode,
    );
    if (result != null) await settings.setInterfaceMode(result);
  }

  Future<void> _pickAppMode(
    BuildContext context,
    SettingsController settings,
  ) async {
    final result = await showAppActionSheet<AppMode>(
      context,
      title: 'Режим работы',
      options: AppMode.values,
      labelOf: (mode) => mode.label(context),
      selected: settings.appMode,
    );
    if (result == null) return;
    await settings.setAppMode(result);
    if (result == AppMode.solo) {
      await settings.setMoneyScope(MoneyScope.all);
    }
  }

  Future<void> _pickActiveMember(
    BuildContext context,
    SettingsController settings,
  ) async {
    final store = context.read<FinanceStore>();
    final members = store.activeMembers;
    if (members.isEmpty) {
      await showAppAlert(
        context,
        title: 'Нет участников',
        message: 'Добавьте участников в разделе «Участники».',
      );
      return;
    }
    final result = await showAppActionSheet<Member>(
      context,
      title: 'Кто я на этом устройстве',
      options: members,
      labelOf: (member) => member.name,
      selected: store.activeMember,
    );
    if (result != null) await settings.setActiveMember(result.id);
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

  static const List<String> _groupOrder = [
    'data',
    'appearance',
    'sync',
    'general',
    'about',
    'focus',
  ];

  String _generalGroupLabel(String value) {
    return switch (value) {
      'data' => AppLocalizations.of(context)!.commonData,
      'appearance' => 'Внешний вид',
      'sync' => 'Синхронизация',
      'general' => 'Безопасность и общие',
      'about' => 'О приложении',
      'focus' => 'Фокус и задачи',
      _ => AppLocalizations.of(context)!.commonData,
    };
  }

  Color _groupColor(String value) {
    switch (value) {
      case 'data':
        return  Color(0xFF007AFF);
      case 'appearance':
        return  Color(0xFF8E44AD);
      case 'sync':
        return  Color(0xFF2ECC71);
      case 'general':
        return  Color(0xFF7F8C8D);
      case 'about':
        return  Color(0xFF9B59B6);
      case 'focus':
        return  Color(0xFFFF9500);
      default:
        return  Color(0xFF95A5A6);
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
    SyncStatus.success => AppLocalizations.of(context)!.commonSuccess,
    SyncStatus.error => AppLocalizations.of(context)!.commonError,
    SyncStatus.offline => 'Офлайн',
    SyncStatus.unauthenticated => 'Локальный режим (аккаунт не подключён)',
  };

  Future<void> _addCategoryRule(
    BuildContext context,
    SettingsController settings,
    FinanceStore store,
  ) async {
    final keyword = await showAppTextInput(
      context,
      title: 'Ключевое слово',
      hint: 'Например, пятёрочка',
      confirmLabel: AppLocalizations.of(context)!.commonNext,
    );
    if (keyword == null || keyword.isEmpty) return;

    final category = await showAppActionSheet<Category>(
      context,
      title: 'Категория',
      options: store.categoriesByType(CategoryType.expense),
      labelOf: (c) => c.name,
    );
    if (category == null) return;
    await settings.addCategoryRule(keyword, category.id);
    if (mounted) setState(() {});
  }

  Future<void> _pickCurrency(
    BuildContext context,
    SettingsController settings,
  ) async {
    final result = await showAppActionSheet<String>(
      context,
      title: 'Валюта',
      options:  ['RUB', 'USD', 'EUR'],
      labelOf: (code) => code,
      selected: settings.defaultCurrency,
    );
    if (result != null) await settings.setDefaultCurrency(result);
  }

  Future<void> _pickReminderTime(
    BuildContext context,
    SettingsController settings,
  ) async {
    final picked = await showAppDatePicker(
      context,
      initial: DateTime(
        2020,
        1,
        1,
        settings.reminderHour,
        settings.reminderMinute,
      ),
      title: 'Напоминание',
      mode: CupertinoDatePickerMode.time,
    );
    if (picked == null) return;
    await settings.setReminder(true, hour: picked.hour, minute: picked.minute);
    await ReminderService.scheduleDaily(
      picked.hour,
      picked.minute,
      locale: Localizations.localeOf(context),
    );
  }

  void _showSetPin(BuildContext context, SettingsController settings) {
    _pinController.clear();
    _pinConfirmController.clear();
    String? error;
    showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final colors = AppColors(CupertinoTheme.brightnessOf(sheetContext));
          Future<void> save() async {
            final pin = _pinController.text.trim();
            final confirm = _pinConfirmController.text.trim();
            if (pin.length < 4 || pin.length > 8) {
              setSheetState(() => error = 'PIN должен содержать 4–8 цифр');
              return;
            }
            if (!RegExp(r'^\d+$').hasMatch(pin)) {
              setSheetState(() => error = 'PIN может содержать только цифры');
              return;
            }
            if (pin != confirm) {
              setSheetState(() => error = 'PIN-коды не совпадают');
              return;
            }
            await settings.setPin(pin);
            if (sheetContext.mounted) Navigator.of(sheetContext).pop();
          }

          return Container(
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius:  BorderRadius.vertical(
                top: Radius.circular(AppRadius.sheet),
              ),
            ),
            padding: EdgeInsets.only(
              top: AppSpacing.sm,
              bottom:
                  MediaQuery.of(sheetContext).padding.bottom + AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                 SheetHandle(),
                Padding(
                  padding:  EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Text(
                    'Установить PIN',
                    style: TextStyle(
                      fontSize: AppText.headline,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: colors.label,
                    ),
                  ),
                ),
                Padding(
                  padding:  EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: AppField(
                    controller: _pinController,
                    label: 'PIN',
                    hint: '4–8 цифр',
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    autofocus: true,
                  ),
                ),
                Padding(
                  padding:  EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  child: AppField(
                    controller: _pinConfirmController,
                    label: 'Повторите PIN',
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    onSubmitted: (_) => save(),
                  ),
                ),
                if (error != null)
                  Padding(
                    padding:  EdgeInsets.only(
                      top: AppSpacing.md,
                      left: AppSpacing.lg,
                      right: AppSpacing.lg,
                    ),
                    child: Text(
                      error!,
                      style: TextStyle(
                        fontSize: AppText.footnote,
                        color: colors.red,
                      ),
                    ),
                  ),
                Padding(
                  padding:  EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    0,
                  ),
                  child: PrimaryButton(label: AppLocalizations.of(context)!.commonSave, onPressed: save),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

String _aboutSubtitle(BuildContext context) {
  final info = context.watch<PackageInfo?>();
  if (info == null) return 'Задачи, время и деньги · local-first';
  return 'Задачи, время и деньги · версия ${info.version}';
}

bool _isChildRestricted(BuildContext context) {
  try {
    return !context.read<FinanceStore>().hasActiveAdult;
  } catch (_) {
    return false;
  }
}
