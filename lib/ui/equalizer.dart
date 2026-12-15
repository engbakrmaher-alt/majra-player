import 'dart:math' as math;

import 'package:flutter/material.dart';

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
      body: SpaceBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: app,
            builder: (context, _) {
              final bands = Glass(
                padding: const EdgeInsets.fromLTRB(12, 20, 12, 16),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: app.eqOn ? 1 : .45,
                  child: SizedBox(
                    height: 290,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          for (var i = 0; i < 5; i++)
                            Column(children: [
                              Text(
                                '${app.gains[i] > 0 ? '+' : ''}${app.gains[i].round()}',
                                style: tsTime.copyWith(color: app.gains[i] == 0 ? C.muted : C.glow, fontSize: 13),
                              ),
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
                              Text(eqLabels[i], style: brand.copyWith(fontSize: 13, fontWeight: FontWeight.w500, color: C.muted)),
                            ]),
                        ],
                      ),
                    ),
                  ),
                ),
              );
              final presets = Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final k in eqPresets.keys)
                    Pill(label: eqPresetNames[k]!, selected: app.eqOn && app.preset == k, onTap: () => app.applyPreset(k)),
                ],
              );
              final effects = Glass(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(children: [
                  _fx('تقوية البيز', 'Bass Boost', Icons.speaker_rounded, app.bass, app.setBass),
                  const Divider(indent: 16, endIndent: 16),
                  _fx('صوت محيطي', 'Virtual Surround', Icons.surround_sound_rounded, app.surround, app.setSurround),
                  const Divider(indent: 16, endIndent: 16),
                  _fx('توحيد مستوى الصوت', 'Loudness', Icons.volume_up_rounded, app.loud, app.setLoud),
                ]),
              );
              return ListView(
                padding: EdgeInsets.symmetric(horizontal: wide ? math.max(24, (MediaQuery.sizeOf(context).width - 760) / 2) : 18, vertical: 8),
                children: [
                  Row(children: [
                    IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_rounded)),
                    const SizedBox(width: 4),
                    const Text('الإكوالايزر', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    Text(app.eqOn ? 'شغال' : 'مقفول', style: TextStyle(color: app.eqOn ? C.glow : C.muted)),
                    const SizedBox(width: 8),
                    Switch(value: app.eqOn, onChanged: app.setEqOn),
                  ]),
                  const SizedBox(height: 14),
                  bands,
                  const SizedBox(height: 20),
                  presets,
                  const SizedBox(height: 20),
                  effects,
                  const SizedBox(height: 10),
                  WaveLine(active: app.playing, height: 100),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _fx(String ar, String en, IconData icon, bool v, ValueChanged<bool> f) {
    return SwitchListTile(
      value: v,
      onChanged: f,
      secondary: Icon(icon, color: v ? C.glow : C.muted),
      title: Text(ar, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
      subtitle: Text(en, style: brand.copyWith(fontSize: 12, fontWeight: FontWeight.w400, color: C.muted)),
    );
  }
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
        onVerticalDragUpdate: (d) => onChanged(val(d.localPosition)),
        onVerticalDragStart: (d) => onChanged(val(d.localPosition)),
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
    final top = r, bottom = s.height - r;
    final track = RRect.fromRectAndRadius(Rect.fromLTRB(x - tw / 2, top, x + tw / 2, bottom), const Radius.circular(tw));
    c.drawRRect(track, Paint()..color = Colors.white.withValues(alpha: .1));
    final y = bottom - (bottom - top) * v;
    final fill = RRect.fromRectAndRadius(Rect.fromLTRB(x - tw / 2, y, x + tw / 2, bottom), const Radius.circular(tw));
    final shader = gVertical.createShader(Rect.fromLTRB(0, top, s.width, bottom));
    c.drawRRect(fill, Paint()
      ..shader = shader
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    c.drawRRect(fill, Paint()..shader = shader);
    c.drawCircle(Offset(x, y), r + 5, Paint()
      ..color = C.purple.withValues(alpha: .5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    c.drawCircle(Offset(x, y), r, Paint()..color = Colors.white);
    c.drawCircle(Offset(x, y), r * .42, Paint()..color = C.violet.withValues(alpha: .35));
  }

  @override
  bool shouldRepaint(_VPainter o) => o.v != v;
}
