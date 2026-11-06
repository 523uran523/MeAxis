import io

path = 'lib/features/settings/sync_settings_screen.dart'
lines = io.open(path, encoding='utf-8').read().split('\n')

# Keep everything up to the end of _syncNow (1-based line 318).
head = '\n'.join(lines[:318]).rstrip() + '\n'

tail = r'''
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
'''

io.open(path, 'w', encoding='utf-8', newline='\n').write(head + tail)
print('ok')
