import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/sync/snapshot_crypto.dart';
import '../../l10n/app_localizations.dart';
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
    final l10n = AppLocalizations.of(context)!;
    if (_passphraseController.text.isEmpty) {
      await showAppAlert(
        context,
        title: l10n.snapshotPasswordRequired,
        message: l10n.snapshotEnterEncryptMsg,
      );
      return;
    }
    if (_passphraseController.text != _confirmController.text) {
      await showAppAlert(
        context,
        title: l10n.snapshotPasswordsMismatch,
        message: l10n.snapshotCheckConfirmMsg,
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
          text: l10n.snapshotShareText,
          subject: 'MeAxis Snapshot',
        ),
      );

      if (mounted) {
        await showAppAlert(
          context,
          title: l10n.commonFinish,
          message: l10n.snapshotExportDoneMsg,
        );
      }
    } catch (e) {
      if (mounted) {
        await showAppAlert(
          context,
          title: l10n.snapshotExportError,
          message: e.toString(),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _importSnapshot() async {
    final l10n = AppLocalizations.of(context)!;
    if (_passphraseController.text.isEmpty) {
      await showAppAlert(
        context,
        title: l10n.snapshotPasswordRequired,
        message: l10n.snapshotEnterDecryptMsg,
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
        throw Exception(l10n.snapshotFileUnavailableText);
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
          title: l10n.snapshotImportSuccess,
          message: l10n.snapshotDataRestored,
        );
      }
    } catch (e) {
      if (mounted) {
        final l10n2 = AppLocalizations.of(context)!;
        await showAppAlert(
          context,
          title: l10n2.snapshotImportError,
          message: '${l10n2.snapshotWrongPasswordOrCorrupt}: $e',
        );
      }
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(l10n.snapshotShareTitle),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _infoCard(context),
            const SizedBox(height: 16),
            _passphraseSection(context),
            const SizedBox(height: 24),
            _exportButton(context),
            const SizedBox(height: 12),
            _importButton(context),
            const SizedBox(height: 24),
            _howItWorks(context),
          ],
        ),
      ),
    );
  }

  Widget _infoCard(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.systemGrey6,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.snapshotWhatIs,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.snapshotInfoBody,
            style: const TextStyle(fontSize: 14, color: CupertinoColors.label),
          ),
        ],
      ),
    );
  }

  Widget _passphraseSection(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.snapshotPasswordSection,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        const SizedBox(height: 12),
        CupertinoTextField(
          controller: _passphraseController,
          placeholder: l10n.snapshotPasswordMin,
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
          placeholder: l10n.snapshotConfirmPassword,
          obscureText: _obscurePassphrase,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            color: CupertinoColors.systemGrey6,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.shareSnapshotWarning,
          style: const TextStyle(fontSize: 12, color: CupertinoColors.systemRed),
        ),
      ],
    );
  }

  Widget _exportButton(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton.filled(
        onPressed: _isExporting ? null : _exportSnapshot,
        borderRadius: BorderRadius.circular(10),
        child: _isExporting
            ? const CupertinoActivityIndicator(color: CupertinoColors.white)
            : Text(l10n.snapshotExportButton),
      ),
    );
  }

  Widget _importButton(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton(
        onPressed: _isImporting ? null : _importSnapshot,
        borderRadius: BorderRadius.circular(10),
        color: CupertinoColors.systemGrey5,
        child: _isImporting
            ? const CupertinoActivityIndicator()
            : Text(l10n.snapshotImportButton, style: const TextStyle(color: CupertinoColors.label)),
      ),
    );
  }

  Widget _howItWorks(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.shareSnapshotSteps,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        const SizedBox(height: 12),
        _step('1', l10n.snapshotStep1),
        _step('2', l10n.snapshotStep2),
        _step('3', l10n.snapshotStep3),
        _step('4', l10n.snapshotStep4),
        _step('5', l10n.snapshotStep5),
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