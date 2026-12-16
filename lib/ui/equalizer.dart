import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../state.dart';
import '../theme.dart';
import 'widgets.dart';

class EqualizerScreen extends StatelessWidget {
  const EqualizerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return Scaffold(
      backgroundColor: C.bg,
      body: PageBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: app,
            builder: (context, _) {
              final bands = Glass(
                padding: const EdgeInsets.fromLTRB(10, 20, 10, 16),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: app.eqOn ? 1 : .45,
                  child: SizedBox(
                    height: 290,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                        for (var i = 0; i < 5; i++)
                          Column(children: [
                            Text('${app.gains[i] > 0 ? '+' : ''}${app.gains[i].round()} dB', style: tsTime.copyWith(color: app.gains[i] == 0 ? C.muted : C.amber, fontSize: 12)),
                            const SizedBox(height: 10),
                            Expanded(
                              child: VSlider(
                                value: (app.gains[i] + 12) / 24,
                                onChanged: (v) {
                                  if (!app.eqOn) app.setEqOn(true);
                                  app.setGain(i, (v * 24 - 12).roundToDouble());
                                },
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(eqLabels[i], style: brand(13, w: FontWeight.w500, color: C.muted)),
                          ]),
                      ]),
                    ),
                  ),
                ),
              );
              return ListView(
                padding: EdgeInsets.symmetric(horizontal: wide ? math.max(24, (MediaQuery.sizeOf(context).width - 760) / 2) : 18, vertical: 8),
                children: [
                  Row(children: [
                    IconButton(onPressed: () => Navigator.maybePop(context), icon: const BackButtonIcon()),
                    const SizedBox(width: 4),
                    Expanded(child: Text(t('equalizer'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
                    Switch(value: app.eqOn, onChanged: app.setEqOn),
                  ]),
                  const SizedBox(height: 14),
                  bands,
                  const SizedBox(height: 20),
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    for (final k in eqPresets.keys) Pill(label: t(k), selected: app.eqOn && app.preset == k, onTap: () => app.applyPreset(k)),
                  ]),
                  const SizedBox(height: 20),
                  Glass(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(children: [
                      _fx(t('bass_boost'), Icons.speaker_rounded, app.bass, app.setBass),
                      if (app.fxSupported) ...[
                        const Divider(indent: 16, endIndent: 16),
                        _fx(t('virtual_surround'), Icons.surround_sound_rounded, app.surround, app.setSurround),
                        const Divider(indent: 16, endIndent: 16),
                        _fx(t('loudness'), Icons.graphic_eq_rounded, app.loud, app.setLoud),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(height: 90, child: CustomPaint(painter: _GlowWave(), size: const Size(double.infinity, 90))),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _fx(String title, IconData icon, bool v, ValueChanged<bool> f) => SwitchListTile(
        value: v,
        onChanged: f,
        secondary: Icon(icon, color: v ? C.green : C.muted),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
      );
}

class _GlowWave extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    final shader = const LinearGradient(colors: [C.purple, C.pink, C.green, C.cyan]).createShader(r);
    for (var k = 0; k < 3; k++) {
      final p = Path();
      for (var x = 0.0; x <= s.width; x += 3) {
        final u = x / s.width;
        final y = s.height / 2 + math.sin(u * math.pi * (3 + k) + k) * s.height * (.3 - k * .07) * math.sin(u * math.pi);
        if (x == 0) {
          p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      c.drawPath(p, Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
      c.drawPath(p, Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(_GlowWave o) => false;
}

class VSlider extends StatelessWidget {
  const VSlider({super.key, required this.value, required this.onChanged});
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final h = box.maxHeight;
      double val(Offset o) => (1 - o.dy / h).clamp(0.0, 1.0);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (d) => onChanged(val(d.localPosition)),
        onVerticalDragUpdate: (d) => onChanged(val(d.localPosition)),
        onTapDown: (d) => onChanged(val(d.localPosition)),
        child: SizedBox(width: 48, height: h, child: CustomPaint(painter: _VPainter(value.clamp(0.0, 1.0)))),
      );
    });
  }
}

class _VPainter extends CustomPainter {
  _VPainter(this.v);
  final double v;

  @override
  void paint(Canvas c, Size s) {
    const tw = 8.0, r = 12.0;
    final x = s.width / 2;
    const top = r;
    final bottom = s.height - r;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x - tw / 2, top, x + tw / 2, bottom), const Radius.circular(tw)), Paint()..color = const Color(0xFFDCE5DE));
    final y = bottom - (bottom - top) * v;
    final fill = RRect.fromRectAndRadius(Rect.fromLTRB(x - tw / 2, y, x + tw / 2, bottom), const Radius.circular(tw));
    final shader = const LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [C.greenDeep, C.green, C.amber, C.cyan]).createShader(Rect.fromLTRB(0, top, s.width, bottom));
    c.drawRRect(fill, Paint()
      ..shader = shader
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    c.drawRRect(fill, Paint()..shader = shader);
    c.drawCircle(Offset(x, y), r + 5, Paint()
      ..color = C.green.withValues(alpha: .5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    c.drawCircle(Offset(x, y), r, Paint()..color = Colors.white);
    c.drawCircle(Offset(x, y), r * .42, Paint()..color = C.green.withValues(alpha: .45));
  }

  @override
  bool shouldRepaint(_VPainter o) => o.v != v;
}
