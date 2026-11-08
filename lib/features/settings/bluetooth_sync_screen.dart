import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../core/sync/bluetooth_transport.dart';
import '../../core/sync/snapshot_crypto.dart';
import '../../core/sync/transport.dart';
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
  Completer<void>? _passphraseCompleter;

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
      _promptPassphraseForReceived(event.peer);
    });
  }

  Future<void> _promptPassphraseForReceived(SyncPeer peer) async {
    _passphraseCompleter = Completer<void>();
    _passphraseController.clear();

    final passphrase = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Входящий снапшот'),
        content: Column(
          children: [
            Text('${peer.name} хочет передать данные'),
            const SizedBox(height: 16),
            CupertinoTextField(
              controller: _passphraseController,
              placeholder: 'Пароль для расшифровки',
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
            child: const Text('Отклонить'),
            onPressed: () => Navigator.pop(ctx),
          ),
          CupertinoDialogAction(
            child: const Text('Принять'),
            onPressed: () => Navigator.pop(ctx, _passphraseController.text),
          ),
        ],
      ),
    );

    if (passphrase != null && passphrase.isNotEmpty && _receivedEnvelope != null) {
      _importReceivedSnapshot(passphrase);
    } else {
      setState(() {
        _isReceiving = false;
        _receivedEnvelope = null;
      });
    }
    _passphraseCompleter?.complete();
  }

  Future<void> _importReceivedSnapshot(String passphrase) async {
    setState(() => _statusMessage = 'Расшифровка и импорт...');
    try {
      final plain = SnapshotCrypto.readSnapshot(_receivedEnvelope!, passphrase: passphrase);
      final store = context.read<FinanceStore>();
      await store.restoreFromBackup(plain);
      if (mounted) {
        await showAppAlert(context, title: 'Готово', message: 'Снапшот импортирован');
      }
    } catch (e) {
      if (mounted) {
        await showAppAlert(context, title: 'Ошибка', message: 'Неверный пароль или поврежденные данные: $e');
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
    if (_isScanning) return;
    setState(() {
      _isScanning = true;
      _discoveredPeers.clear();
      _statusMessage = 'Поиск устройств...';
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
        setState(() => _statusMessage = 'Ошибка поиска: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isScanning = false);
        if (_statusMessage == 'Поиск устройств...') _statusMessage = null;
      }
      await _discoverSub?.cancel();
    }
  }

  Future<void> _sendSnapshot() async {
    if (_selectedPeer == null) return;
    if (_passphraseController.text.isEmpty) {
      await showAppAlert(context, title: 'Пароль нужен', message: 'Введите пароль для шифрования');
      return;
    }

    setState(() => _isSending = true);

    try {
      final store = context.read<FinanceStore>();
      final plain = await store.backupData();

      setState(() => _statusMessage = 'Подключение и передача...');
      final result = await _transport.sendSnapshot(
        peer: _selectedPeer!,
        plainSnapshot: plain,
        passphrase: _passphraseController.text,
      );

      if (mounted) {
        if (result.success) {
          await showAppAlert(context, title: 'Успешно', message: 'Снапшот отправлен (${result.bytesTransferred} байт)');
        } else {
          await showAppAlert(context, title: 'Ошибка', message: result.message ?? 'Неизвестная ошибка');
        }
      }
    } catch (e) {
      if (mounted) {
        await showAppAlert(context, title: 'Ошибка', message: e.toString());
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
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Bluetooth синхронизация'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _statusCard(),
            const SizedBox(height: 16),
            _passphraseSection(),
            const SizedBox(height: 16),
            _scanSection(),
            const SizedBox(height: 16),
            _peersSection(),
            const SizedBox(height: 16),
            _sendSection(),
            const SizedBox(height: 24),
            _infoSection(),
          ],
        ),
      ),
    );
  }

  Widget _statusCard() {
    String text;
    Color color;
    if (_isScanning) {
      text = 'Поиск устройств...';
      color = CupertinoColors.systemBlue;
    } else if (_isSending) {
      text = _statusMessage ?? 'Отправка...';
      color = CupertinoColors.systemOrange;
    } else if (_isReceiving) {
      text = 'Прием данных...';
      color = CupertinoColors.systemGreen;
    } else if (_statusMessage != null) {
      text = _statusMessage!;
      color = CupertinoColors.systemRed;
    } else {
      text = 'Готов к синхронизации по Bluetooth';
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

  Widget _passphraseSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Пароль шифрования', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 8),
        CupertinoTextField(
          controller: _passphraseController,
          placeholder: 'Пароль (мин. 4 символа)',
          obscureText: true,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            color: CupertinoColors.systemGrey6,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Один и тот же пароль должен быть на обоих устройствах',
          style: TextStyle(fontSize: 12, color: CupertinoColors.secondaryLabel),
        ),
      ],
    );
  }

  Widget _scanSection() {
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton.filled(
        onPressed: _isScanning || _isSending ? null : _scan,
        borderRadius: BorderRadius.circular(10),
        child: _isScanning
            ? const CupertinoActivityIndicator(color: CupertinoColors.white)
            : const Text('Найти устройства'),
      ),
    );
  }

  Widget _peersSection() {
    if (_discoveredPeers.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Найденные устройства', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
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

  Widget _sendSection() {
    if (_selectedPeer == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Отправить снапшот', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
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
              Expanded(child: Text('Выбрано: ${_selectedPeer!.name}', style: const TextStyle(fontWeight: FontWeight.w500))),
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
                : const Text('Отправить мой снапшот'),
          ),
        ),
      ],
    );
  }

  Widget _infoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Как это работает', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 12),
        _step('1', 'Оба устройства открывают этот экран'),
        _step('2', 'Один нажимает «Найти устройства», выбирает другое'),
        _step('3', 'Вводят одинаковый пароль на обоих устройствах'),
        _step('4', 'Нажимают «Отправить мой снапшот»'),
        _step('5', 'На принимающем устройстве вводят пароль и подтверждают'),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: CupertinoColors.systemYellow.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: CupertinoColors.systemYellow.withOpacity(0.3)),
          ),
          child: const Text(
            '⚠ Bluetooth LE имеет ограничение по скорости. Передача полного снапшота может занять 10–30 секунд. Держите устройства рядом.',
            style: TextStyle(fontSize: 13),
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