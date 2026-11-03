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
    final name = await _askText(
      title: 'Новое пространство',
      placeholder: 'Например, Семья',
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

  Future<String?> _askText({
    required String title,
    String placeholder = '',
    String confirmLabel = 'Сохранить',
  }) {
    final controller = TextEditingController();
    return showCupertinoDialog<String>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: controller,
            placeholder: placeholder,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(confirmLabel),
          ),
        ],
      ),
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
        trailing: _busy
            ? const CupertinoActivityIndicator(radius: 9)
            : CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _refreshSpaces,
                child: const Icon(CupertinoIcons.arrow_clockwise, size: 20),
              ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
          children: [
            if (_error != null) ...[
              _ErrorBanner(message: _error!),
              const SizedBox(height: 12),
            ],
            _statusCard(settings),
            const SizedBox(height: 20),
            const SectionLabel('Сервер'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CupertinoTextField(
                    controller: _serverController,
                    placeholder: SettingsController.defaultSyncServerUrl,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    prefix: Padding(
                      padding: const EdgeInsets.only(left: 10),
                      child: Icon(
                        CupertinoIcons.antenna_radiowaves_left_right,
                        size: 17,
                        color: colors.tertiaryLabel,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryButton(
                          label: 'Проверить',
                          icon: CupertinoIcons.wifi,
                          onPressed: _busy ? null : _checkServer,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SecondaryButton(
                          label: 'Сохранить',
                          icon: CupertinoIcons.checkmark,
                          onPressed: _busy ? null : _saveServer,
                        ),
                      ),
                    ],
                  ),
                  if (_serverStatus != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _serverStatus!,
                      style: TextStyle(
                        fontSize: 12,
                        color: _serverStatus == 'Сервер отвечает'
                            ? colors.green
                            : colors.orange,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'Сервер синхронизации работает в вашей сети. '
                    'Без него приложение остаётся полностью локальным.',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.35,
                      color: colors.tertiaryLabel,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (!_signedIn) ...[
              const SectionLabel('Аккаунт'),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CupertinoTextField(
                      controller: _emailController,
                      placeholder: 'E-mail',
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      textCapitalization: TextCapitalization.none,
                      prefix: Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Icon(
                          CupertinoIcons.mail,
                          size: 17,
                          color: colors.tertiaryLabel,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    CupertinoTextField(
                      controller: _passwordController,
                      placeholder: 'Пароль',
                      obscureText: _obscurePassword,
                      autocorrect: false,
                      prefix: Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Icon(
                          CupertinoIcons.lock,
                          size: 17,
                          color: colors.tertiaryLabel,
                        ),
                      ),
                      suffix: CupertinoButton(
                        padding: const EdgeInsets.only(right: 10),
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
                    const SizedBox(height: 14),
                    PrimaryButton(
                      label: 'Войти',
                      icon: CupertinoIcons.arrow_right_to_line,
                      enabled: !_busy,
                      onPressed: () => _signIn(createAccount: false),
                    ),
                    const SizedBox(height: 8),
                    SecondaryButton(
                      label: 'Создать аккаунт',
                      icon: CupertinoIcons.person_add,
                      onPressed: _busy
                          ? null
                          : () => _signIn(createAccount: true),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Аккаунт нужен только для синхронизации между '
                      'устройствами. Пароль хранится на вашем сервере в виде '
                      'PBKDF2-хэша.',
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        color: colors.tertiaryLabel,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              const SectionLabel('Аккаунт'),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      settings.syncEmail ?? 'Аккаунт подключён',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: colors.label,
                      ),
                    ),
                    if ((settings.syncName ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          settings.syncName!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: colors.secondaryLabel,
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: SecondaryButton(
                            label: 'Синхронизировать',
                            icon: CupertinoIcons.arrow_2_circlepath,
                            onPressed: _busy ? null : () => _syncNow(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SecondaryButton(
                            label: 'Выйти',
                            icon: CupertinoIcons.square_arrow_right,
                            onPressed: _busy ? null : _signOut,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionLabel('Пространства'),
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    if (_spacesLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: CupertinoActivityIndicator(),
                      )
                    else if (_spaces.isEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        child: Text(
                          'Пока нет пространств. Создайте своё или '
                          'присоединитесь по коду приглашения.',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            color: colors.secondaryLabel,
                          ),
                        ),
                      )
                    else
                      for (final space in _spaces)
                        _SpaceTile(
                          space: space,
                          selected: space.id == activeSpaceId,
                          onTap: _busy ? null : () => _selectSpace(space),
                          onLeave: _busy ? null : () => _leaveSpace(space),
                        ),
                    Hairline(indent: 14),
                    _ActionTile(
                      icon: CupertinoIcons.add_circled,
                      title: 'Создать пространство',
                      subtitle: 'Например, для семьи',
                      onTap: _busy ? null : _createSpace,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Присоединиться по коду',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colors.label,
                      ),
                    ),
                    const SizedBox(height: 8),
                    CupertinoTextField(
                      controller: _inviteController,
                      placeholder: 'Например, RMJANAAC',
                      autocorrect: false,
                      textCapitalization: TextCapitalization.characters,
                      prefix: Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Icon(
                          CupertinoIcons.ticket,
                          size: 17,
                          color: colors.tertiaryLabel,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SecondaryButton(
                      label: 'Присоединиться',
                      icon: CupertinoIcons.person_2,
                      onPressed: _busy ? null : _joinSpace,
                    ),
                  ],
                ),
              ),
              if (_stats != null) ...[
                const SizedBox(height: 20),
                const SectionLabel('Данные на сервере'),
                AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: _StatValue(
                          label: 'Записей',
                          value: '${_stats!['records'] ?? 0}',
                        ),
                      ),
                      Expanded(
                        child: _StatValue(
                          label: 'Удалённых',
                          value: '${_stats!['tombstones'] ?? 0}',
                        ),
                      ),
                      Expanded(
                        child: _StatValue(
                          label: 'Версия',
                          value: '${_stats!['seq'] ?? 0}',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: 20),
            const SectionLabel('Другие сервисы'),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: _ActionTile(
                icon: CupertinoIcons.cloud,
                title: 'Яндекс Диск',
                subtitle: 'В разработке',
                enabled: false,
                last: true,
              ),
            ),
          ],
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
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  signedIn
                      ? 'Аккаунт подключён'
                      : 'Синхронизация выключена',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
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
          const SizedBox(height: 6),
          Text(
            signedIn
                ? (activeSpace == null
                      ? 'Пространство не выбрано'
                      : 'Пространство: $activeSpace')
                : 'Данные хранятся только на устройстве. Подключите сервер, '
                      'чтобы видеть их на других устройствах.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: colors.secondaryLabel,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.tint(colors.red, 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(CupertinoIcons.exclamationmark_circle, size: 16, color: colors.red),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 12.5, height: 1.35, color: colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpaceTile extends StatelessWidget {
  const _SpaceTile({
    required this.space,
    required this.selected,
    this.onTap,
    this.onLeave,
  });

  final SyncSpace space;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLeave;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CupertinoButton(
      padding: EdgeInsets.zero,
      pressedOpacity: 0.65,
      onPressed: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        child: Row(
          children: [
            Icon(
              selected
                  ? CupertinoIcons.checkmark_circle_fill
                  : CupertinoIcons.circle,
              size: 19,
              color: selected ? colors.accent : colors.tertiaryLabel,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    space.name,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: colors.label,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    space.hasInvite
                        ? 'Код: ${space.inviteCode} · участников: ${space.members}'
                        : 'Участников: ${space.members}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colors.secondaryLabel,
                    ),
                  ),
                ],
              ),
            ),
            if (space.hasInvite)
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                onPressed: () => _copyCode(context),
                child: Icon(
                  CupertinoIcons.doc_on_doc,
                  size: 17,
                  color: colors.accent,
                ),
              ),
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              onPressed: onLeave,
              child: Icon(
                CupertinoIcons.square_arrow_right,
                size: 17,
                color: colors.secondaryLabel,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copyCode(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: space.inviteCode));
    if (!context.mounted) return;
    await showAppAlert(
      context,
      title: 'Код скопирован',
      message: 'Отправьте его тому, кто должен присоединиться: '
          '${space.inviteCode}',
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.enabled = true,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool enabled;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final active = enabled && onTap != null;
    return Column(
      children: [
        CupertinoButton(
          padding: EdgeInsets.zero,
          pressedOpacity: 0.65,
          onPressed: active ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: active ? colors.accent : colors.tertiaryLabel,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: active ? colors.label : colors.secondaryLabel,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colors.tertiaryLabel,
                        ),
                      ),
                    ],
                  ),
                ),
                if (active)
                  Icon(
                    CupertinoIcons.chevron_forward,
                    size: 15,
                    color: colors.tertiaryLabel,
                  ),
              ],
            ),
          ),
        ),
        if (!last)
          Padding(
            padding: const EdgeInsets.only(left: 44),
            child: Container(height: 0.5, color: colors.separator),
          ),
      ],
    );
  }
}

class _StatValue extends StatelessWidget {
  const _StatValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: colors.label,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: colors.secondaryLabel),
        ),
      ],
    );
  }
}
