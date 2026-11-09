import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../core/sync/auto_sync_service.dart';
import '../../core/sync/bluetooth_transport.dart';
import '../../core/sync/lan_transport.dart';
import '../../state/finance_store.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';

class AutoSyncScreen extends StatefulWidget {
  const AutoSyncScreen({super.key});

  @override
  State<AutoSyncScreen> createState() => _AutoSyncScreenState();
}

class _AutoSyncScreenState extends State<AutoSyncScreen> {
  late final AutoSyncService _autoSync;
  bool _enabled = true;
  bool _wifiOnly = true;
  int _intervalMinutes = 5;

  @override
  void initState() {
    super.initState();
    final transports = [LanTransport(), BluetoothTransport()];
    _autoSync = AutoSyncService(
      transports: transports,
      getPlainSnapshot: () => context.read<FinanceStore>().backupData(),
      onImportSnapshot: (plain, passphrase) async {
        await context.read<FinanceStore>().restoreFromBackup(plain);
      },
    );
  }

  @override
  void dispose() {
    _autoSync.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(AppLocalizations.of(context)!.autoSyncTitle),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionCard(AppLocalizations.of(context)!.autoSyncGeneral, [
              _toggleTile(
                title: AppLocalizations.of(context)!.autoSyncTitle,
                subtitle: AppLocalizations.of(context)!.autoSyncBackground,
                value: _enabled,
                onChanged: (v) async {
                  setState(() => _enabled = v);
                  _autoSync.enabled = v;
                  if (v) {
                    await _autoSync.start();
                  } else {
                    await _autoSync.stop();
                  }
                },
              ),
              _toggleTile(
                title: AppLocalizations.of(context)!.autoSyncWifiOnly,
                subtitle: AppLocalizations.of(context)!.autoSyncNoMobile,
                value: _wifiOnly,
                onChanged: (v) => setState(() => _autoSync.wifiOnly = _wifiOnly = v),
              ),
            ]),
            const SizedBox(height: 16),
            _sectionCard(AppLocalizations.of(context)!.autoSyncInterval, [
              _sliderTile(
                title: 'Каждые $_intervalMinutes минут',
                value: _intervalMinutes.toDouble(),
                min: 1,
                max: 60,
                divisions: 12,
                onChanged: (v) => setState(() => _intervalMinutes = v.toInt()),
                onChangeEnd: (v) {
                  _autoSync.interval = Duration(minutes: v.toInt());
                },
              ),
            ]),
            const SizedBox(height: 16),
            _sectionCard('Транспорты', [
              _infoTile('LAN', 'UDP broadcast + TCP (Wi-Fi)', CupertinoIcons.wifi),
              _infoTile('Bluetooth', AppLocalizations.of(context)!.autoSyncBle, CupertinoIcons.antenna_radiowaves_left_right),
              _infoTile('Yandex.Disk', AppLocalizations.of(context)!.autoSyncBleNotConnected, CupertinoIcons.cloud),
              _infoTile(AppLocalizations.of(context)!.autoSyncFile, AppLocalizations.of(context)!.autoSyncManual, CupertinoIcons.doc),
            ]),
            const SizedBox(height: 16),
            _sectionCard(AppLocalizations.of(context)!.autoSyncTest, [
              SizedBox(
                width: double.infinity,
                child: CupertinoButton.filled(
                  onPressed: () async {
                    final result = await _autoSync.syncNow(passphrase: '');
                    if (!context.mounted) return;
                    await showAppAlert(
                      context,
                      title: result.success ? AppLocalizations.of(context)!.autoSyncSuccess : (result.skipped ? AppLocalizations.of(context)!.autoSyncSkipped : AppLocalizations.of(context)!.autoSyncError),
                      message: result.message ?? result.transportName ?? '',
                    );
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Text(AppLocalizations.of(context)!.autoSyncSyncNow),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            Text(
              'Транспорты пробуются по приоритету: LAN → Bluetooth → Yandex.Disk → Файл',
              style: TextStyle(fontSize: 12, color: CupertinoColors.secondaryLabel),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: CupertinoColors.systemGrey6,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _toggleTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: CupertinoColors.secondaryLabel)),
              ],
            ),
          ),
          CupertinoSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _sliderTile({
    required String title,
    required double value,
    required double min,
    required double max,
    required int? divisions,
    required ValueChanged<double> onChanged,
    ValueChanged<double>? onChangeEnd,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title),
        CupertinoSlider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
          onChangeEnd: onChangeEnd,
        ),
      ],
    );
  }

  Widget _infoTile(String title, String subtitle, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: CupertinoColors.systemBlue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: CupertinoColors.secondaryLabel)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
