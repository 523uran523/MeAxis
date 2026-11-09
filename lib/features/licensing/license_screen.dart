import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/licensing/license_payload.dart';
import '../../core/licensing/license_service.dart';
import '../../l10n/app_localizations.dart';

/// Activation and license-management screen.
///
/// In [gate] mode it is shown instead of the app shell once the demo ends.
class LicenseScreen extends StatefulWidget {
  const LicenseScreen({super.key, required this.service, this.gate = false});

  final LicenseService service;
  final bool gate;

  @override
  State<LicenseScreen> createState() => _LicenseScreenState();
}

class _LicenseScreenState extends State<LicenseScreen> {
  final TextEditingController _keyController = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _activate() async {
    if (_busy) return;
    setState(() => _busy = true);
    final result = await widget.service.activate(_keyController.text);
    if (!mounted) return;
    setState(() => _busy = false);

    if (result.success) {
      _keyController.clear();
      await showAppAlert(
        context,
        title: AppLocalizations.of(context)!.licPremiumActivated,
        message: AppLocalizations.of(context)!.licThanksAllOpen,
      );
    } else {
      await showAppAlert(
        context,
        title: AppLocalizations.of(context)!.licActivationFailed,
        message: result.error,
      );
    }
  }

  Future<void> _deactivate() async {
    final confirmed = await showAppConfirm(
      context,
      title: AppLocalizations.of(context)!.licDeleteQ,
      message: AppLocalizations.of(context)!.licDeleteDesc,
      confirmLabel: AppLocalizations.of(context)!.licDelete,
      destructive: true,
    );
    if (!confirmed) return;
    await widget.service.deactivate();
  }

  void _showHowToGetKey() {
    showAppAlert(
      context,
      title: AppLocalizations.of(context)!.licHowToGet,
      message: AppLocalizations.of(context)!.licHowToGetDesc,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.service,
      builder: (context, _) {
        final colors = context.colors;
        final content = SafeArea(
          top: false,
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg + 4,
                  AppSpacing.xxl,
                  AppSpacing.lg + 4,
                  AppSpacing.xxxl + 8,
                ),
                children: [
                  if (widget.gate) ...[
                    const _Logo(),
                    const SizedBox(height: AppSpacing.lg + 2),
                    Text(
                      'MeAxis',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppText.largeTitle,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: colors.label,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      AppLocalizations.of(context)!.licTasksTimeMoney,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppText.body,
                        color: colors.secondaryLabel,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl + 4),
                  ],
                  _StatusCard(service: widget.service),
                  const SizedBox(height: AppSpacing.xl),
                  AppSection(
                    title: AppLocalizations.of(context)!.licKeyLabel,
                    footer:
                        'Ключ проверяется офлайн по подписи Ed25519. Данные '
                        'устройства никуда не отправляются.',
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: AppField(
                          controller: _keyController,
                          hint: 'MEAXIS1.…',
                          maxLines: 3,
                          keyboardType: TextInputType.multiline,
                          semanticLabel: AppLocalizations.of(context)!.licKeyLabel,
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
                              label: _busy ? AppLocalizations.of(context)!.licChecking : AppLocalizations.of(context)!.licActivate,
                              icon: CupertinoIcons.checkmark_seal,
                              enabled: !_busy,
                              onPressed: _busy ? null : _activate,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            SecondaryButton(
                              label: AppLocalizations.of(context)!.licHowToGetQ,
                              icon: CupertinoIcons.question_circle,
                              onPressed: _showHowToGetKey,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (widget.service.isPremium && !widget.gate)
                    SecondaryButton(
                      label: AppLocalizations.of(context)!.licRemoveFromDevice,
                      icon: CupertinoIcons.delete,
                      destructive: true,
                      onPressed: _deactivate,
                    ),
                  if (widget.gate && kDebugMode) ...[
                    const SizedBox(height: AppSpacing.xxl),
                    Center(
                      child: CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: widget.service.debugUnlock,
                        child: Text(
                          AppLocalizations.of(context)!.licContinueDev,
                          style: TextStyle(
                            fontSize: AppText.subhead,
                            color: colors.tertiaryLabel,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );

        if (widget.gate) {
          return CupertinoPageScaffold(
            backgroundColor: colors.background,
            child: content,
          );
        }

        return CupertinoPageScaffold(
          backgroundColor: colors.background,
          navigationBar: CupertinoNavigationBar(
            middle:  Text(AppLocalizations.of(context)!.licTitle),
            backgroundColor: colors.bar,
            border: null,
          ),
          child: content,
        );
      },
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.cardLarge + 2),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2F6BFF), Color(0xFF7A5CFF)],
          ),
        ),
        child: const Icon(
          CupertinoIcons.compass_fill,
          color: Color(0xFFFFFFFF),
          size: 38,
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.service});

  final LicenseService service;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final payload = service.license;
    final state = service.state;

    final (
      IconData icon,
      Color tint,
      String title,
      String message,
    ) = switch (state) {
      LicenseState.premium => (
        CupertinoIcons.checkmark_seal_fill,
        colors.green,
        AppLocalizations.of(context)!.licPremiumActive,
        _premiumMessage(context, payload),
      ),
      LicenseState.premiumExpired => (
        CupertinoIcons.exclamationmark_triangle_fill,
        colors.orange,
        AppLocalizations.of(context)!.licExpired,
        payload?.expiresAt == null
            ? AppLocalizations.of(context)!.licActivateNewKey
            : AppLocalizations.of(context)!.licWasValidUntil(_date(payload!.expiresAt!)),
      ),
      LicenseState.demoExpired => (
        CupertinoIcons.lock_fill,
        colors.red,
        AppLocalizations.of(context)!.licTrialEnded,
        AppLocalizations.of(context)!.licTrialEndedDesc,
      ),
      LicenseState.demo => (
        CupertinoIcons.time,
        colors.accent,
        AppLocalizations.of(context)!.licTrial,
        AppLocalizations.of(context)!.licTrialLeftDesc(
          service.demoDaysLeft,
          _daysLabel(context, service.demoDaysLeft),
        ),
      ),
    };

    return AppCard(
      radius: AppRadius.cardLarge,
      padding: const EdgeInsets.all(AppSpacing.lg + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colors.tint(tint, 0.14),
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: Icon(icon, color: tint, size: 22),
          ),
          const SizedBox(width: AppSpacing.md + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: AppText.headline,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: colors.label,
                        ),
                      ),
                    ),
                    if (state == LicenseState.premium)
                      Pill(
                        'PREMIUM',
                        color: colors.green,
                        icon: CupertinoIcons.checkmark_seal_fill,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs + 1),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: AppText.subhead,
                    height: 1.35,
                    color: colors.secondaryLabel,
                  ),
                ),
                if (payload != null && state != LicenseState.demoExpired) ...[
                  const SizedBox(height: AppSpacing.sm + 2),
                  Text(
                    '${payload.name} · ${payload.typeLabel}',
                    style: TextStyle(
                      fontSize: AppText.footnote,
                      fontWeight: FontWeight.w500,
                      color: colors.tertiaryLabel,
                    ),
                  ),
                  if (payload.email != null)
                    Text(
                      payload.email!,
                      style: TextStyle(
                        fontSize: AppText.footnote,
                        color: colors.tertiaryLabel,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _premiumMessage(BuildContext context, LicensePayload? payload) {
    final l10n = AppLocalizations.of(context)!;
    if (payload == null) return l10n.licActive;
    if (payload.isLifetime) return l10n.licLifetime;
    return l10n.licValidUntil(_date(payload.expiresAt!));
  }

  static String _date(DateTime value) {
    final local = value.toLocal();
    return '${local.day.toString().padLeft(2, '0')}.'
        '${local.month.toString().padLeft(2, '0')}.${local.year}';
  }

  static String _daysLabel(BuildContext context, int days) {
    final mod10 = days % 10;
    final mod100 = days % 100;
    final l10n = AppLocalizations.of(context)!;
    if (mod10 == 1 && mod100 != 11) return l10n.licDay;
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return l10n.licDays2;
    }
    return l10n.licDaysMany;
  }
}
