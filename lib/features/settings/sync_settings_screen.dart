import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/sync_service.dart';
import '../../core/sync_transport.dart';
import '../../state/settings_controller.dart';

/// Account, server and space management for the self-hosted sync backend.
///
/// The screen owns no sync logic: everything goes through [SyncService] and
/// [SyncSpaceTransport] so a different backend can reuse the same UI.
class SyncSettingsScreen extends StatefulWidget {
  const SyncSettingsScreen({super.key});

  @override
  State<SyncSettingsScreen> createState() => _SyncSettingsScreenState();
}

class _SyncSettingsScreenState extends State<SyncSettingsScreen> {
  final TextEditingController _serverController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _inviteController = TextEditingController();

  List<SyncSpace> _spaces = const <SyncSpace>[];
  Map<String, dynamic>? _stats;
  String? _serverStatus;
  String? _error;
  bool _busy = false;
  bool _spacesLoading = false;
  bool _obscurePassword = true;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final settings = context.read<SettingsController>();
    _serverController.text = settings.syncServerUrl;
    _emailController.text = settings.syncEmail ?? '';
    if (settings.hasSyncAccount) {
      _refreshSpaces();
    }
  }

  @override
  void dispose() {
    _serverController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _inviteController.dispose();
    super.dispose();
  }

  SyncService get _service => context.read<SyncService>();

  SyncSpaceTransport? get _spaceApi => _service.spaces;

  bool get _signedIn => context.read<SettingsController>().hasSyncAccount;

  void _setBusy(bool value) {
    if (!mounted) return;
    setState(() {
      _busy = value;
      if (value) _error = null;
    });
  }

  Future<void> _showError(String message) async {
    if (!mounted) return;
    setState(() => _error = message);
  }

  Future<void> _saveServer() async {
    final settings = context.read<SettingsController>();
    await settings.setSyncServerUrl(_serverController.text);
    if (!mounted) return;
    setState(() => _serverStatus = null);
    await showAppAlert(
      context,
      title: 'Сервер сохранён',
      message: settings.syncServerUrl,
    );
  }

  Future<void> _checkServer() async {
    final probe = _service.probe;
    if (probe == null) {
      await _showError('Текущий backend не поддерживает проверку сервера');
      return;
    }
    _setBusy(true);
    setState(() => _serverStatus = null);
    try {
      await probe.ping();
      if (!mounted) return;
      setState(() => _serverStatus = 'Сервер отвечает');
    } catch (error) {
      if (!mounted) return;
      setState(() => _serverStatus = 'Нет ответа: $error');
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _signIn({required bool createAccount}) async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      await _showError('Введите e-mail и пароль');
      return;
    }
    if (createAccount && password.length < 6) {
      await _showError('Пароль должен быть не короче 6 символов');
      return;
    }
    _setBusy(true);
    try {
      if (createAccount) {
        await _service.signUp(email: email, password: password);
      } else {
        await _service.signIn(email: email, password: password);
      }
      await _service.refreshStatus();
      _passwordController.clear();
      if (!mounted) return;
      setState(() {});
      await _refreshSpaces();
      await _syncNow(silent: true);
    } catch (error) {
      await _showError(error.toString());
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _signOut() async {
    final ok = await showAppConfirm(
      context,
      title: 'Выйти из аккаунта?',
      message:
          'Данные останутся на устройстве. Синхронизация остановится до '
          'следующего входа.',
      confirmLabel: 'Выйти',
      destructive: true,
    );
    if (!ok) return;
    _setBusy(true);
    try {
      await _service.signOut();
      await _service.refreshStatus();
      if (!mounted) return;
      setState(() {
        _spaces = const <SyncSpace>[];
        _stats = null;
        _serverStatus = null;
      });
    } catch (error) {
      await _showError(error.toString());
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _refreshSpaces() async {
    final api = _spaceApi;
    if (api == null) return;
    if (!_signedIn) {
      if (mounted) setState(() => _spaces = const <SyncSpace>[]);
      return;
    }
    setState(() => _spacesLoading = true);
    try {
      final spaces = await api.listSpaces();
      Map<String, dynamic>? stats;
      final activeId = context.read<SettingsController>().syncSpaceId;
      if (activeId != null) {
        try {
          stats = await api.spaceStats();
        } catch (_) {
          // Stats are decorative: never block the screen on them.
        }
      }
      if (!mounted) return;
      setState(() {
        _spaces = spaces;
        _stats = stats;
      });
    } catch (error) {
      await _showError(error.toString());
    } finally {
      if (mounted) setState(() => _spacesLoading = false);
    }
  }

  Future<void> _createSpace() async {
    final api = _spaceApi;
    if (api == null) return;
    final name = await showAppTextInput(
      context,
      title: 'Новое пространство',
      hint: 'Например, Семья',
      confirmLabel: 'Создать',
    );
    if (name == null || name.trim().isEmpty) return;
    _setBusy(true);
    try {
      await api.createSpace(name.trim());
      await _service.refreshStatus();
      await _refreshSpaces();
    } catch (error) {
      await _showError(error.toString());
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _joinSpace() async {
    final api = _spaceApi;
    if (api == null) return;
    final code = _inviteController.text.trim();
    if (code.isEmpty) {
      await _showError('Введите код приглашения');
      return;
    }
    _setBusy(true);
    try {
      await api.joinSpace(code);
      _inviteController.clear();
      await _service.refreshStatus();
      await _refreshSpaces();
      if (!mounted) return;
      await showAppAlert(
        context,
        title: 'Готово',
        message: 'Вы присоединились к пространству',
      );
    } catch (error) {
      await _showError(error.toString());
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _selectSpace(SyncSpace space) async {
    final api = _spaceApi;
    if (api == null) return;
    final settings = context.read<SettingsController>();
    if (settings.syncSpaceId == space.id) return;
    final ok = await showAppConfirm(
      context,
      title: 'Переключиться на «${space.name}»?',
      message:
          'Курсор синхронизации сбросится: данные этого пространства '
          'загрузятся заново и объединятся с локальными.',
      confirmLabel: 'Переключить',
    );
    if (!ok) return;
    _setBusy(true);
    try {
      await api.selectSpace(space.id);
      await _refreshSpaces();
      await _syncNow(silent: true);
    } catch (error) {
      await _showError(error.toString());
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _leaveSpace(SyncSpace space) async {
    final api = _spaceApi;
    if (api == null) return;
    final ok = await showAppConfirm(
      context,
      title: 'Покинуть «${space.name}»?',
      message:
          'Локальные данные останутся, но изменения перестанут '
          'синхронизироваться с этим пространством.',
      confirmLabel: 'Покинуть',
      destructive: true,
    );
    if (!ok) return;
    _setBusy(true);
    try {
      await api.leaveSpace(space.id);
      await _service.refreshStatus();
      await _refreshSpaces();
    } catch (error) {
      await _showError(error.toString());
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _syncNow({bool silent = false}) async {
    if (!silent) _setBusy(true);
    try {
      final result = await _service.syncNow();
      if (!mounted) return;
      if (!silent) {
        await showAppAlert(
          context,
          title: result.success ? 'Синхронизация завершена' : 'Не удалось',
          message: result.success
              ? 'Отправлено строк: ${result.pushed}\n'
                    'Получено строк: ${result.pulled}'
              : (result.error ?? 'Неизвестная ошибка'),
        );
      }
      if (result.success) await _refreshSpaces();
    } finally {
      if (!silent) _setBusy(false);
    }
  }

  Future<void> _copyCode(SyncSpace space) async {
    await Clipboard.setData(ClipboardData(text: space.inviteCode));
    if (!mounted) return;
    await showAppAlert(
      context,
      title: 'Код скопирован',
      message:
          'Отправьте его тому, кто должен присоединиться: ${space.inviteCode}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final settings = context.watch<SettingsController>();
    final activeSpaceId = settings.syncSpaceId;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Синхронизация'),
        backgroundColor: colors.bar,
        border: null,
        trailing: _busy
            ? const CupertinoActivityIndicator(radius: 9)
            : CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _refreshSpaces,
                child: const Icon(CupertinoIcons.arrow_clockwise, size: 20),
              ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: AppSpacing.page,
              children: [
                if (_error != null) ...[
                  AppErrorBanner(message: _error!),
                  const SizedBox(height: AppSpacing.md),
                ],
                _statusCard(settings),
                if (settings.hasSyncAccount) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    radius: AppRadius.card,
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.exclamationmark_triangle,
                          size: 16,
                          color: colors.orange,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Синхронизация — экспериментальная функция. '
                            'Целостность данных не гарантирована, '
                            'делайте регулярные бэкапы.',
                            style: TextStyle(
                              fontSize: AppText.footnote,
                              height: 1.35,
                              color: colors.secondaryLabel,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppSection(
                  title: 'Сервер',
                  footer:
                      'Сервер синхронизации работает в вашей сети. Без него '
                      'приложение остаётся полностью локальным.',
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: AppField(
                        controller: _serverController,
                        hint: SettingsController.defaultSyncServerUrl,
                        icon: CupertinoIcons.antenna_radiowaves_left_right,
                        keyboardType: TextInputType.url,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        0,
                        AppSpacing.md,
                        AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: SecondaryButton(
                              label: 'Проверить',
                              icon: CupertinoIcons.wifi,
                              onPressed: _busy ? null : _checkServer,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm + 2),
                          Expanded(
                            child: SecondaryButton(
                              label: 'Сохранить',
                              icon: CupertinoIcons.checkmark,
                              onPressed: _busy ? null : _saveServer,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_serverStatus != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          0,
                          AppSpacing.md,
                          AppSpacing.md,
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Pill(
                            _serverStatus!,
                            icon: _serverStatus == 'Сервер отвечает'
                                ? CupertinoIcons.checkmark_alt
                                : CupertinoIcons.exclamationmark_triangle,
                            color: _serverStatus == 'Сервер отвечает'
                                ? colors.green
                                : colors.orange,
                          ),
                        ),
                      ),
                  ],
                ),
                if (!_signedIn)
                  AppSection(
                    title: 'Аккаунт',
                    footer:
                        'Аккаунт нужен только для синхронизации между '
                        'устройствами. Пароль хранится на вашем сервере в виде '
                        'PBKDF2-хэша.',
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: AppField(
                          controller: _emailController,
                          hint: 'E-mail',
                          icon: CupertinoIcons.mail,
                          keyboardType: TextInputType.emailAddress,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: AppField(
                          controller: _passwordController,
                          hint: 'Пароль',
                          icon: CupertinoIcons.lock,
                          obscureText: _obscurePassword,
                          suffix: CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            child: Icon(
                              _obscurePassword
                                  ? CupertinoIcons.eye
                                  : CupertinoIcons.eye_slash,
                              size: 17,
                              color: colors.tertiaryLabel,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          AppSpacing.sm,
                        ),
                        child: Column(
                          children: [
                            PrimaryButton(
                              label: 'Войти',
                              icon: CupertinoIcons.arrow_right_to_line,
                              enabled: !_busy,
                              onPressed: () => _signIn(createAccount: false),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            SecondaryButton(
                              label: 'Создать аккаунт',
                              icon: CupertinoIcons.person_add,
                              onPressed: _busy
                                  ? null
                                  : () => _signIn(createAccount: true),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                else ...[
                  AppSection(
                    title: 'Аккаунт',
                    children: [
                      AppListTile(
                        title: settings.syncEmail ?? 'Аккаунт подключён',
                        subtitle: (settings.syncName ?? '').isEmpty
                            ? 'Синхронизация включена'
                            : settings.syncName,
                        icon: CupertinoIcons.person_crop_circle_fill,
                        iconColor: colors.green,
                        showChevron: false,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: SecondaryButton(
                                label: 'Синхронизировать',
                                icon: CupertinoIcons.arrow_2_circlepath,
                                onPressed: _busy ? null : () => _syncNow(),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm + 2),
                            Expanded(
                              child: SecondaryButton(
                                label: 'Выйти',
                                icon: CupertinoIcons.square_arrow_right,
                                onPressed: _busy ? null : _signOut,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  AppSection(
                    title: 'Пространства',
                    children: [
                      if (_spacesLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: AppSpacing.lg,
                          ),
                          child: CupertinoActivityIndicator(),
                        )
                      else if (_spaces.isEmpty)
                        const AppListTile(
                          title: 'Пока нет пространств',
                          subtitle: 'Создайте своё или присоединитесь по коду',
                          showChevron: false,
                        )
                      else
                        for (final space in _spaces)
                          AppListTile(
                            title: space.name,
                            subtitle: space.hasInvite
                                ? 'Код: ${space.inviteCode} · '
                                      'участников: ${space.members}'
                                : 'Участников: ${space.members}',
                            leading: Icon(
                              space.id == activeSpaceId
                                  ? CupertinoIcons.checkmark_circle_fill
                                  : CupertinoIcons.circle,
                              size: 19,
                              color: space.id == activeSpaceId
                                  ? colors.accent
                                  : colors.tertiaryLabel,
                            ),
                            showChevron: false,
                            onTap: _busy ? null : () => _selectSpace(space),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (space.hasInvite)
                                  CupertinoButton(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                    ),
                                    minimumSize: const Size(0, 32),
                                    onPressed: _busy
                                        ? null
                                        : () => _copyCode(space),
                                    child: Icon(
                                      CupertinoIcons.doc_on_doc,
                                      size: 17,
                                      color: colors.accent,
                                    ),
                                  ),
                                CupertinoButton(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                  ),
                                  minimumSize: const Size(0, 32),
                                  onPressed: _busy
                                      ? null
                                      : () => _leaveSpace(space),
                                  child: Icon(
                                    CupertinoIcons.square_arrow_right,
                                    size: 17,
                                    color: colors.secondaryLabel,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      AppListTile(
                        title: 'Создать пространство',
                        subtitle: 'Например, для семьи',
                        icon: CupertinoIcons.add_circled,
                        onTap: _busy ? null : _createSpace,
                      ),
                    ],
                  ),
                  AppSection(
                    title: 'Код приглашения',
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: AppField(
                          controller: _inviteController,
                          hint: 'Например, RMJANAAC',
                          icon: CupertinoIcons.ticket,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          0,
                          AppSpacing.md,
                          AppSpacing.sm,
                        ),
                        child: SecondaryButton(
                          label: 'Присоединиться',
                          icon: CupertinoIcons.person_2,
                          onPressed: _busy ? null : _joinSpace,
                        ),
                      ),
                    ],
                  ),
                  if (_stats != null)
                    AppSection(
                      title: 'Данные на сервере',
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.md,
                          ),
                          child: AppStatRow(
                            items: [
                              AppStat(
                                label: 'Записей',
                                value: '${_stats!['records'] ?? 0}',
                              ),
                              AppStat(
                                label: 'Удалённых',
                                value: '${_stats!['tombstones'] ?? 0}',
                              ),
                              AppStat(
                                label: 'Версия',
                                value: '${_stats!['seq'] ?? 0}',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
                AppSection(
                  title: 'Другие сервисы',
                  margin: EdgeInsets.zero,
                  children: const [
                    AppListTile(
                      title: 'Яндекс Диск',
                      subtitle: 'В разработке',
                      icon: CupertinoIcons.cloud,
                      showChevron: false,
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

  Widget _statusCard(SettingsController settings) {
    final colors = context.colors;
    final signedIn = settings.hasSyncAccount;
    final spaceId = settings.syncSpaceId;
    final activeSpace = _spaces
        .where((space) => space.id == spaceId)
        .map((space) => space.name)
        .firstOrNull;

    return AppCard(
      radius: AppRadius.cardLarge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                signedIn
                    ? CupertinoIcons.checkmark_shield_fill
                    : CupertinoIcons.shield_lefthalf_fill,
                size: 18,
                color: signedIn ? colors.green : colors.secondaryLabel,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  signedIn ? 'Аккаунт подключён' : 'Синхронизация выключена',
                  style: TextStyle(
                    fontSize: AppText.headline,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    color: colors.label,
                  ),
                ),
              ),
              Pill(
                signedIn ? 'Вкл' : 'Выкл',
                color: signedIn ? colors.green : colors.secondaryLabel,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            signedIn
                ? (activeSpace == null
                      ? 'Пространство не выбрано'
                      : 'Пространство: $activeSpace')
                : 'Данные хранятся только на устройстве. Подключите сервер, '
                      'чтобы видеть их на других устройствах.',
            style: TextStyle(
              fontSize: AppText.footnote,
              height: 1.35,
              color: colors.secondaryLabel,
            ),
          ),
        ],
      ),
    );
  }
}
