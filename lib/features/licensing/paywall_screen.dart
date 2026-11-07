import 'package:flutter/cupertino.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';

import 'package:url_launcher/url_launcher.dart';

import '../../core/licensing/license_service.dart';
import 'license_screen.dart';

/// Upgrade screen: explains the free tier, Premium and activates a key.
class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key, required this.service, this.reason});
  static const String purchaseUrl = 'https://meaxis.app/buy';

  final LicenseService service;

  /// Optional context: what exactly the user hit ("Задачи", "Счета"…).
  final String? reason;

  static const _free = <(String, String)>[
    ('Задачи', 'до 20 активных, 1 проект'),
    ('Фокус', 'таймер, сессии, статистика'),
    ('Финансы', '2 счёта, операции без лимита'),
    ('Платежи и долги', '5 регулярных, 3 долга'),
    ('Цели', '1 финансовая цель'),
    ('Напоминания', 'до 5 напоминаний'),
    ('История', 'последние 30 дней'),
  ];

  static const _premium = <String>[
    'Неограниченные задачи, проекты и теги',
    'Канбан со всеми колонками и массовыми действиями',
    'Все пресеты таймера и свободный режим',
    'Неограниченные счета, платежи, долги и цели',
    'Вся история и годовые отчёты',
    'Синхронизация и бэкапы без ограничений',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isPremium = service.isPremium;

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Premium')),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF2F6BFF), Color(0xFF7A5CFF)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'MeAxis Premium',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFFFFFF),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isPremium
                        ? 'Лицензия активна — все ограничения сняты.'
                        : 'Снимите ограничения и работайте с полным набором '
                              'инструментов для задач, времени и денег.',
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: Color(0xE6FFFFFF),
                    ),
                  ),
                  if (reason != null && !isPremium) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x33FFFFFF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        reason!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFFFFFFF),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionLabel('Что входит в Premium'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in _premium)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            CupertinoIcons.checkmark_alt,
                            size: 16,
                            color: colors.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              line,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.35,
                                color: colors.label,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionLabel('Бесплатно навсегда'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final entry in _free)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text(
                              entry.$1,
                              style: TextStyle(
                                fontSize: 13,
                                color: colors.label,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 4,
                            child: Text(
                              entry.$2,
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.secondaryLabel,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    'Просмотр, экспорт и резервные копии доступны всегда.',
                    style: TextStyle(fontSize: 12, color: colors.tertiaryLabel),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (!isPremium) ...[
              Center(
                child: Text(
                  '3 900 ₽ · \$39',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: colors.label,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Center(
                child: Text(
                  'разово, без подписки — пожизненная лицензия',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colors.secondaryLabel,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                label: 'Купить Premium на сайте',
                icon: CupertinoIcons.cart,
                onPressed: () => launchUrl(
                  Uri.parse(PaywallScreen.purchaseUrl),
                  mode: LaunchMode.externalApplication,
                ),
              ),
              const SizedBox(height: 10),
              PrimaryButton(
                label: 'У меня уже есть ключ',
                icon: CupertinoIcons.lock_open,
                onPressed: () => Navigator.of(context).push(
                  CupertinoPageRoute(
                    builder: (_) => LicenseScreen(service: service),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _PriceHint(service: service),
            ] else ...[
              SecondaryButton(
                label: 'Управление лицензией',
                icon: CupertinoIcons.checkmark_seal,
                onPressed: () => Navigator.of(context).push(
                  CupertinoPageRoute(
                    builder: (_) => LicenseScreen(service: service),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PriceHint extends StatelessWidget {
  const _PriceHint({required this.service});

  final LicenseService service;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final state = service.state;
    final text = switch (state) {
      LicenseState.demo =>
        'Пробный период: осталось ${service.demoDaysLeft} дн. Всё открыто.',
      LicenseState.demoExpired =>
        'Пробный период закончился. Введите ключ, чтобы снять ограничения.',
      LicenseState.premiumExpired =>
        'Срок лицензии истёк — продлите её новым ключом.',
      LicenseState.premium => 'Лицензия активна.',
    };
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 12.5,
        height: 1.4,
        color: colors.secondaryLabel,
      ),
    );
  }
}
