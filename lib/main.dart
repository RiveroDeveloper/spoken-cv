import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'account/account.dart';
import 'account/account_screen.dart';
import 'config.dart';
import 'cv/cv_store.dart';
import 'studio/studio.dart';
import 'ui/theme.dart';

Future<void> main() async {
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  // Flutter draws on a canvas. This keeps the page readable to screen readers.
  SemanticsBinding.instance.ensureSemantics();

  final store = CvStore();
  await Account.instance.init();
  await store.load();
  runApp(CvScannerApp(store: store));
}

class CvScannerApp extends StatefulWidget {
  const CvScannerApp({super.key, required this.store});
  final CvStore store;

  @override
  State<CvScannerApp> createState() => _CvScannerAppState();
}

class _CvScannerAppState extends State<CvScannerApp> {
  String? _user = Account.instance.user?.id;

  @override
  void initState() {
    super.initState();
    Account.instance.addListener(_accountChanged);
  }

  void _accountChanged() {
    final user = Account.instance.user?.id;
    if (user != null && user != _user) widget.store.syncFromAccount();
    setState(() => _user = user);
  }

  @override
  void dispose() {
    Account.instance.removeListener(_accountChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'CV Scanner',
        debugShowCheckedModeBanner: false,
        theme: studioTheme(),
        home: Config.accounts && (_user == null || Account.instance.recovering)
            ? const AccountScreen()
            : Studio(store: widget.store),
      );
}
