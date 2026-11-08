import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/sync/snapshot_crypto.dart';
import '../../state/finance_store.dart';
import '../../app/ui.dart';

class ShareSnapshotScreen extends StatefulWidget {
  const ShareSnapshotScreen({super.key});

  @override
  State<ShareSnapshotScreen> createState() => _ShareSnapshotScreenState();
}

class _ShareSnapshotScreenState extends State<ShareSnapshotScreen> {
  final TextEditingController _passphraseController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  bool _obscurePassphrase = true;
  bool _isExporting = false;
  bool _isImporting = false;

  @override
  void dispose() {
    _passphraseController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _exportSnapshot() async {
    if (_passphraseController.text.isEmpty) {
      await showAppAlert(
        context,
        title: 'Пароль нужен',
        message: 'Введите пароль для шифрования файла',
      );
      return;
    }
    if (_passphraseController.text != _confirmController.text) {
      await showAppAlert(
        context,
        title: 'Пароли не совпадают',
        message: 'Проверьте подтверждение пароля',
      );
      return;
    }

    setState(() => _isExporting = true);

    try {
      final store = context.read<FinanceStore>();
      final plain = await store.backupData();
      final envelope = SnapshotCrypto.encryptSnapshot(plain, _passphraseController.text);

      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/meaxis_snapshot_${DateTime.now().millisecondsSinceEpoch}.json');
      await file.writeAsString(envelope);

      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'MeAxis зашифрованный снапшот',
          subject: 'MeAxis Snapshot',
        ),
      );

      if (mounted) {
        await showAppAlert(
          context,
          title: 'Готово',
          message: 'Снапшот отправлен. Передайте файл партнёру вместе с паролем.',
        );
      }
    } catch (e) {
      if (mounted) {
        await showAppAlert(
          context,
          title: 'Ошибка экспорта',
          message: e.toString(),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _importSnapshot() async {
    if (_passphraseController.text.isEmpty) {
      await showAppAlert(
        context,
        title: 'Пароль нужен',
        message: 'Введите пароль для расшифровки файла',
      );
      return;
    }

    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result.isEmpty) return;

    setState(() => _isImporting = true);

    try {
      final file = result.first;
      if (file.path == null) {
        throw Exception('Файл недоступен');
      }
      final content = await File(file.path!).readAsString();

      if (!SnapshotCrypto.isSnapshotFile(content)) {
        throw const FormatException('Файл не является снапшотом MeAxis');
      }

      final plain = SnapshotCrypto.readSnapshot(content, passphrase: _passphraseController.text);

      final store = context.read<FinanceStore>();
      await store.restoreFromBackup(plain);

      if (mounted) {
        await showAppAlert(
          context,
          title: 'Импорт успешен',
          message: 'Данные восстановлены из снапшота',
        );
      }
    } catch (e) {
      if (mounted) {
        await showAppAlert(
          context,
          title: 'Ошибка импорта',
          message: e.toString(),
        );
      }
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Поделиться снапшотом'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _infoCard(),
            const SizedBox(height: 16),
            _passphraseSection(),
            const SizedBox(height: 24),
            _exportButton(),
            const SizedBox(height: 12),
            _importButton(),
            const SizedBox(height: 24),
            _howItWorks(),
          ],
        ),
      ),
    );
  }

  Widget _infoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.systemGrey6,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Что это?',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Text(
            'Зашифрованный файл со всеми вашими данными: счета, транзакции, '
            'категории, цели, долги, кредиты, участники, планы, повторяющиеся платежи. '
            'Файл зашифрован AES-256 вашим паролем — без пароля данные не прочитать.',
            style: TextStyle(fontSize: 14, color: CupertinoColors.label),
          ),
        ],
      ),
    );
  }

  Widget _passphraseSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Пароль шифрования',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        const SizedBox(height: 12),
        CupertinoTextField(
          controller: _passphraseController,
          placeholder: 'Пароль (мин. 4 символа)',
          obscureText: _obscurePassphrase,
          suffix: CupertinoButton(
            padding: EdgeInsets.zero,
            child: Icon(
              _obscurePassphrase ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
              size: 20,
            ),
            onPressed: () => setState(() => _obscurePassphrase = !_obscurePassphrase),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            color: CupertinoColors.systemGrey6,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        const SizedBox(height: 10),
        CupertinoTextField(
          controller: _confirmController,
          placeholder: 'Подтвердите пароль',
          obscureText: _obscurePassphrase,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            color: CupertinoColors.systemGrey6,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          '⚠ Пароль не сохраняется нигде. Забудьте — данные потеряны навсегда.',
          style: TextStyle(fontSize: 12, color: CupertinoColors.systemRed),
        ),
      ],
    );
  }

  Widget _exportButton() {
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton.filled(
        onPressed: _isExporting ? null : _exportSnapshot,
        borderRadius: BorderRadius.circular(10),
        child: _isExporting
            ? const CupertinoActivityIndicator(color: CupertinoColors.white)
            : const Text('Экспорт и поделиться'),
      ),
    );
  }

  Widget _importButton() {
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton(
        onPressed: _isImporting ? null : _importSnapshot,
        borderRadius: BorderRadius.circular(10),
        color: CupertinoColors.systemGrey5,
        child: _isImporting
            ? const CupertinoActivityIndicator()
            : const Text('Импорт из файла', style: TextStyle(color: CupertinoColors.label)),
      ),
    );
  }

  Widget _howItWorks() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Как пользоваться',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        const SizedBox(height: 12),
        _step('1', 'Нажмите «Экспорт и поделиться», выберите мессенджер/почту/файлы'),
        _step('2', 'Отправьте файл партнёру (через любой канал)'),
        _step('3', 'Сообщите пароль отдельно (звонок, голосовое, лично)'),
        _step('4', 'Партнёр открывает приложение → Настройки → Поделиться снапшотом → «Импорт из файла»'),
        _step('5', 'Выбирает файл, вводит пароль — данные синхронизированы'),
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