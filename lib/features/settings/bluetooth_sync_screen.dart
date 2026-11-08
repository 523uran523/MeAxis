import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:provider/provider.dart';

import '../../core/sync/bluetooth_transport.dart';
import '../../core/sync/snapshot_crypto.dart';
import '../../core/sync/transport.dart';
import '../../l10n/app_localizations.dart';
import '../../state/finance_store.dart';
import '../../app/ui.dart';

class BluetoothSyncScreen extends StatefulWidget {
  const BluetoothSyncScreen({super.key});

  @override
  State<BluetoothSyncScreen> createState() => _BluetoothSyncScreenState();
}

class _BluetoothSyncScreenState extends State<BluetoothSyncScreen> {
  final BluetoothTransport _transport = BluetoothTransport();
  final TextEditingController _passphraseController = TextEditingController();
  final List<SyncPeer> _discoveredPeers = [];
  StreamSubscription<SyncPeer>? _discoverSub;
  StreamSubscription<({SyncPeer peer, String encryptedSnapshot, String passphrase})>? _receiveSub;
  bool _isScanning = false;
  bool _isSending = false;
  bool _isReceiving = false;
  String? _statusMessage;
  SyncPeer? _selectedPeer;
  String? _receivedEnvelope;

  @override
  void initState() {
    super.initState();
    _startListening();
  }

  Future<void> _startListening() async {
    _receiveSub = _transport.receive().listen((event) {
      if (!mounted) return;
      setState(() {
        _receivedEnvelope = event.encryptedSnapshot;
        _isReceiving = true;
      });
      _promptPassphraseForReceived(event.peer).then((_) {});
    });
  }

  Future<void> _promptPassphraseForReceived(SyncPeer peer) async {
    final l10n = AppLocalizations.of(context)!;
    _passphraseController.clear();

    final passphrase = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(l10n.btIncomingSnapshot),
        content: Column(
          children: [
            Text(l10n.btPeerWantsData(peer.name)),
            const SizedBox(height: 16),
            CupertinoTextField(
              controller: _passphraseController,
              placeholder: l10n.btPasswordForDecrypt,
              obscureText: true,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: CupertinoColors.systemGrey6,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            child: Text(l10n.btReject),
            onPressed: () => Navigator.pop(ctx),
          ),
          CupertinoDialogAction(
            child: Text(l10n.btAccept),
            onPressed: () => Navigator.pop(ctx, _passphraseController.text),
          ),
        ],
      ),
    );

    if (passphrase != null && passphrase.isNotEmpty && _receivedEnvelope != null) {
      await _importReceivedSnapshot(passphrase, peer);
    } else {
      setState(() {
        _isReceiving = false;
        _receivedEnvelope = null;
      });
    }
  }

  Future<void> _importReceivedSnapshot(String passphrase, SyncPeer peer) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _statusMessage = l10n.btDecryptingAndImporting);
    try {
      final plain = SnapshotCrypto.readSnapshot(_receivedEnvelope!, passphrase: passphrase);
      final store = context.read<FinanceStore>();
      await store.restoreFromBackup(plain);
      if (mounted) {
        await showAppAlert(context, title: l10n.commonFinish, message: l10n.btSnapshotImported);
      }
    } catch (e) {
      if (mounted) {
        await showAppAlert(context, title: l10n.commonError, message: '${l10n.snapshotWrongPasswordOrCorrupt}: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isReceiving = false;
          _receivedEnvelope = null;
          _statusMessage = null;
        });
      }
    }
  }

  Future<void> _scan() async {
    final l10n = AppLocalizations.of(context)!;
    if (_isScanning) return;
    setState(() {
      _isScanning = true;
      _discoveredPeers.clear();
      _statusMessage = l10n.btSearchingDevices;
    });

    try {
      _discoverSub = _transport.discover(timeout: const Duration(seconds: 15)).listen((peer) {
        if (!mounted) return;
        if (!_discoveredPeers.any((p) => p.id == peer.id)) {
          setState(() => _discoveredPeers.add(peer));
        }
      });

      await Future.delayed(const Duration(seconds: 15));
    } catch (e) {
      if (mounted) {
        setState(() => _statusMessage = l10n.btSearchError(e.toString()));
      }
    } finally {
      if (mounted) {
        setState(() => _isScanning = false);
        if (_statusMessage == l10n.btSearchingDevices) _statusMessage = null;
      }
      await _discoverSub?.cancel();
    }
  }

  Future<void> _sendSnapshot() async {
    if (_selectedPeer == null) return;
    final l10n = AppLocalizations.of(context)!;
    if (_passphraseController.text.isEmpty) {
      await showAppAlert(context, title: l10n.snapshotPasswordRequired, message: l10n.btEnterPasswordEncryptBt);
      return;
    }

    setState(() => _isSending = true);

    try {
      final store = context.read<FinanceStore>();
      final plain = await store.backupData();

      setState(() => _statusMessage = l10n.btConnectingTransferring);
      final result = await _transport.sendSnapshot(
        peer: _selectedPeer!,
        plainSnapshot: plain,
        passphrase: _passphraseController.text,
      );

      if (mounted) {
        if (result.success) {
          await showAppAlert(context, title: l10n.commonSuccess, message: l10n.btSnapshotSentBytes(result.bytesTransferred));
        } else {
          await showAppAlert(context, title: l10n.commonError, message: result.message ?? l10n.btUnknownError);
        }
      }
    } catch (e) {
      if (mounted) {
        await showAppAlert(context, title: l10n.commonError, message: e.toString());
      }
    } finally {
      if (mounted) setState(() { _isSending = false; _statusMessage = null; });
    }
  }

  @override
  void dispose() {
    _discoverSub?.cancel();
    _receiveSub?.cancel();
    _transport.dispose();
    _passphraseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(l10n.btSyncTitle),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _statusCard(context),
            const SizedBox(height: 16),
            _passphraseSection(context),
            const SizedBox(height: 16),
            _scanSection(context),
            const SizedBox(height: 16),
            _peersSection(context),
            const SizedBox(height: 16),
            _sendSection(context),
            const SizedBox(height: 24),
            _infoSection(context),
          ],
        ),
      ),
    );
  }

  Widget _statusCard(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    String text;
    Color color;
    if (_isScanning) {
      text = l10n.btSearchingDevices;
      color = CupertinoColors.systemBlue;
    } else if (_isSending) {
      text = _statusMessage ?? l10n.btSending;
      color = CupertinoColors.systemOrange;
    } else if (_isReceiving) {
      text = l10n.btReceivingData;
      color = CupertinoColors.systemGreen;
    } else if (_statusMessage != null) {
      text = _statusMessage!;
      color = CupertinoColors.systemRed;
    } else {
      text = l10n.btReadyToSync;
      color = CupertinoColors.systemGrey;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          if (_isScanning || _isSending || _isReceiving)
            const CupertinoActivityIndicator(radius: 12)
          else
            Icon(CupertinoIcons.antenna_radiowaves_left_right, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

  Widget _passphraseSection(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.btPasswordSection, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 8),
        CupertinoTextField(
          controller: _passphraseController,
          placeholder: l10n.btPasswordMin,
          obscureText: true,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            color: CupertinoColors.systemGrey6,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.btSamePasswordBoth,
          style: const TextStyle(fontSize: 12, color: CupertinoColors.secondaryLabel),
        ),
      ],
    );
  }

  Widget _scanSection(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton.filled(
        onPressed: _isScanning || _isSending ? null : _scan,
        borderRadius: BorderRadius.circular(10),
        child: _isScanning
            ? const CupertinoActivityIndicator(color: CupertinoColors.white)
            : Text(l10n.btFindDevices),
      ),
    );
  }

  Widget _peersSection(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (_discoveredPeers.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.btFoundDevices, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 8),
        ..._discoveredPeers.map((peer) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: CupertinoColors.systemGrey6,
                borderRadius: BorderRadius.circular(10),
                border: _selectedPeer?.id == peer.id
                    ? Border.all(color: CupertinoColors.systemBlue, width: 2)
                    : null,
              ),
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                onPressed: () => setState(() => _selectedPeer = peer),
                child: Row(
                  children: [
                    Icon(
                      _selectedPeer?.id == peer.id
                          ? CupertinoIcons.checkmark_circle_fill
                          : CupertinoIcons.circle,
                      color: _selectedPeer?.id == peer.id
                          ? CupertinoColors.systemBlue
                          : CupertinoColors.systemGrey,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(peer.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                          Text('RSSI: ${peer.metadata['rssi'] ?? '?'} dBm',
                              style: const TextStyle(fontSize: 12, color: CupertinoColors.secondaryLabel)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Widget _sendSection(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (_selectedPeer == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.btSendSnapshotSection, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: CupertinoColors.systemBlue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: CupertinoColors.systemBlue.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              const Icon(CupertinoIcons.device_phone_portrait, color: CupertinoColors.systemBlue),
              const SizedBox(width: 12),
              Expanded(child: Text(l10n.btSelected(_selectedPeer!.name), style: const TextStyle(fontWeight: FontWeight.w500))),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: CupertinoButton.filled(
            onPressed: _isSending ? null : _sendSnapshot,
            borderRadius: BorderRadius.circular(10),
            child: _isSending
                ? const CupertinoActivityIndicator(color: CupertinoColors.white)
                : Text(l10n.btSendMySnapshot),
          ),
        ),
      ],
    );
  }

  Widget _infoSection(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.btHowItWorks, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 12),
        _step('1', l10n.btInfoStep1),
        _step('2', l10n.btInfoStep2),
        _step('3', l10n.btInfoStep3),
        _step('4', l10n.btInfoStep4),
        _step('5', l10n.btInfoStep5),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: CupertinoColors.systemYellow.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: CupertinoColors.systemYellow.withOpacity(0.3)),
          ),
          child: Text(
            l10n.btLeLimitWarning,
            style: const TextStyle(fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _step(String num, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: CupertinoColors.systemBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(num, style: const TextStyle(color: CupertinoColors.white, fontSize: 12, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }
}