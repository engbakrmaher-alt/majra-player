import 'dart:io';

import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import 'equalizer.dart';
import 'shell.dart';
import 'widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.args});
  final List<String> args;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController prog = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))..forward();
  late final AnimationController intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();

  @override
  void initState() {
    super.initState();
    Future.wait([
      app.init(widget.args),
      Future<void>.delayed(const Duration(milliseconds: 1800)),
    ]).then((_) {
      if (!mounted) return;
      final navigator = Navigator.of(context);
      final route = Platform.environment['MAJRA_ROUTE'];
      navigator.pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 650),
        pageBuilder: (_, __, ___) => const Shell(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ));
      if (route == 'eq') navigator.push(MaterialPageRoute(builder: (_) => const EqualizerScreen()));
      if (route == 'lib') nav.value = 1;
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
      body: SpaceBackground(
        planet: true,
        child: SafeArea(
          child: Center(
            child: Column(
              children: [
                const Spacer(flex: 3),
                FadeTransition(
                  opacity: fade,
                  child: ScaleTransition(
                    scale: scale,
                    child: Container(
                      decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
                        BoxShadow(color: C.violet.withValues(alpha: .45), blurRadius: 90, spreadRadius: 10),
                      ]),
                      child: const Logo(size: 180),
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                FadeTransition(
                  opacity: fade,
                  child: Column(children: [
                    Text('MAJRA', style: brand.copyWith(fontSize: 46, fontWeight: FontWeight.w600, letterSpacing: 8)),
                    Text('Player', style: brand.copyWith(fontSize: 32, fontWeight: FontWeight.w400, height: 1)),
                    const SizedBox(height: 14),
                    const Text('شاهد  •  اسمع  •  استمتع', style: TextStyle(color: Color(0xFFCACBF0), fontSize: 17)),
                  ]),
                ),
                const Spacer(flex: 4),
                AnimatedBuilder(
                  animation: prog,
                  builder: (_, __) => Container(
                    width: 210,
                    height: 5,
                    decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(4)),
                    alignment: AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: Curves.easeInOut.transform(prog.value),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: gNeon,
                          borderRadius: BorderRadius.circular(4),
                          boxShadow: [BoxShadow(color: C.purple.withValues(alpha: .7), blurRadius: 10)],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('جاري التحميل...', style: TextStyle(color: Color(0xFFCACBF0), fontSize: 14)),
                const SizedBox(height: 46),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
