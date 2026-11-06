import io

PATH = 'lib/features/settings/settings_screen.dart'
src = io.open(PATH, encoding='utf-8').read()


def cut(start_marker, end_marker, replacement):
    global src
    start = src.index(start_marker)
    end = src.index(end_marker, start) + len(end_marker)
    src = src[:start] + replacement + src[end:]


# 1. Family passphrase -> shared text sheet.
cut(
    "    final controller = TextEditingController(\n"
    "      text: settings.familyPassphrase ?? '',\n"
    "    );\n"
    "    final result = await showCupertinoDialog<String?>(",
    "    controller.dispose();\n"
    "    if (result != null) await settings.setFamilyPassphrase(result);\n",
    """    final result = await showAppTextInput(
      context,
      title: 'Парольная фраза',
      initial: settings.familyPassphrase ?? '',
      hint: 'Фраза для шифрования',
      obscureText: true,
      confirmLabel: 'Сохранить',
    );
    if (result != null) await settings.setFamilyPassphrase(result);
""",
)

# 2. Exchange rates -> styled sheet with AppField.
cut(
    "    await showCupertinoModalPopup<void>(\n"
    "      context: context,\n"
    "      barrierColor: context.colors.background,\n"
    "      builder: (ctx) => StatefulBuilder(",
    "    usdController.dispose();\n    eurController.dispose();\n  }\n",
    """    await showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final colors = AppColors(CupertinoTheme.brightnessOf(ctx));
          return Container(
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: const BorderRadius.vertical(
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
                const SheetHandle(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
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
                  padding: const EdgeInsets.symmetric(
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
                              title: ok ? 'Готово' : 'Ошибка',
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
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  child: AppField(
                    controller: usdController,
                    label: 'Курс USD',
                    hint: 'Сколько рублей за 1 USD',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (value) {
                      final rate = double.tryParse(value.replaceAll(',', '.'));
                      if (rate != null) settings.setExchangeRate('USD', rate);
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  child: AppField(
                    controller: eurController,
                    label: 'Курс EUR',
                    hint: 'Сколько рублей за 1 EUR',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (value) {
                      final rate = double.tryParse(value.replaceAll(',', '.'));
                      if (rate != null) settings.setExchangeRate('EUR', rate);
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    0,
                  ),
                  child: PrimaryButton(
                    label: 'Готово',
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
""",
)

# 3. Theme mode.
cut(
    "  Future<void> _pickThemeMode(",
    "    if (result != null) await settings.setThemeMode(result);\n  }\n",
    """  Future<void> _pickThemeMode(
    BuildContext context,
    SettingsController settings,
  ) async {
    final result = await showAppActionSheet<AppThemeMode>(
      context,
      title: 'Тема',
      options: AppThemeMode.values,
      labelOf: (mode) => mode.label,
      selected: settings.themeMode,
    );
    if (result != null) await settings.setThemeMode(result);
  }
""",
)

# 4. Interface mode.
cut(
    "  Future<void> _pickInterfaceMode(",
    "    if (result != null) await settings.setInterfaceMode(result);\n  }\n",
    """  Future<void> _pickInterfaceMode(
    BuildContext context,
    SettingsController settings,
  ) async {
    final result = await showAppActionSheet<AppInterfaceMode>(
      context,
      title: 'Интерфейс',
      options: AppInterfaceMode.values,
      labelOf: (mode) => mode.label,
      selected: settings.interfaceMode,
    );
    if (result != null) await settings.setInterfaceMode(result);
  }
""",
)

# 5. Drop the unused group picker.
cut(
    "  Future<void> _pickGeneralGroup() async {",
    "    if (result != null && mounted) setState(() => _generalGroup = result);\n  }\n\n",
    "",
)

# 6. Category rule: keyword + category.
cut(
    "    final keywordController = TextEditingController();\n"
    "    final keyword = await showCupertinoDialog<String>(",
    "    keywordController.dispose();\n    if (keyword == null || keyword.isEmpty) return;\n",
    """    final keyword = await showAppTextInput(
      context,
      title: 'Ключевое слово',
      hint: 'Например, пятёрочка',
      confirmLabel: 'Далее',
    );
    if (keyword == null || keyword.isEmpty) return;
""",
)

cut(
    "    final category = await showCupertinoModalPopup<Category>(\n"
    "      context: context,\n"
    "      barrierColor: context.colors.background,\n"
    "      builder: (ctx) => CupertinoActionSheet(",
    "    );\n    if (category == null) return;\n",
    """    final category = await showAppActionSheet<Category>(
      context,
      title: 'Категория',
      options: store.categoriesByType(CategoryType.expense),
      labelOf: (c) => c.name,
    );
    if (category == null) return;
""",
)

# 7. Default currency.
cut(
    "  Future<void> _pickCurrency(",
    "    if (result != null) await settings.setDefaultCurrency(result);\n  }\n",
    """  Future<void> _pickCurrency(
    BuildContext context,
    SettingsController settings,
  ) async {
    final result = await showAppActionSheet<String>(
      context,
      title: 'Валюта',
      options: const ['RUB', 'USD', 'EUR'],
      labelOf: (code) => code,
      selected: settings.defaultCurrency,
    );
    if (result != null) await settings.setDefaultCurrency(result);
  }
""",
)

# 8. Reminder time.
cut(
    "  Future<void> _pickReminderTime(",
    "    );\n  }\n\n  void _showSetPin(",
    """  Future<void> _pickReminderTime(
    BuildContext context,
    SettingsController settings,
  ) async {
    final picked = await showAppDatePicker(
      context,
      initial: DateTime(2020, 1, 1, settings.reminderHour, settings.reminderMinute),
      title: 'Напоминание',
      mode: CupertinoDatePickerMode.time,
    );
    if (picked == null) return;
    await settings.setReminder(
      true,
      hour: picked.hour,
      minute: picked.minute,
    );
    await ReminderService.scheduleDaily(picked.hour, picked.minute);
  }

  void _showSetPin(""",
)

# 9. PIN dialog -> bottom sheet with two fields.
cut(
    "  void _showSetPin(BuildContext context, SettingsController settings) {",
    "          ],\n        ),\n      ),\n    );\n  }\n}\n",
    """  void _showSetPin(BuildContext context, SettingsController settings) {
    _pinController.clear();
    _pinConfirmController.clear();
    String? error;
    showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final colors = AppColors(
            CupertinoTheme.brightnessOf(sheetContext),
          );
          Future<void> save() async {
            final pin = _pinController.text.trim();
            final confirm = _pinConfirmController.text.trim();
            if (pin.length < 4 || pin.length > 8) {
              setSheetState(() => error = 'PIN должен содержать 4–8 цифр');
              return;
            }
            if (!RegExp(r'^\\d+$').hasMatch(pin)) {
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
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.sheet),
              ),
            ),
            padding: EdgeInsets.only(
              top: AppSpacing.sm,
              bottom: MediaQuery.of(sheetContext).padding.bottom + AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SheetHandle(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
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
                  padding: const EdgeInsets.symmetric(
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
                  padding: const EdgeInsets.fromLTRB(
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
                    padding: const EdgeInsets.only(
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
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    0,
                  ),
                  child: PrimaryButton(label: 'Сохранить', onPressed: save),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
""",
)

# 10. Remove the now unused badge widget.
cut("class _StatusBadge extends StatelessWidget {", "\n  }\n}\n\n", "")

io.open(PATH, 'w', encoding='utf-8', newline='\n').write(src)
print('ok')
