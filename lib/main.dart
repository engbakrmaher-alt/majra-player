import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:media_kit/media_kit.dart';
import 'package:window_manager/window_manager.dart';

import 'state.dart';
import 'theme.dart';
import 'ui/splash.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();

  if (Platform.isWindows) {
    await windowManager.ensureInitialized();
    var size = const Size(1360, 860);
    var minSize = const Size(980, 640);
    final env = Platform.environment['MAJRA_SIZE']; // e.g. 420x860 (used for preview screenshots)
    if (env != null && env.contains('x')) {
      final p = env.split('x');
      size = Size(double.tryParse(p[0]) ?? 1360, double.tryParse(p[1]) ?? 860);
      minSize = const Size(360, 560);
    }
    final opts = WindowOptions(
      size: size,
      minimumSize: minSize,
      center: true,
      title: 'Majra Player',
      backgroundColor: C.bg,
      titleBarStyle: TitleBarStyle.hidden,
    );
    windowManager.waitUntilReadyToShow(opts, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }
  if (Platform.isAndroid) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ));
  }

  final initial = args.where((a) => a.startsWith('http') || File(a).existsSync()).toList();
  runApp(MajraApp(args: initial));
}

class MajraApp extends StatefulWidget {
  const MajraApp({super.key, required this.args});
  final List<String> args;
  @override
  State<MajraApp> createState() => _MajraAppState();
}

class _MajraAppState extends State<MajraApp> {
  late bool arabic = app.arabic;

  @override
  void initState() {
    super.initState();
    app.addListener(_lang);
  }

  void _lang() {
    if (app.arabic != arabic) setState(() => arabic = app.arabic);
  }

  @override
  void dispose() {
    app.removeListener(_lang);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = buildTheme(arabic);
    return MaterialApp(
      title: 'Majra Player',
      debugShowCheckedModeBanner: false,
      theme: theme,
      themeMode: ThemeMode.light,
      locale: Locale(arabic ? 'ar' : 'en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: SplashScreen(args: widget.args),
    );
  }
}
