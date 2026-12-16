import 'dart:io';

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../state.dart';
import '../theme.dart';
import 'equalizer.dart';
import 'library.dart';
import 'shell.dart';
import 'widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.args});
  final List<String> args;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController prog = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();
  late final AnimationController intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();

  @override
  void initState() {
    super.initState();
    Future.wait([
      app.init(widget.args),
      Future<void>.delayed(const Duration(milliseconds: 700)),
    ]).then((_) {
      if (!mounted) return;
      final navigator = Navigator.of(context);
      final route = Platform.environment['MAJRA_ROUTE'];
      final cat = Platform.environment['MAJRA_CAT'];
      if (Platform.environment['MAJRA_LANG'] == 'en') app.setArabic(false);
      if (Platform.environment['MAJRA_LANG'] == 'ar') app.setArabic(true);
      if (cat == 'radio') app.setCat(Cat.radio);
      if (cat == 'podcasts') app.setCat(Cat.podcasts);
      if (route == 'lib') nav.value = 1;
      if (route == 'discover') nav.value = 2;
      if (route == 'settings') nav.value = 3;
      navigator.pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, __, ___) => const Shell(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ));
      if (route == 'eq') navigator.push(MaterialPageRoute(builder: (_) => const EqualizerScreen()));
      if (route == 'folders') navigator.push(MaterialPageRoute(builder: (_) => const FoldersPage()));
      if (route == 'artists') navigator.push(MaterialPageRoute(builder: (_) => const ArtistsPage()));
      if (route == 'quran') navigator.push(MaterialPageRoute(builder: (_) => const QuranPage()));
      final who = Platform.environment['MAJRA_NAME'];
      if (route == 'reciter' && who != null) navigator.push(MaterialPageRoute(builder: (_) => ReciterPage(name: who)));
      final folder = Platform.environment['MAJRA_PATH'];
      if (route == 'folder' && folder != null) navigator.push(MaterialPageRoute(builder: (_) => FolderPage(path: folder)));
    });
  }

  @override
  void dispose() {
    prog.dispose();
    intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: intro, curve: Curves.easeOut);
    final scale = Tween<double>(begin: .82, end: 1).animate(CurvedAnimation(parent: intro, curve: Curves.easeOutBack));
    return Scaffold(
      backgroundColor: C.bg,
      body: Stack(children: [
        Positioned.fill(child: CustomPaint(painter: WavePainter(bottomEdge: false))),
        SafeArea(
          child: Center(
            child: Column(children: [
              const Spacer(flex: 3),
              FadeTransition(
                opacity: fade,
                child: ScaleTransition(
                  scale: scale,
                  child: Container(
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(40),
                        boxShadow: [BoxShadow(color: C.green.withValues(alpha: .25), blurRadius: 40, spreadRadius: 2)]),
                    child: Image.asset('assets/icon.png', width: 170, height: 170),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              FadeTransition(
                opacity: fade,
                child: Column(children: [
                  Text('Majra Player', style: brand(38)),
                  const SizedBox(height: 10),
                  Text(t('tagline'), style: const TextStyle(color: C.muted, fontSize: 16)),
                ]),
              ),
              const Spacer(flex: 4),
              AnimatedBuilder(
                animation: prog,
                builder: (_, __) => Container(
                  width: 210,
                  height: 5,
                  decoration: BoxDecoration(color: C.mint, borderRadius: BorderRadius.circular(4)),
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: Curves.easeInOut.transform(prog.value),
                    child: Container(
                      decoration: BoxDecoration(
                          gradient: gGreenH,
                          borderRadius: BorderRadius.circular(4),
                          boxShadow: [BoxShadow(color: C.green.withValues(alpha: .7), blurRadius: 10)]),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(t('loading'), style: const TextStyle(color: C.muted, fontSize: 14)),
              const SizedBox(height: 46),
            ]),
          ),
        ),
      ]),
    );
  }
}
