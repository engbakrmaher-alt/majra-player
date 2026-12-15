import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';

// ------------------------------------------------------------------ helpers
void toast(BuildContext context, String m) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 2)));
}

bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= 900;

Future<void> openUrlDialog(BuildContext context) async {
  final c = TextEditingController();
  final url = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: C.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: const Text('تشغيل رابط', style: TextStyle(fontWeight: FontWeight.w700)),
      content: TextField(
        controller: c,
        autofocus: true,
        textDirection: TextDirection.ltr,
        decoration: InputDecoration(
          hintText: 'https://... (mp4, m3u8, mp3)',
          filled: true,
          fillColor: C.bg2,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        ),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
        GradientButton(label: 'شغّل', icon: Icons.play_arrow_rounded, onTap: () => Navigator.pop(ctx, c.text)),
      ],
    ),
  );
  if (url != null && url.trim().isNotEmpty) await app.playPaths([url.trim()]);
}

// ------------------------------------------------------------------ space background
class SpacePainter extends CustomPainter {
  SpacePainter({this.planet = false, this.seed = 7, this.dense = 1, this.background = true});
  final bool planet;
  final int seed;
  final double dense;
  final bool background;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    if (background) _paintBg(canvas, size, r);
    _paintStars(canvas, size);
    if (planet) _paintPlanet(canvas, size);
  }

  void _paintBg(Canvas canvas, Size size, Rect r) {
    canvas.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B0B2A), Color(0xFF070818), Color(0xFF0A0A26)],
        ).createShader(r),
    );
    void glow(Offset c, double rad, Color col) {
      canvas.drawCircle(
        c,
        rad,
        Paint()..shader = RadialGradient(colors: [col, col.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: rad)),
      );
    }

    final s = size.shortestSide;
    glow(Offset(size.width * .9, size.height * .08), s * .9, C.violet.withValues(alpha: .30));
    glow(Offset(size.width * .05, size.height * .55), s * .7, C.blue.withValues(alpha: .20));
    glow(Offset(size.width * .6, size.height * .95), s * .6, C.purple.withValues(alpha: .14));
  }

  void _paintStars(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    final p = Paint();
    final n = (size.width * size.height / 5200 * dense).clamp(8, 420).toInt();
    for (var i = 0; i < n; i++) {
      final o = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      final rad = rnd.nextDouble() * 1.25 + .25;
      p.color = Colors.white.withValues(alpha: rnd.nextDouble() * .55 + .12);
      canvas.drawCircle(o, rad, p);
    }
  }

  void _paintPlanet(Canvas canvas, Size size) {
    {
      final rad = size.width * 1.1;
      final c = Offset(size.width / 2, size.height + rad - size.height * .16);
      canvas.drawCircle(
        c,
        rad + 18,
        Paint()
          ..color = C.glow.withValues(alpha: .35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 34),
      );
      canvas.drawCircle(
        c,
        rad,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(0, -1),
            radius: .9,
            colors: [Color(0xFF5B6BFF), Color(0xFF26238A), Color(0xFF0B0A2C)],
            stops: [0, .18, .5],
          ).createShader(Rect.fromCircle(center: c, radius: rad)),
      );
      canvas.drawCircle(
        c,
        rad,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF9FB4FF).withValues(alpha: .7),
      );
    }
  }

  @override
  bool shouldRepaint(SpacePainter o) => o.planet != planet || o.seed != seed;
}

class SpaceBackground extends StatelessWidget {
  const SpaceBackground({super.key, required this.child, this.planet = false});
  final Widget child;
  final bool planet;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: SpacePainter(planet: planet)))),
        Positioned.fill(child: child),
      ],
    );
  }
}

// ------------------------------------------------------------------ basic pieces
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.padding = EdgeInsets.zero, this.radius = 20, this.alpha = .62});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: C.surface.withValues(alpha: alpha),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: C.line),
      ),
      child: child,
    );
  }
}

class GradientText extends StatelessWidget {
  const GradientText(this.text, {super.key, required this.style, this.gradient = gNeon});
  final String text;
  final TextStyle style;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (r) => gradient.createShader(Rect.fromLTWH(0, 0, r.width, r.height)),
      child: Text(text, style: style),
    );
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 30});
  final double size;
  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/logo.png', width: size, height: size, filterQuality: FilterQuality.medium);
}

class BrandTitle extends StatelessWidget {
  const BrandTitle({super.key, this.size = 20});
  final double size;
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Logo(size: size * 1.6),
          const SizedBox(width: 6),
          Text('Majra ', style: brand.copyWith(fontSize: size)),
          GradientText('Player', style: brand.copyWith(fontSize: size, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class GradientButton extends StatelessWidget {
  const GradientButton({super.key, required this.label, required this.onTap, this.icon, this.small = false});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: gPrimary,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: C.violet.withValues(alpha: .45), blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: small ? 16 : 22, vertical: small ? 9 : 13),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, color: Colors.white, size: small ? 18 : 20), const SizedBox(width: 6)],
                Text(label, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: small ? 14 : 15.5)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill({super.key, required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        gradient: selected ? gPrimary : null,
        color: selected ? null : C.surface.withValues(alpha: .8),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: selected ? Colors.transparent : C.line),
        boxShadow: selected ? [BoxShadow(color: C.violet.withValues(alpha: .4), blurRadius: 14)] : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
            child: Text(label,
                style: TextStyle(
                  color: selected ? Colors.white : C.text,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 14,
                )),
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.onAll, this.trailing});
  final String title;
  final VoidCallback? onAll;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
      child: Row(
        children: [
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.text)),
          const Spacer(),
          if (trailing != null) trailing!,
          if (onAll != null)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onAll,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(children: [
                  Text('عرض الكل', style: TextStyle(color: C.muted, fontSize: 13.5)),
                  Icon(Icons.chevron_left_rounded, color: C.muted, size: 20),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle, this.actions = const []});
  final IconData icon;
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [C.violet.withValues(alpha: .35), C.blue.withValues(alpha: .25)]),
                boxShadow: [BoxShadow(color: C.violet.withValues(alpha: .35), blurRadius: 40)],
              ),
              child: Icon(icon, size: 42, color: Colors.white),
            ),
            const SizedBox(height: 18),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!, textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontSize: 14.5, height: 1.5)),
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 20),
              Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: actions),
            ],
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ thumbnails
class MediaThumb extends StatelessWidget {
  const MediaThumb(this.item, {super.key, this.width, this.height, this.radius = 12, this.iconScale = .36});
  final MediaItem item;
  final double? width, height;
  final double radius;
  final double iconScale;

  @override
  Widget build(BuildContext context) {
    final t = app.thumbs[item.path];
    final art = ThumbArt(item: item, iconScale: iconScale);
    final child = t != null
        ? Image.file(File(t), fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, __, ___) => art)
        : art;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: width, height: height, child: child),
    );
  }
}

class ThumbArt extends StatelessWidget {
  const ThumbArt({super.key, required this.item, this.iconScale = .36});
  final MediaItem item;
  final double iconScale;

  @override
  Widget build(BuildContext context) {
    final h = fnv(item.path);
    final pal = artPalettes[h % artPalettes.length];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: pal),
      ),
      child: LayoutBuilder(builder: (context, c) {
        final s = math.min(c.maxWidth.isFinite ? c.maxWidth : 60, c.maxHeight.isFinite ? c.maxHeight : 60);
        return Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: SpacePainter(seed: h % 97, dense: .6, background: false)),
            Center(
              child: Icon(
                item.isUrl
                    ? Icons.wifi_tethering_rounded
                    : item.isVideo
                        ? Icons.movie_creation_rounded
                        : Icons.music_note_rounded,
                size: s * iconScale,
                color: Colors.white.withValues(alpha: .9),
                shadows: const [Shadow(color: Colors.black38, blurRadius: 12)],
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ------------------------------------------------------------------ animated bits
class EqBars extends StatefulWidget {
  const EqBars({super.key, this.active = true, this.size = 18, this.color = C.glow});
  final bool active;
  final double size;
  final Color color;
  @override
  State<EqBars> createState() => _EqBarsState();
}

class _EqBarsState extends State<EqBars> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void initState() {
    super.initState();
    if (widget.active) c.repeat();
  }

  @override
  void didUpdateWidget(EqBars old) {
    super.didUpdateWidget(old);
    if (widget.active && !c.isAnimating) c.repeat();
    if (!widget.active && c.isAnimating) c.stop();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: c,
      builder: (_, __) => CustomPaint(
        size: Size.square(widget.size),
        painter: _BarsPainter(c.value, widget.active, widget.color),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.t, this.active, this.color);
  final double t;
  final bool active;
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    const n = 4;
    final bw = s.width / (n * 1.7);
    final p = Paint()..color = color;
    for (var i = 0; i < n; i++) {
      final v = active ? .3 + .7 * (math.sin(t * math.pi * 2 + i * 1.4).abs()) : .3;
      final h = s.height * v;
      final x = i * bw * 1.7 + bw * .35;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, s.height - h, bw, h), Radius.circular(bw / 2)),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter o) => o.t != t || o.active != active;
}

class WaveLine extends StatefulWidget {
  const WaveLine({super.key, this.active = true, this.height = 80});
  final bool active;
  final double height;
  @override
  State<WaveLine> createState() => _WaveLineState();
}

class _WaveLineState extends State<WaveLine> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();

  @override
  void didUpdateWidget(WaveLine old) {
    super.didUpdateWidget(old);
    if (widget.active && !c.isAnimating) c.repeat();
    if (!widget.active && c.isAnimating) c.stop();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: c,
          builder: (_, __) => CustomPaint(painter: _WavePainter(c.value, widget.active)),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.t, this.active);
  final double t;
  final bool active;

  @override
  void paint(Canvas canvas, Size s) {
    final amp = active ? 1.0 : .35;
    final rect = Offset.zero & s;
    final layers = [
      (C.violet, .55, 1.0, 0.0),
      (C.blue, .45, 1.6, 1.2),
      (C.glow, .35, 2.3, 2.4),
    ];
    for (final (col, a, f, ph) in layers) {
      final path = Path();
      for (var x = 0.0; x <= s.width; x += 3) {
        final k = x / s.width;
        final env = math.sin(k * math.pi);
        final y = s.height / 2 +
            math.sin(k * math.pi * 2 * f * 2 + t * math.pi * 2 + ph) * s.height * .32 * env * amp +
            math.sin(k * math.pi * 7 + t * math.pi * 4) * s.height * .06 * env * amp;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final shader = LinearGradient(colors: [col.withValues(alpha: 0), col, col.withValues(alpha: 0)]).createShader(rect);
      canvas.drawPath(
        path,
        Paint()
          ..shader = shader
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = col.withValues(alpha: a * .5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawPath(
        path,
        Paint()
          ..shader = shader
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter o) => o.t != t || o.active != active;
}

// ------------------------------------------------------------------ play button & seek bar
class RingPlayButton extends StatelessWidget {
  const RingPlayButton({super.key, required this.playing, required this.onTap, this.size = 72, this.filled = false});
  final bool playing;
  final VoidCallback onTap;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(filled ? 0 : 2.6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const SweepGradient(colors: [C.violet, C.blue, C.glow, C.purple, C.violet]),
        boxShadow: [
          BoxShadow(color: C.violet.withValues(alpha: playing ? .6 : .35), blurRadius: size * .45, spreadRadius: 1),
          BoxShadow(color: C.glow.withValues(alpha: playing ? .25 : .1), blurRadius: size * .8),
        ],
      ),
      child: Material(
        shape: const CircleBorder(),
        color: filled ? Colors.transparent : const Color(0xFF0C0E2C),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: filled ? gPrimary : null),
            child: Center(
              child: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: size * .5),
            ),
          ),
        ),
      ),
    );
  }
}

class SeekBar extends StatefulWidget {
  const SeekBar({super.key, this.showTimes = true, this.height = 26, this.timesInline = false});
  final bool showTimes;
  final double height;
  final bool timesInline;
  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> {
  double? drag;

  @override
  Widget build(BuildContext context) {
    final p = app.player;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: StreamBuilder<Duration>(
        stream: p.stream.position,
        initialData: p.state.position,
        builder: (context, snap) {
          final dur = p.state.duration;
          final total = dur.inMilliseconds;
          final pos = snap.data ?? Duration.zero;
          final v = drag ?? (total > 0 ? (pos.inMilliseconds / total).clamp(0.0, 1.0) : 0.0);
          final shown = drag != null ? Duration(milliseconds: (drag! * total).round()) : pos;
          final bar = LayoutBuilder(builder: (context, c) {
            double ratio(Offset o) => (o.dx / c.maxWidth).clamp(0.0, 1.0);
            void commit(double r) {
              if (total > 0) p.seek(Duration(milliseconds: (r * total).round()));
            }

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (d) => setState(() => drag = ratio(d.localPosition)),
              onHorizontalDragUpdate: (d) => setState(() => drag = ratio(d.localPosition)),
              onHorizontalDragEnd: (_) {
                if (drag != null) commit(drag!);
                setState(() => drag = null);
              },
              onTapUp: (d) => commit(ratio(d.localPosition)),
              child: SizedBox(
                height: widget.height,
                width: double.infinity,
                child: CustomPaint(painter: _SeekPainter(v.toDouble(), drag != null)),
              ),
            );
          });
          if (!widget.showTimes) return bar;
          if (widget.timesInline) {
            return Row(children: [
              Text(fmtDur(shown), style: tsTime),
              const SizedBox(width: 12),
              Expanded(child: bar),
              const SizedBox(width: 12),
              Text(fmtDur(dur), style: tsTime),
            ]);
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              bar,
              Row(children: [Text(fmtDur(shown), style: tsTime), const Spacer(), Text(fmtDur(dur), style: tsTime)]),
            ],
          );
        },
      ),
    );
  }
}

class _SeekPainter extends CustomPainter {
  _SeekPainter(this.v, this.active);
  final double v;
  final bool active;

  @override
  void paint(Canvas c, Size s) {
    final y = s.height / 2;
    final h = active ? 6.0 : 4.0;
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, y - h / 2, s.width, h), Radius.circular(h)),
      Paint()..color = Colors.white.withValues(alpha: .14),
    );
    final w = s.width * v;
    if (w > 0) {
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(0, y - h / 2, w, h), Radius.circular(h)),
        Paint()..shader = const LinearGradient(colors: [C.violet, C.purple, C.blue]).createShader(Rect.fromLTWH(0, 0, s.width, h)),
      );
    }
    final r = active ? 8.0 : 6.5;
    final cx = math.max(r, math.min(s.width - r, w));
    c.drawCircle(
      Offset(cx, y),
      r + 4,
      Paint()
        ..color = C.purple.withValues(alpha: .45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    c.drawCircle(Offset(cx, y), r, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_SeekPainter o) => o.v != v || o.active != active;
}

// ------------------------------------------------------------------ list tiles
class MediaTile extends StatelessWidget {
  const MediaTile({super.key, required this.item, required this.onTap, this.current = false, this.trailing, this.progress});
  final MediaItem item;
  final VoidCallback onTap;
  final bool current;
  final Widget? trailing;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final dur = app.durations[item.path];
    final sub = [
      if (dur != null) fmtDur(Duration(milliseconds: dur)),
      item.ext,
      if (item.folder.isNotEmpty) item.folder,
    ].join('  •  ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: current ? C.surface2.withValues(alpha: .95) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            child: Row(
              children: [
                SizedBox(
                  width: item.isVideo ? 92 : 58,
                  height: 58,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MediaThumb(item, radius: 12),
                      if (progress != null && progress! > 0)
                        Positioned(
                          left: 6,
                          right: 6,
                          bottom: 5,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 3,
                              backgroundColor: Colors.black45,
                              color: C.glow,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: current ? Colors.white : C.text)),
                      const SizedBox(height: 4),
                      Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: tsMuted.copyWith(fontSize: 12.5)),
                    ],
                  ),
                ),
                if (current) Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: EqBars(active: app.playing)),
                if (app.favorites.contains(item.path))
                  const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: Icon(Icons.favorite_rounded, size: 16, color: C.red)),
                trailing ?? ItemMenu(item: item),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ItemMenu extends StatelessWidget {
  const ItemMenu({super.key, required this.item});
  final MediaItem item;

  @override
  Widget build(BuildContext context) {
    final fav = app.favorites.contains(item.path);
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert_rounded, color: C.muted),
      onSelected: (v) {
        switch (v) {
          case 'play':
            app.playItems([item], 0);
          case 'queue':
            app.enqueue(item);
            toast(context, 'اتضاف لقائمة التشغيل');
          case 'fav':
            app.toggleFav(item.path);
            toast(context, fav ? 'اتشال من المفضلة' : 'اتضاف للمفضلة');
          case 'remove':
            app.removeFromLibrary(item);
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: 'play', child: _MenuRow(Icons.play_arrow_rounded, 'تشغيل')),
        const PopupMenuItem(value: 'queue', child: _MenuRow(Icons.playlist_add_rounded, 'إضافة لقائمة التشغيل')),
        PopupMenuItem(value: 'fav', child: _MenuRow(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded, fav ? 'إزالة من المفضلة' : 'إضافة للمفضلة')),
        const PopupMenuItem(value: 'remove', child: _MenuRow(Icons.visibility_off_rounded, 'إخفاء من المكتبة')),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.label);
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Row(children: [Icon(icon, size: 20, color: C.muted), const SizedBox(width: 12), Text(label)]);
}
