import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:media_kit/media_kit.dart';
import 'package:window_manager/window_manager.dart';

import 'theme.dart';
import 'ui/splash.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();

  if (Platform.isWindows) {
    await windowManager.ensureInitialized();
    var size = const Size(1320, 820);
    var minSize = const Size(960, 620);
    final env = Platform.environment['MAJRA_SIZE']; // e.g. 420x860 (used for preview screenshots)
    if (env != null && env.contains('x')) {
      final p = env.split('x');
      size = Size(double.tryParse(p[0]) ?? 1320, double.tryParse(p[1]) ?? 820);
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
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ));
  }

  final initial = args.where((a) => a.startsWith('http') || File(a).existsSync()).toList();
  runApp(MajraApp(args: initial));
}

class MajraApp extends StatelessWidget {
  const MajraApp({super.key, required this.args});
  final List<String> args;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Majra Player',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      darkTheme: buildTheme(),
      themeMode: ThemeMode.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: SplashScreen(args: args),
    );
  }
}
