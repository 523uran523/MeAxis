import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_platform_interface/types/auth_options.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../state/settings_controller.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.onUnlocked});

  final VoidCallback onUnlocked;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _pin = '';
  String? _error;

  void _append(String digit) {
    if (_pin.length >= 4) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length == 4) _verify();
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  void _verify() {
    final settings = context.read<SettingsController>();
    if (settings.verifyPin(_pin)) {
      HapticFeedback.lightImpact();
      widget.onUnlocked();
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _pin = '';
        _error = 'Неверный код';
      });
    }
  }

  Future<void> _tryBiometrics() async {
    final settings = context.read<SettingsController>();
    if (!settings.biometricEnabled) return;
    try {
      final auth = LocalAuthentication();
      final ok = await auth.authenticate(
        localizedReason: 'Разблокировать Finance',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      if (ok && mounted) {
        HapticFeedback.lightImpact();
        widget.onUnlocked();
      }
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometrics());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(CupertinoIcons.lock_fill, size: 40, color: colors.accent),
            const SizedBox(height: 16),
            Text(
              'Введите код',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: colors.label,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 4; i++)
                  Container(
                    width: 16,
                    height: 16,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: i < _pin.length ? colors.accent : colors.cardElevated,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(fontSize: 13, color: colors.red),
              ),
            const SizedBox(height: 32),
            CupertinoButton(
              child: const Text('Войти по биометрии'),
              onPressed: _tryBiometrics,
            ),
            for (var row = 0; row < 4; row++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var col = 0; col < 3; col++)
                      _keypadButton(
                        context,
                        row == 3 && col == 0
                            ? null
                            : (row == 3 && col == 2
                                ? '⌫'
                                : '${row * 3 + col + 1}'),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _keypadButton(BuildContext context, String? label) {
    final colors = context.colors;
    if (label == null) return const SizedBox(width: 76, height: 56);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(64, 56),
        onPressed: () {
          if (label == '⌫') {
            _backspace();
          } else {
            _append(label);
          }
        },
        child: Container(
          width: 64,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.cardElevated,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w500,
              color: colors.label,
            ),
          ),
        ),
      ),
    );
  }
}
