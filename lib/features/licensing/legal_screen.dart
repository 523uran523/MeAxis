import '../../l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';

class LegalScreen extends StatefulWidget {
  const LegalScreen({super.key});

  @override
  State<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends State<LegalScreen> {
  String _privacy = '';
  String _terms = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await rootBundle.loadString('docs/PRIVACY.md');
      final t = await rootBundle.loadString('docs/TERMS.md');
      if (!mounted) return;
      setState(() {
        _privacy = p;
        _terms = t;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (_loading) {
      return  CupertinoPageScaffold(
        child: Center(child: CupertinoActivityIndicator()),
      );
    }
    return CupertinoPageScaffold(
      navigationBar:  CupertinoNavigationBar(middle: Text(AppLocalizations.of(context)!.documentsTitle)),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding:  EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Text(
              _privacy,
              style: TextStyle(fontSize: 13, height: 1.5, color: colors.label),
            ),
             SizedBox(height: 24),
             SectionLabel(AppLocalizations.of(context)!.termsOfService),
            AppCard(
              child: Text(
                _terms,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: colors.label,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
