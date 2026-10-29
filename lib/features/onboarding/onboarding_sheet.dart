import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../state/settings_controller.dart';

void showMeAxisOnboarding(BuildContext context) {
  final settings = context.read<SettingsController>();
  if (settings.onboardingDone) return;

  final pageController = PageController();
  var step = 0;

  showCupertinoModalPopup<void>(
    context: context,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          final colors = context.colors;
          return Container(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 190,
                    child: PageView(
                      controller: pageController,
                      onPageChanged: (value) => setSheetState(() => step = value),
                      children: const [
                        _OnboardingPage(
                          title: '1. Задачи и фокус',
                          body:
                              'Канбан, таймер, сессии и привычки — всё для того, чтобы делать важное.',
                          icon: CupertinoIcons.checkmark_square,
                          color: Color(0xFF7A5CFF),
                        ),
                        _OnboardingPage(
                          title: '2. Деньги',
                          body:
                              'Счета, операции, бюджеты и регулярные платежи в одной понятной картине.',
                          icon: CupertinoIcons.creditcard,
                          color: Color(0xFF007AFF),
                        ),
                        _OnboardingPage(
                          title: '3. Задачи + деньги',
                          body:
                              'Привязывайте суммы к задачам, оплачивайте в один тап и следите за целями.',
                          icon: CupertinoIcons.link,
                          color: Color(0xFF34C759),
                        ),
                        _OnboardingPage(
                          title: '4. Всё под контролем',
                          body:
                              'Главная, Задачи, Финансы, Итоги и Ещё. Данные хранятся локально.',
                          icon: CupertinoIcons.compass,
                          color: Color(0xFFFF9500),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 4; i++)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: i == step
                                ? colors.accent
                                : colors.tertiaryLabel,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      if (step > 0)
                        Expanded(
                          child: SecondaryButton(
                            label: 'Назад',
                            onPressed: () => pageController.previousPage(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOut,
                            ),
                          ),
                        ),
                      if (step > 0) const SizedBox(width: 10),
                      Expanded(
                        child: PrimaryButton(
                          label: step == 3 ? 'Начать' : 'Далее',
                          icon: step == 3
                              ? CupertinoIcons.check_mark
                              : CupertinoIcons.chevron_right,
                          onPressed: () {
                            if (step == 3) {
                              settings.completeOnboarding();
                              Navigator.of(sheetContext).pop();
                            } else {
                              pageController.nextPage(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOut,
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.title,
    required this.body,
    required this.icon,
    required this.color,
  });

  final String title;
  final String body;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 40, color: color),
        const SizedBox(height: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: colors.label,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          body,
          style: TextStyle(
            fontSize: 15,
            height: 1.35,
            color: colors.secondaryLabel,
          ),
        ),
      ],
    );
  }
}
