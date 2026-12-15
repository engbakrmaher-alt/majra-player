import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart' show PlaylistMode;

import '../i18n.dart';
import '../state.dart';
import '../theme.dart';

// =================================================================== helpers
void toast(BuildContext context, String m) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 2)));
}

bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= 900;

Future<String?> inputDialog(BuildContext context, {required String title, String initial = '', String? hint, String? ok}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: C.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: TextField(
        controller: c,
        autofocus: true,
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: C.bg2,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        ),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'), style: const TextStyle(color: C.muted))),
        OrangeButton(label: ok ?? t('save'), small: true, onTap: () => Navigator.pop(ctx, c.text)),
      ],
    ),
  );
}

Future<void> openUrlDialog(BuildContext context) async {
  final url = await inputDialog(context, title: t('open_url'), hint: t('url_hint'), ok: t('play'));
  if (url != null && url.trim().isNotEmpty) await app.playPaths([url.trim()]);
}

void castSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: gOrange),
            child: const Icon(Icons.cast_rounded, color: Colors.white, size: 36),
          ),
          const SizedBox(height: 16),
          Text(t('cast'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(t('cast_sub'), textAlign: TextAlign.center, style: tsMuted.copyWith(fontSize: 14.5, height: 1.5)),
        ]),
      ),
    ),
  );
}

// =================================================================== backgrounds
void _glowStroke(Canvas c, Path p, Shader shader, {double core = 2.5, double glow = 14, double haze = 46, double hazeAlpha = .35}) {
  c.drawPath(
    p,
    Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = haze
      ..color = Colors.white.withValues(alpha: hazeAlpha)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, haze * .7),
  );
  c.drawPath(
    p,
    Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = glow
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, glow * .6),
  );
  c.drawPath(
    p,
    Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = core,
  );
}

/// The glowing orange/cyan wave scenery behind the home player block.
class WavePainter extends CustomPainter {
  WavePainter({this.bottomEdge = true});
  final bool bottomEdge;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final r = Offset.zero & s;
    c.drawRect(r, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0B1222), Color(0xFF0F1830), Color(0xFF111B36)]).createShader(r));

    // soft colour clouds
    void cloud(Offset o, double rad, Color col) => c.drawCircle(o, rad, Paint()..shader = RadialGradient(colors: [col, col.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: o, radius: rad)));
    cloud(Offset(w * .95, h * .22), w * .45, C.orange.withValues(alpha: .22));
    cloud(Offset(w * .02, h * .45), w * .4, C.orangeDeep.withValues(alpha: .16));
    cloud(Offset(w * .1, h * .72), w * .5, C.cyan.withValues(alpha: .12));
    cloud(Offset(w * .9, h * .66), w * .45, C.blue.withValues(alpha: .14));

    // orange ribbon top-right
    final o1 = Path()
      ..moveTo(w * .5, h * .34)
      ..cubicTo(w * .72, h * .36, w * .86, h * .27, w * 1.02, h * .17);
    _glowStroke(c, o1, const LinearGradient(colors: [Color(0x00FF7A1A), C.orange, C.amber]).createShader(r));
    // orange ribbon left
    final o2 = Path()
      ..moveTo(-w * .02, h * .38)
      ..cubicTo(w * .06, h * .44, w * .1, h * .5, w * .2, h * .52);
    _glowStroke(c, o2, const LinearGradient(colors: [C.amber, C.orange, Color(0x00FF7A1A)]).createShader(Rect.fromLTWH(0, 0, w * .25, h)), glow: 10, haze: 34);
    // cyan ribbons
    final c1 = Path()
      ..moveTo(-w * .02, h * .62)
      ..cubicTo(w * .2, h * .74, w * .5, h * .74, w * 1.02, h * .58);
    _glowStroke(c, c1, const LinearGradient(colors: [C.cyan, C.blue, Color(0x002F8BFF), C.cyan]).createShader(r), core: 2, glow: 10, haze: 36, hazeAlpha: .25);

    if (bottomEdge) {
      final edge = Path()
        ..moveTo(0, h * .82)
        ..cubicTo(w * .22, h * .86, w * .38, h * .99, w * .6, h * .985)
        ..cubicTo(w * .78, h * .98, w * .9, h * .9, w, h * .86);
      final fill = Path.from(edge)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      c.drawPath(fill, Paint()..color = C.bg);
      _glowStroke(c, edge, const LinearGradient(colors: [C.cyan, C.blue, C.purple, C.orange, C.amber]).createShader(r), core: 3, glow: 16, haze: 50, hazeAlpha: .4);
    }
  }

  @override
  bool shouldRepaint(WavePainter o) => o.bottomEdge != bottomEdge;
}

/// Calm background for secondary pages (purple/orange ribbon at the top).
class PagePainter extends CustomPainter {
  PagePainter({this.seed = 0});
  final int seed;
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final r = Offset.zero & s;
    c.drawRect(r, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0D1428), C.bg, Color(0xFF0A0B1C)]).createShader(r));
    void cloud(Offset o, double rad, Color col) => c.drawCircle(o, rad, Paint()..shader = RadialGradient(colors: [col, col.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: o, radius: rad)));
    cloud(Offset(w * .9, 40), w * .5, C.purple.withValues(alpha: .18));
    cloud(Offset(w * .05, h * .35), w * .45, C.orange.withValues(alpha: .08));
    cloud(Offset(w * .8, h * .95), w * .55, C.pink.withValues(alpha: .08));
    final top = math.min(220.0, h * .3);
    final p = Path()
      ..moveTo(-10, top * .7)
      ..cubicTo(w * .3, top * 1.05, w * .62, top * .2, w + 10, top * .55);
    _glowStroke(c, p, const LinearGradient(colors: [C.pink, C.purple, C.blue]).createShader(r), core: 1.6, glow: 8, haze: 40, hazeAlpha: .22);
  }

  @override
  bool shouldRepaint(PagePainter o) => false;
}

class PageBackground extends StatelessWidget {
  const PageBackground({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: PagePainter()))),
        Positioned.fill(child: child),
      ]);
}

// =================================================================== basic pieces
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.padding = EdgeInsets.zero, this.radius = 22, this.color, this.border});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? C.surface.withValues(alpha: .72),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border ?? C.line),
      ),
      child: child,
    );
  }
}

/// Container with a thin glowing gradient border (like the mockup's cards).
class GlowBorder extends StatelessWidget {
  const GlowBorder({super.key, required this.child, this.radius = 26, this.width = 1.6, this.gradient = gBorder, this.glow = true});
  final Widget child;
  final double radius, width;
  final Gradient gradient;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(width),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: gradient,
        boxShadow: glow
            ? [
                BoxShadow(color: C.orange.withValues(alpha: .25), blurRadius: 26, offset: const Offset(-6, 4)),
                BoxShadow(color: C.blue.withValues(alpha: .25), blurRadius: 26, offset: const Offset(6, 4)),
              ]
            : null,
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(radius - width), child: child),
    );
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 44});
  final double size;
  @override
  Widget build(BuildContext context) => Image.asset('assets/logo.png', width: size, height: size, filterQuality: FilterQuality.medium);
}

class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Logo(size: compact ? 36 : 50),
      const SizedBox(width: 10),
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Majra Player', style: brand(compact ? 19 : 24)),
          if (!compact) ...[
            const SizedBox(height: 2),
            Text(t('tagline'), style: const TextStyle(color: Color(0xFFD9DEEA), fontSize: 13.5)),
          ],
        ],
      ),
    ]);
  }
}

class OrangeButton extends StatelessWidget {
  const OrangeButton({super.key, required this.label, required this.onTap, this.icon, this.small = false});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: gOrange,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: C.orange.withValues(alpha: .45), blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: small ? 16 : 22, vertical: small ? 9 : 13),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, color: Colors.white, size: small ? 18 : 20), const SizedBox(width: 6)],
              Text(label, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: small ? 14 : 15.5)),
            ]),
          ),
        ),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({super.key, required this.label, required this.onTap, this.icon});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: C.surface.withValues(alpha: .8),
      shape: const StadiumBorder(side: BorderSide(color: C.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 19), const SizedBox(width: 6)],
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}

/// The Music / Video / Podcasts / Radio pill bar.
class SegTabs extends StatelessWidget {
  const SegTabs({super.key, required this.items, required this.selected, required this.onSelect, this.height = 54});
  final List<(IconData, String)> items;
  final int selected;
  final ValueChanged<int> onSelect;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF141C33).withValues(alpha: .85),
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(color: Colors.white.withValues(alpha: .14)),
      ),
      child: Row(children: [
        for (var i = 0; i < items.length; i++)
          Expanded(
            flex: i == selected ? 13 : 11,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                decoration: i == selected
                    ? BoxDecoration(
                        gradient: gOrange,
                        borderRadius: BorderRadius.circular(height / 2),
                        boxShadow: [BoxShadow(color: C.orange.withValues(alpha: .55), blurRadius: 18)],
                      )
                    : const BoxDecoration(),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(items[i].$1, size: 21, color: Colors.white),
                      const SizedBox(width: 7),
                      Text(items[i].$2, style: TextStyle(fontSize: 15, fontWeight: i == selected ? FontWeight.w700 : FontWeight.w500, color: Colors.white)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill({super.key, required this.label, required this.selected, required this.onTap, this.icon});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        gradient: selected ? gOrange : null,
        color: selected ? null : C.surface.withValues(alpha: .85),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: selected ? Colors.transparent : C.line),
        boxShadow: selected ? [BoxShadow(color: C.orange.withValues(alpha: .4), blurRadius: 14)] : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, size: 17, color: Colors.white), const SizedBox(width: 6)],
              Text(label, style: TextStyle(color: Colors.white, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, fontSize: 14)),
            ]),
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.icon, this.onAll, this.trailing, this.iconBg = false});
  final String title;
  final IconData? icon;
  final VoidCallback? onAll;
  final Widget? trailing;
  final bool iconBg;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 20, 2, 12),
      child: Row(children: [
        if (icon != null) ...[
          iconBg
              ? Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(shape: BoxShape.circle, gradient: gOrange),
                  child: Icon(icon, size: 19, color: Colors.white),
                )
              : ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (r) => gOrange.createShader(r),
                  child: Icon(icon, size: 28),
                ),
          const SizedBox(width: 10),
        ],
        Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700))),
        if (trailing != null) trailing!,
        if (onAll != null)
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(children: [
                Text(t('view_all'), style: const TextStyle(color: Color(0xFFD9DEEA), fontSize: 14)),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right_rounded, color: Color(0xFFD9DEEA), size: 20),
              ]),
            ),
          ),
      ]),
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
        padding: const EdgeInsets.all(26),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [C.orange.withValues(alpha: .35), C.blue.withValues(alpha: .25)]),
              boxShadow: [BoxShadow(color: C.orange.withValues(alpha: .3), blurRadius: 40)],
            ),
            child: Icon(icon, size: 40, color: Colors.white),
          ),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!, textAlign: TextAlign.center, style: tsMuted.copyWith(fontSize: 14, height: 1.5)),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 18),
            Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: actions),
          ],
        ]),
      ),
    );
  }
}

class Loading extends StatelessWidget {
  const Loading({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator(strokeWidth: 2.5)));
}

class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => EmptyState(
        icon: Icons.wifi_off_rounded,
        title: t('offline'),
        actions: [OrangeButton(label: t('retry'), icon: Icons.refresh_rounded, small: true, onTap: onRetry)],
      );
}

// =================================================================== artwork
class GradientArt extends StatelessWidget {
  const GradientArt({super.key, required this.seed, required this.icon, this.iconScale = .34});
  final String seed;
  final IconData icon;
  final double iconScale;

  @override
  Widget build(BuildContext context) {
    final h = fnv(seed);
    final pal = artPalettes[h % artPalettes.length];
    return DecoratedBox(
      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: pal)),
      child: LayoutBuilder(builder: (context, c) {
        final s = math.min(c.maxWidth.isFinite ? c.maxWidth : 60, c.maxHeight.isFinite ? c.maxHeight : 60);
        return Stack(fit: StackFit.expand, children: [
          CustomPaint(painter: _ArtWaves(h)),
          Center(child: Icon(icon, size: s * iconScale, color: Colors.white.withValues(alpha: .92), shadows: const [Shadow(color: Colors.black38, blurRadius: 14)])),
        ]);
      }),
    );
  }
}

class _ArtWaves extends CustomPainter {
  _ArtWaves(this.seed);
  final int seed;
  @override
  void paint(Canvas c, Size s) {
    final rnd = math.Random(seed);
    for (var i = 0; i < 3; i++) {
      final y = s.height * (.45 + rnd.nextDouble() * .4);
      final p = Path()
        ..moveTo(0, y)
        ..cubicTo(s.width * .3, y - s.height * .25 * rnd.nextDouble(), s.width * .6, y + s.height * .2, s.width, y - s.height * .1)
        ..lineTo(s.width, s.height)
        ..lineTo(0, s.height)
        ..close();
      c.drawPath(p, Paint()..color = Colors.black.withValues(alpha: .12 + i * .05));
    }
    final p = Paint()..color = Colors.white.withValues(alpha: .5);
    for (var i = 0; i < 14; i++) {
      c.drawCircle(Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height * .5), rnd.nextDouble() * 1.2 + .3, p);
    }
  }

  @override
  bool shouldRepaint(_ArtWaves o) => o.seed != seed;
}

class NetArt extends StatelessWidget {
  const NetArt({super.key, required this.url, required this.seed, required this.icon, this.iconScale = .34, this.fit = BoxFit.cover});
  final String url, seed;
  final IconData icon;
  final double iconScale;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) {
    final fallback = GradientArt(seed: seed, icon: icon, iconScale: iconScale);
    if (url.isEmpty || !url.startsWith('http')) return fallback;
    return Image.network(
      url,
      fit: fit,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => fallback,
      loadingBuilder: (context, child, p) => p == null ? child : fallback,
    );
  }
}

IconData iconFor(MediaItem m) => m.isLive
    ? Icons.radio_rounded
    : m.isPodcast
        ? Icons.mic_rounded
        : m.isVideo
            ? Icons.movie_creation_rounded
            : Icons.music_note_rounded;

/// Artwork for any media item: cover tag → captured frame → remote art → gradient.
class MediaArt extends StatelessWidget {
  const MediaArt(this.item, {super.key, this.iconScale = .34});
  final MediaItem item;
  final double iconScale;

  @override
  Widget build(BuildContext context) {
    final fallback = GradientArt(seed: item.path, icon: iconFor(item), iconScale: iconScale);
    final local = item.meta?.cover ?? app.thumbs[item.path];
    if (local != null) {
      return Image.file(File(local), fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, __, ___) => fallback);
    }
    final r = item.remote;
    if (r != null && r.art.isNotEmpty) {
      return Container(
        color: const Color(0xFF101828),
        child: NetArt(url: r.art, seed: item.path, icon: iconFor(item), iconScale: iconScale, fit: item.isLive ? BoxFit.contain : BoxFit.cover),
      );
    }
    return fallback;
  }
}

class MediaThumb extends StatelessWidget {
  const MediaThumb(this.item, {super.key, this.width, this.height, this.radius = 12});
  final MediaItem item;
  final double? width, height;
  final double radius;
  @override
  Widget build(BuildContext context) =>
      ClipRRect(borderRadius: BorderRadius.circular(radius), child: SizedBox(width: width, height: height, child: MediaArt(item)));
}

// =================================================================== player pieces
class PlayRing extends StatelessWidget {
  const PlayRing({super.key, required this.playing, required this.onTap, this.size = 80, this.filled = false});
  final bool playing;
  final VoidCallback onTap;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(filled ? 0 : size * .045),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const SweepGradient(colors: [C.amber, C.orange, C.orangeDeep, C.orange, C.amber]),
        boxShadow: [
          BoxShadow(color: C.orange.withValues(alpha: playing ? .75 : .45), blurRadius: size * .4, spreadRadius: 1),
          BoxShadow(color: C.orangeDeep.withValues(alpha: .35), blurRadius: size * .9),
        ],
      ),
      child: Material(
        shape: const CircleBorder(),
        color: filled ? Colors.transparent : const Color(0xFF1A1210),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: filled
                  ? gOrange
                  : RadialGradient(colors: [const Color(0xFF3A1A08), const Color(0xFF120C0A).withValues(alpha: .95)]),
            ),
            child: Center(child: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: size * .5)),
          ),
        ),
      ),
    );
  }
}

class SquareGlassButton extends StatelessWidget {
  const SquareGlassButton({super.key, required this.icon, required this.onTap, this.size = 58, this.tooltip});
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final String? tooltip;
  @override
  Widget build(BuildContext context) {
    final b = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF16213A).withValues(alpha: .85),
        borderRadius: BorderRadius.circular(size * .32),
        border: Border.all(color: C.cyan.withValues(alpha: .35)),
        boxShadow: [BoxShadow(color: C.cyan.withValues(alpha: .15), blurRadius: 14)],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(borderRadius: BorderRadius.circular(size * .32), onTap: onTap, child: Icon(icon, size: size * .48, color: Colors.white)),
      ),
    );
    return tooltip == null ? b : Tooltip(message: tooltip!, child: b);
  }
}

/// Animated spectrum bars, orange → cyan (decorative visualiser).
class Waveform extends StatefulWidget {
  const Waveform({super.key, required this.active, this.height = 50, this.bars = 64});
  final bool active;
  final double height;
  final int bars;
  @override
  State<Waveform> createState() => _WaveformState();
}

class _WaveformState extends State<Waveform> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 3));

  @override
  void initState() {
    super.initState();
    if (widget.active) c.repeat();
  }

  @override
  void didUpdateWidget(Waveform old) {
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
        child: AnimatedBuilder(animation: c, builder: (_, __) => CustomPaint(painter: _SpectrumPainter(c.value, widget.active, widget.bars))),
      ),
    );
  }
}

class _SpectrumPainter extends CustomPainter {
  _SpectrumPainter(this.t, this.active, this.n);
  final double t;
  final bool active;
  final int n;

  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    final shader = const LinearGradient(colors: [C.orangeDeep, C.orange, C.amber, C.cyan, C.blue]).createShader(r);
    final bw = s.width / n;
    final p = Paint()..shader = shader;
    final glow = Paint()
      ..shader = shader
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    for (var i = 0; i < n; i++) {
      final k = i / n;
      // envelope: two humps like the mockup
      final env = .25 + .75 * math.max(math.exp(-math.pow((k - .3) / .14, 2)), .85 * math.exp(-math.pow((k - .68) / .16, 2)));
      final wob = active ? (.45 + .55 * (math.sin(t * math.pi * 2 * (1.5 + (i % 5) * .3) + i * .9).abs())) : .35;
      final h = math.max(2.0, s.height * env * wob);
      final rect = RRect.fromRectAndRadius(Rect.fromLTWH(i * bw + bw * .22, s.height - h, bw * .56, h), Radius.circular(bw));
      if (i % 2 == 0) c.drawRRect(rect, glow);
      c.drawRRect(rect, p);
    }
  }

  @override
  bool shouldRepaint(_SpectrumPainter o) => o.t != t || o.active != active;
}

class EqBars extends StatefulWidget {
  const EqBars({super.key, this.active = true, this.size = 18, this.color = C.orange});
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
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, __) => CustomPaint(size: Size.square(widget.size), painter: _BarsPainter(c.value, widget.active, widget.color)),
      );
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
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(i * bw * 1.7 + bw * .35, s.height - h, bw, h), Radius.circular(bw / 2)), p);
    }
  }

  @override
  bool shouldRepaint(_BarsPainter o) => o.t != t || o.active != active;
}

class SeekBar extends StatefulWidget {
  const SeekBar({super.key, this.showTimes = true, this.height = 28});
  final bool showTimes;
  final double height;
  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> {
  double? drag;

  @override
  Widget build(BuildContext context) {
    final p = app.player;
    final live = app.current?.isLive ?? false;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: StreamBuilder<Duration>(
        stream: p.stream.position,
        initialData: p.state.position,
        builder: (context, snap) {
          final dur = p.state.duration;
          final total = live ? 0 : dur.inMilliseconds;
          final pos = snap.data ?? Duration.zero;
          final v = drag ?? (total > 0 ? (pos.inMilliseconds / total).clamp(0.0, 1.0) : (live ? 1.0 : 0.0));
          final shown = drag != null ? Duration(milliseconds: (drag! * total).round()) : pos;
          final bar = LayoutBuilder(builder: (context, c) {
            double ratio(Offset o) => (o.dx / c.maxWidth).clamp(0.0, 1.0);
            void commit(double r) {
              if (total > 0) p.seek(Duration(milliseconds: (r * total).round()));
            }

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: total > 0 ? (d) => setState(() => drag = ratio(d.localPosition)) : null,
              onHorizontalDragUpdate: total > 0 ? (d) => setState(() => drag = ratio(d.localPosition)) : null,
              onHorizontalDragEnd: total > 0
                  ? (_) {
                      if (drag != null) commit(drag!);
                      setState(() => drag = null);
                    }
                  : null,
              onTapUp: (d) => commit(ratio(d.localPosition)),
              child: SizedBox(height: widget.height, width: double.infinity, child: CustomPaint(painter: _SeekPainter(v.toDouble(), drag != null, live))),
            );
          });
          if (!widget.showTimes) return bar;
          return Row(children: [
            SizedBox(width: 52, child: Text(fmtDur(shown), style: tsTime)),
            Expanded(child: bar),
            SizedBox(
              width: 58,
              child: live
                  ? Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(8)),
                        child: Text(t('live'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                    )
                  : Text(fmtDur(dur), textAlign: TextAlign.right, style: tsTime),
            ),
          ]);
        },
      ),
    );
  }
}

class _SeekPainter extends CustomPainter {
  _SeekPainter(this.v, this.active, this.live);
  final double v;
  final bool active, live;

  @override
  void paint(Canvas c, Size s) {
    final y = s.height / 2;
    final h = active ? 7.0 : 5.0;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, y - h / 2, s.width, h), Radius.circular(h)), Paint()..color = const Color(0xFF3A4560));
    final w = s.width * v;
    if (w > 0) {
      final rect = RRect.fromRectAndRadius(Rect.fromLTWH(0, y - h / 2, w, h), Radius.circular(h));
      final sh = const LinearGradient(colors: [C.orangeDeep, C.orange, C.amber]).createShader(Rect.fromLTWH(0, 0, math.max(w, 1), h));
      c.drawRRect(rect, Paint()
        ..shader = sh
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      c.drawRRect(rect, Paint()..shader = sh);
    }
    if (live) return;
    final r = active ? 12.0 : 10.0;
    final cx = math.max(r, math.min(s.width - r, w));
    c.drawCircle(Offset(cx, y), r + 4, Paint()
      ..color = Colors.white.withValues(alpha: .35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    c.drawCircle(Offset(cx, y), r, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_SeekPainter o) => o.v != v || o.active != active || o.live != live;
}

/// shuffle · prev · ring · next · repeat
class TransportControls extends StatelessWidget {
  const TransportControls({super.key, this.ring = 84});
  final double ring;
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        IconButton(onPressed: app.toggleShuffle, iconSize: 30, icon: Icon(Icons.shuffle_rounded, color: app.shuffle ? C.orange : Colors.white)),
        IconButton(onPressed: app.previous, iconSize: 44, icon: const Icon(Icons.skip_previous_rounded, color: Colors.white)),
        PlayRing(playing: app.playing, onTap: app.playPause, size: ring),
        IconButton(onPressed: app.next, iconSize: 44, icon: const Icon(Icons.skip_next_rounded, color: Colors.white)),
        IconButton(
          onPressed: app.cycleMode,
          iconSize: 30,
          icon: Icon(app.mode == PlaylistMode.single ? Icons.repeat_one_rounded : Icons.repeat_rounded, color: app.mode == PlaylistMode.none ? Colors.white : C.orange),
        ),
      ]),
    );
  }
}

// =================================================================== cover flow (hero carousel)
class CoverFlow extends StatefulWidget {
  const CoverFlow({super.key, required this.count, required this.builder, required this.onTapCenter, this.height = 300, this.initial = 0});
  final int count;
  final Widget Function(BuildContext context, int index, bool center) builder;
  final ValueChanged<int> onTapCenter;
  final double height;
  final int initial;
  @override
  State<CoverFlow> createState() => _CoverFlowState();
}

class _CoverFlowState extends State<CoverFlow> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController.unbounded(vsync: this, value: widget.initial.toDouble());
  double cardW = 260;

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  void _to(int i) {
    a.animateTo(i.clamp(0, widget.count - 1).toDouble(), duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(builder: (context, box) {
        final W = box.maxWidth;
        final H = widget.height;
        cardW = math.min(W * .58, H * 1.12);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (_) => a.stop(),
          onHorizontalDragUpdate: (d) => a.value = (a.value - d.delta.dx / (cardW * .7)).clamp(-.4, widget.count - .6),
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            var target = a.value.round();
            if (v.abs() > 300) target = (a.value - v.sign * .5).round();
            _to(target);
          },
          child: SizedBox(
            height: H,
            width: W,
            child: AnimatedBuilder(
              animation: a,
              builder: (context, _) {
                final pos = a.value;
                final idx = <int>[
                  for (var i = (pos - 3).floor(); i <= (pos + 3).ceil(); i++)
                    if (i >= 0 && i < widget.count) i
                ]..sort((x, y) => (y - pos).abs().compareTo((x - pos).abs()));
                return Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    for (final i in idx) _card(context, i, pos, H),
                  ],
                );
              },
            ),
          ),
        );
      }),
    );
  }

  Widget _card(BuildContext context, int i, double pos, double H) {
    final o = i - pos;
    final ab = o.abs();
    final scale = 1 - .2 * math.min(ab, 1.0) - .1 * math.max(0.0, math.min(ab - 1, 1.0));
    final dx = o.sign * (math.min(ab, 1.0) * cardW * .58 + math.max(0.0, ab - 1) * cardW * .2);
    final opacity = (1 - math.max(0.0, ab - 1.6)).clamp(0.0, 1.0).toDouble();
    final center = ab < .5;
    final m = Matrix4.identity()
      ..setEntry(3, 2, .0012)
      // ignore: deprecated_member_use
      ..translate(dx, 0.0, 0.0)
      ..rotateY(-o.clamp(-1.2, 1.2).toDouble() * .32)
      // ignore: deprecated_member_use
      ..scale(scale, scale, 1.0);
    return Opacity(
      opacity: opacity,
      child: Transform(
        alignment: Alignment.center,
        transform: m,
        child: GestureDetector(
          onTap: () => center ? widget.onTapCenter(i) : _to(i),
          child: SizedBox(width: cardW, height: H, child: widget.builder(context, i, center)),
        ),
      ),
    );
  }
}

// =================================================================== cards & tiles
class LibCard extends StatelessWidget {
  const LibCard({super.key, required this.icon, required this.label, required this.count, required this.tint, required this.onTap, this.iconColor});
  final IconData icon;
  final String label, count;
  final Color tint;
  final Color? iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [tint.withValues(alpha: .55), tint.withValues(alpha: .18), const Color(0xFF111A2E)]),
        border: Border.all(color: tint.withValues(alpha: .65), width: 1.2),
        boxShadow: [BoxShadow(color: tint.withValues(alpha: .28), blurRadius: 16)],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 34, color: iconColor ?? Colors.white, shadows: [Shadow(color: (iconColor ?? tint).withValues(alpha: .7), blurRadius: 14)]),
              const SizedBox(height: 8),
              FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Colors.white))),
              const SizedBox(height: 2),
              FittedBox(fit: BoxFit.scaleDown, child: Text(count, style: const TextStyle(fontSize: 12, color: Color(0xFFD2D7E6)))),
            ]),
          ),
        ),
      ),
    );
  }
}

class ContinueCard extends StatelessWidget {
  const ContinueCard({super.key, required this.item, required this.width, required this.onTap, this.progress});
  final MediaItem item;
  final double width;
  final double? progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final d = item.duration;
    final sub = item.isPodcast
        ? item.subtitle
        : item.isLive
            ? t('station')
            : item.isVideo
                ? (item.folder.isNotEmpty ? item.folder : t('movie'))
                : (item.artist.isNotEmpty ? item.artist : t('song'));
    return SizedBox(
      width: width,
      child: GestureDetector(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          GlowBorder(
            radius: 16,
            width: 1,
            glow: false,
            gradient: LinearGradient(colors: [Colors.white.withValues(alpha: .25), Colors.white.withValues(alpha: .08)]),
            child: AspectRatio(
              aspectRatio: 1.75,
              child: Stack(fit: StackFit.expand, children: [
                MediaArt(item, iconScale: .3),
                Center(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withValues(alpha: .45), border: Border.all(color: Colors.white38)),
                    child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 26),
                  ),
                ),
                if (d != null)
                  PositionedDirectional(
                    end: 7,
                    bottom: 9,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: .65), borderRadius: BorderRadius.circular(7)),
                      child: Text(fmtDur(d), style: tsTime.copyWith(fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ),
                if (progress != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Container(
                        height: 4,
                        color: Colors.white.withValues(alpha: .2),
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: progress!.clamp(0.02, 1.0),
                          child: Container(decoration: const BoxDecoration(gradient: gOrangeH)),
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                const SizedBox(height: 2),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: tsMuted.copyWith(fontSize: 12.5)),
              ]),
            ),
            SizedBox(width: 26, height: 30, child: ItemMenu(item: item, small: true)),
          ]),
        ]),
      ),
    );
  }
}

class MediaTile extends StatelessWidget {
  const MediaTile({super.key, required this.item, required this.onTap, this.current = false, this.trailing, this.progress, this.playlist});
  final MediaItem item;
  final VoidCallback onTap;
  final bool current;
  final Widget? trailing;
  final double? progress;
  final String? playlist;

  @override
  Widget build(BuildContext context) {
    final d = item.duration;
    final sub = [
      if (item.subtitle.isNotEmpty) item.subtitle,
      if (d != null) fmtDur(d),
      if (!item.isUrl) item.ext,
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
            child: Row(children: [
              SizedBox(
                width: item.isVideo ? 96 : 58,
                height: 58,
                child: Stack(fit: StackFit.expand, children: [
                  MediaThumb(item, radius: 12),
                  if (progress != null && progress! > 0)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                        child: LinearProgressIndicator(value: progress, minHeight: 3, backgroundColor: Colors.black45, color: C.orange),
                      ),
                    ),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: current ? C.orange : C.text)),
                  const SizedBox(height: 4),
                  Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: tsMuted.copyWith(fontSize: 12.5)),
                ]),
              ),
              if (current) Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: EqBars(active: app.playing)),
              if (app.favorites.contains(item.path))
                const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: Icon(Icons.favorite_rounded, size: 16, color: C.red)),
              trailing ?? ItemMenu(item: item, playlist: playlist),
            ]),
          ),
        ),
      ),
    );
  }
}

Future<void> pickPlaylist(BuildContext context, MediaItem item) async {
  final names = app.playlists.keys.toList();
  final chosen = await showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: ListView(shrinkWrap: true, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
          child: Text(t('add_to_playlist'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        ),
        ListTile(
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(gradient: gOrange, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.add_rounded, color: Colors.white),
          ),
          title: Text(t('new_playlist'), style: const TextStyle(fontWeight: FontWeight.w700)),
          onTap: () => Navigator.pop(ctx, '\u0000new'),
        ),
        for (final n in names)
          ListTile(
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: cardTints[2].withValues(alpha: .35), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.queue_music_rounded, color: Colors.white),
            ),
            title: Text(n),
            subtitle: Text(tf('n_items', [app.playlists[n]!.length]), style: tsMuted),
            onTap: () => Navigator.pop(ctx, n),
          ),
        const SizedBox(height: 12),
      ]),
    ),
  );
  if (chosen == null || !context.mounted) return;
  var name = chosen;
  if (chosen == '\u0000new') {
    final n = await inputDialog(context, title: t('new_playlist'), hint: t('playlist_name'), ok: t('create'));
    if (n == null || n.trim().isEmpty) return;
    name = n.trim();
    app.createPlaylist(name);
  }
  app.addToPlaylist(name, item.path);
  if (context.mounted) toast(context, tf('added_to_playlist', [name]));
}

class ItemMenu extends StatelessWidget {
  const ItemMenu({super.key, required this.item, this.small = false, this.playlist});
  final MediaItem item;
  final bool small;
  final String? playlist;

  @override
  Widget build(BuildContext context) {
    final fav = app.favorites.contains(item.path);
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      iconSize: small ? 20 : 24,
      icon: const Icon(Icons.more_vert_rounded, color: Color(0xFFD9DEEA)),
      onSelected: (v) {
        switch (v) {
          case 'play':
            app.playItems([item], 0);
          case 'queue':
            app.enqueue(item);
            toast(context, t('added_to_queue'));
          case 'pl':
            pickPlaylist(context, item);
          case 'fav':
            app.toggleFav(item.path);
          case 'unpl':
            if (playlist != null) app.removeFromPlaylist(playlist!, item.path);
          case 'hide':
            app.removeFromLibrary(item);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'play', child: _MenuRow(Icons.play_arrow_rounded, t('play'))),
        PopupMenuItem(value: 'queue', child: _MenuRow(Icons.queue_rounded, t('add_to_queue'))),
        PopupMenuItem(value: 'pl', child: _MenuRow(Icons.playlist_add_rounded, t('add_to_playlist'))),
        PopupMenuItem(value: 'fav', child: _MenuRow(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded, fav ? t('remove_fav') : t('add_fav'))),
        if (playlist != null) PopupMenuItem(value: 'unpl', child: _MenuRow(Icons.playlist_remove_rounded, t('remove'))),
        if (!item.isUrl && playlist == null) PopupMenuItem(value: 'hide', child: _MenuRow(Icons.visibility_off_rounded, t('hide'))),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.label);
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Row(children: [Icon(icon, size: 20, color: C.muted), const SizedBox(width: 12), Flexible(child: Text(label))]);
}

class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.hint, required this.onChanged, this.initial = '', this.onSubmitted, this.autofocus = false});
  final String hint, initial;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final TextEditingController c = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: c,
      autofocus: widget.autofocus,
      onChanged: (v) {
        setState(() {});
        widget.onChanged(v);
      },
      onSubmitted: widget.onSubmitted,
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 15.5),
      decoration: InputDecoration(
        isDense: true,
        hintText: widget.hint,
        hintStyle: const TextStyle(color: C.muted),
        prefixIcon: const Icon(Icons.search_rounded, color: C.muted, size: 22),
        suffixIcon: c.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded, size: 19, color: C.muted),
                onPressed: () {
                  c.clear();
                  setState(() {});
                  widget.onChanged('');
                },
              ),
        filled: true,
        fillColor: const Color(0xFF141C33).withValues(alpha: .85),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: C.line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: C.line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: C.orange, width: 1.4)),
      ),
    );
  }
}

/// Standard secondary page frame: background + header row with back button.
class SubPage extends StatelessWidget {
  const SubPage({super.key, required this.title, required this.child, this.actions = const [], this.subtitle});
  final String title;
  final String? subtitle;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: PageBackground(
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 10, 4),
              child: Row(children: [
                IconButton(onPressed: () => Navigator.maybePop(context), icon: const BackButtonIcon()),
                const SizedBox(width: 2),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    if (subtitle != null) Text(subtitle!, style: tsMuted),
                  ]),
                ),
                ...actions,
              ]),
            ),
            Expanded(child: child),
          ]),
        ),
      ),
    );
  }
}

class RoundIcon extends StatelessWidget {
  const RoundIcon({super.key, required this.icon, required this.onTap, this.tooltip, this.active = false});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool active;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 6),
      child: Material(
        color: active ? C.orange : C.surface.withValues(alpha: .85),
        shape: const CircleBorder(side: BorderSide(color: C.line)),
        child: IconButton(onPressed: onTap, icon: Icon(icon, size: 21), tooltip: tooltip),
      ),
    );
  }
}
