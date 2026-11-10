import '../../l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/app_mode.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/member.dart';
import '../../state/finance_store.dart';
import '../../state/settings_controller.dart';

void showMeAxisOnboarding(BuildContext context) {
  final settings = context.read<SettingsController>();
  if (settings.onboardingDone) return;

  final pageController = PageController();
  var step = 0;
  var mode = AppMode.solo;
  var memberName = '';
  var memberIsChild = false;

 const infoPages = 4;
 const totalPages = infoPages + 2;

  showCupertinoModalPopup<void>(
    context: context,
    barrierColor: context.colors.background,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          final colors = context.colors;
          final store = context.read<FinanceStore>();

          Future<void> finish({required bool createMember}) async {
            await settings.setAppMode(mode);
            if (mode != AppMode.solo && createMember) {
              final trimmed = memberName.trim().isEmpty
                  ? (memberIsChild ? AppLocalizations.of(context)!.onboardingChildLabel : AppLocalizations.of(context)!.onboardingSelfLabel)
                  : memberName.trim();
              final existing = store.activeMembers
                  .where((m) => m.name.toLowerCase() == trimmed.toLowerCase())
                  .firstOrNull;
              if (existing != null) {
                await settings.setActiveMember(existing.id);
              } else {
                final now = DateTime.now();
                final member = Member(
                  id: newId(),
                  name: trimmed,
                  role: memberIsChild ? 'child' : 'adult',
                  createdAt: now,
                  updatedAt: now,
                );
                await store.addMember(member);
                await settings.setActiveMember(member.id);
              }
            } else {
              await settings.setActiveMember(null);
            }
            await settings.completeOnboarding();
            if (sheetContext.mounted) Navigator.of(sheetContext).pop();
          }

          Widget body;
          if (step < infoPages) {
            body = _infoPage(step, colors);
          } else if (step == infoPages) {
            body = _modeStep(
              context: context,
              mode: mode,
              colors: colors,
              onChanged: (value) => setSheetState(() => mode = value),
            );
          } else {
            body = _identityStep(
              context: context,
              colors: colors,
              nameController: null,
              memberName: memberName,
              isChild: memberIsChild,
              onName: (value) => setSheetState(() => memberName = value),
              onRole: (value) => setSheetState(() => memberIsChild = value),
            );
          }

          final isLast = step == totalPages - 1;

          return Container(
            padding:  EdgeInsets.fromLTRB(24, 24, 24, 32),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius:  BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: step < infoPages ? 190 : 300,
                    child: step < infoPages
                        ? PageView(
                            controller: pageController,
                            onPageChanged: (value) =>
                                setSheetState(() => step = value),
                            children:  [
                              _OnboardingPage(
                                title: AppLocalizations.of(context)!.onboardingTitle1,
                                body:
                                    AppLocalizations.of(context)!.onboardingBody1,
                                icon: CupertinoIcons.checkmark_square,
                                color: Color(0xFF7A5CFF),
                              ),
                              _OnboardingPage(
                                title: AppLocalizations.of(context)!.onboardingTitle2,
                                body:
                                    AppLocalizations.of(context)!.onboardingBody2,
                                icon: CupertinoIcons.creditcard,
                                color: Color(0xFF007AFF),
                              ),
                              _OnboardingPage(
                                title: AppLocalizations.of(context)!.onboardingTitle3,
                                body:
                                    AppLocalizations.of(context)!.onboardingBody3,
                                icon: CupertinoIcons.link,
                                color: Color(0xFF34C759),
                              ),
                              _OnboardingPage(
                                title: AppLocalizations.of(context)!.onboardingTitle4,
                                body:
                                    AppLocalizations.of(context)!.onboardingBody4,
                                icon: CupertinoIcons.compass,
                                color: Color(0xFFFF9500),
                              ),
                            ],
                          )
                        : SingleChildScrollView(child: body),
                  ),
                   SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < totalPages; i++)
                        Container(
                          width: 8,
                          height: 8,
                          margin:  EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: i == step
                                ? colors.accent
                                : colors.tertiaryLabel,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                   SizedBox(height: 20),
                  Row(
                    children: [
                      if (step > 0)
                        Expanded(
                          child: SecondaryButton(
                            label: AppLocalizations.of(context)!.commonPrev,
                            onPressed: () {
                              if (step < infoPages) {
                                pageController.previousPage(
                                  duration:  Duration(milliseconds: 220),
                                  curve: Curves.easeOut,
                                );
                              } else {
                                setSheetState(() => step -= 1);
                              }
                            },
                          ),
                        ),
                      if (step > 0)  SizedBox(width: 10),
                      Expanded(
                        child: PrimaryButton(
                          label: isLast ? AppLocalizations.of(context)!.onboardingStartButton : AppLocalizations.of(context)!.commonNext,
                          icon: isLast
                              ? CupertinoIcons.check_mark
                              : CupertinoIcons.chevron_right,
                          onPressed: () {
                            if (isLast) {
                              finish(createMember: true);
                            } else if (step == infoPages - 1) {
                              setSheetState(() => step = infoPages);
                            } else if (step == infoPages) {
                              if (mode == AppMode.solo) {
                                setSheetState(() => step = infoPages + 1);
                              } else {
                                setSheetState(() => step = infoPages + 1);
                              }
                            } else {
                              pageController.nextPage(
                                duration:  Duration(milliseconds: 220),
                                curve: Curves.easeOut,
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  if (step >= infoPages && mode != AppMode.solo) ...[
                     SizedBox(height: AppSpacing.sm),
                    Center(
                      child: CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => finish(createMember: false),
                        child: Text(
                          AppLocalizations.of(context)!.onboardingSetupLater,
                          style: TextStyle(
                            fontSize: AppText.caption,
                            color: colors.secondaryLabel,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _infoPage(int step, AppColors colors) {
  return  SizedBox.shrink();
}

Widget _modeStep({
  required BuildContext context,
  required AppMode mode,
  required AppColors colors,
  required ValueChanged<AppMode> onChanged,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(CupertinoIcons.person_2, size: 34, color: colors.accent),
       SizedBox(height: AppSpacing.sm),
      Text(
        AppLocalizations.of(context)!.onboardingModeQuestion,
        style: TextStyle(
          fontSize: AppText.title,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: colors.label,
        ),
      ),
       SizedBox(height: AppSpacing.xxs),
      Text(
        AppLocalizations.of(context)!.onboardingModeDescription,
        style: TextStyle(fontSize: AppText.caption, color: colors.secondaryLabel),
      ),
       SizedBox(height: AppSpacing.md),
      for (final value in AppMode.values)
        Padding(
          padding:  EdgeInsets.only(bottom: AppSpacing.sm),
          child: AppCard(
            onTap: () => onChanged(value),
            border: Border.all(
              color: value == mode ? colors.accent : colors.separator,
              width: value == mode ? 1.5 : 1,
            ),
            child: Row(
              children: [
                Icon(
                  value == mode
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.circle,
                  size: 20,
                  color: value == mode ? colors.accent : colors.tertiaryLabel,
                ),
                 SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        value.label(context),
                        style: TextStyle(
                          fontSize: AppText.body,
                          fontWeight: FontWeight.w600,
                          color: colors.label,
                        ),
                      ),
                      Text(
                        value.description(context),
                        style: TextStyle(
                          fontSize: AppText.caption,
                          color: colors.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

Widget _identityStep({
  required BuildContext context,
  required AppColors colors,
  required TextEditingController? nameController,
  required String memberName,
  required bool isChild,
  required ValueChanged<String> onName,
  required ValueChanged<bool> onRole,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(CupertinoIcons.person_crop_circle, size: 34, color: colors.accent),
       SizedBox(height: AppSpacing.sm),
      Text(
        AppLocalizations.of(context)!.onboardingIdentityQuestion,
        style: TextStyle(
          fontSize: AppText.title,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: colors.label,
        ),
      ),
       SizedBox(height: AppSpacing.xxs),
      Text(
        'Это нужно, чтобы «мои задачи» и «мои траты» работали, а личные '
        'деньги не смешивались с общими.',
        style: TextStyle(fontSize: AppText.caption, color: colors.secondaryLabel),
      ),
       SizedBox(height: AppSpacing.md),
      AppChipBar<String>(
        values:  ['adult', 'child'],
        selected: isChild ? 'child' : 'adult',
        labelOf: (value) => value == 'child' ? AppLocalizations.of(context)!.onboardingChildLabel : AppLocalizations.of(context)!.onboardingAdultLabel,
        onSelected: (value) => onRole(value == 'child'),
        padding: EdgeInsets.zero,
      ),
       SizedBox(height: AppSpacing.md),
      _NameField(initial: memberName, onChanged: onName),
    ],
  );
}

/// Простое поле имени без контроллера снаружи: онбординг — одна модалка,
/// и держать `TextEditingController` в `StatefulBuilder` неудобно.
class _NameField extends StatefulWidget {
  const _NameField({required this.initial, required this.onChanged});

  final String initial;
  final ValueChanged<String> onChanged;

  @override
  State<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<_NameField> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppField(
      controller: _controller,
      hint: AppLocalizations.of(context)!.nameFieldHintText,
      icon: CupertinoIcons.person,
      textInputAction: TextInputAction.done,
      onChanged: widget.onChanged,
    );
  }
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
         SizedBox(height: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: colors.label,
          ),
        ),
         SizedBox(height: 8),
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
