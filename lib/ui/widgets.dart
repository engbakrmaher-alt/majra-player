import 'dart:async';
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

/// Pixel width to decode an image at, so big covers don't eat memory.
int decodeWidth(BuildContext context, double logical) => (logical * MediaQuery.devicePixelRatioOf(context)).clamp(64, 1400).round();

Future<String?> inputDialog(BuildContext context, {required String title, String initial = '', String? hint, String? ok}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: C.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: C.text)),
      content: TextField(
        controller: c,
        autofocus: true,
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: C.surface2,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        ),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'), style: const TextStyle(color: C.muted))),
        GreenButton(label: ok ?? t('save'), small: true, onTap: () => Navigator.pop(ctx, c.text)),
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
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: gGreen),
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
/// Soft mint waves on white (no blur filters, so it costs almost nothing to draw).
class WavePainter extends CustomPainter {
  WavePainter({this.bottomEdge = true});
  final bool bottomEdge;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final r = Offset.zero & s;
    c.drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFFFFF), Color(0xFFF2FAF5), C.bg])
              .createShader(r));

    Path wave(double y, double a, double b) => Path()
      ..moveTo(0, h * y)
      ..cubicTo(w * .25, h * (y - a), w * .55, h * (y + b), w, h * (y - a * .6))
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    c.drawPath(wave(.30, .08, .06), Paint()..color = C.green.withValues(alpha: .05));
    c.drawPath(wave(.48, .06, .08), Paint()..color = C.green.withValues(alpha: .05));
    c.drawPath(wave(.70, .05, .05), Paint()..color = C.greenLight.withValues(alpha: .06));

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = C.green.withValues(alpha: .22);
    final l1 = Path()
      ..moveTo(0, h * .22)
      ..cubicTo(w * .3, h * .12, w * .6, h * .34, w, h * .18);
    final l2 = Path()
      ..moveTo(0, h * .58)
      ..cubicTo(w * .28, h * .5, w * .62, h * .7, w, h * .52);
    c.drawPath(l1, stroke);
    c.drawPath(l2, stroke..color = C.green.withValues(alpha: .14));
  }

  @override
  bool shouldRepaint(WavePainter o) => o.bottomEdge != bottomEdge;
}

/// Calm background for secondary pages.
class PagePainter extends CustomPainter {
  PagePainter({this.seed = 0});
  final int seed;
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final r = Offset.zero & s;
    c.drawRect(r, Paint()..color = C.bg);
    final top = math.min(240.0, h * .32);
    final p = Path()
      ..moveTo(0, top * .55)
      ..cubicTo(w * .3, top * .95, w * .62, top * .15, w, top * .5)
      ..lineTo(w, 0)
      ..lineTo(0, 0)
      ..close();
    c.drawPath(p, Paint()..color = C.green.withValues(alpha: .06));
    final line = Path()
      ..moveTo(0, top * .7)
      ..cubicTo(w * .3, top * 1.08, w * .62, top * .3, w, top * .66);
    c.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = C.green.withValues(alpha: .18));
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
  const Glass({super.key, required this.child, this.padding = EdgeInsets.zero, this.radius = 22, this.color, this.border, this.shadow = true});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? border;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? C.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border ?? C.line),
        boxShadow: shadow ? softShadow : null,
      ),
      child: child,
    );
  }
}

/// White card with a thin border and a soft shadow, children clipped to its corners.
class GlowBorder extends StatelessWidget {
  const GlowBorder({super.key, required this.child, this.radius = 26, this.width = 1, this.gradient, this.glow = true, this.color});
  final Widget child;
  final double radius, width;
  final Gradient? gradient;
  final bool glow;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(width),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: gradient,
        color: gradient == null ? (color ?? C.line) : null,
        boxShadow: glow ? softShadow : null,
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(radius - width), child: child),
    );
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 44});
  final double size;
  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/logo.png', width: size, height: size, cacheWidth: decodeWidth(context, size), filterQuality: FilterQuality.medium);
}

class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Logo(size: compact ? 34 : 42),
      const SizedBox(width: 9),
      Flexible(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Majra Player', maxLines: 1, overflow: TextOverflow.ellipsis, style: brand(compact ? 18 : 21)),
            if (!compact) ...[
              const SizedBox(height: 2),
              Text(t('tagline'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 12)),
            ],
          ],
        ),
      ),
    ]);
  }
}

class GreenButton extends StatelessWidget {
  const GreenButton({super.key, required this.label, required this.onTap, this.icon, this.small = false});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(gradient: gGreen, borderRadius: BorderRadius.circular(30), boxShadow: greenShadow),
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
      color: C.surface,
      shape: const StadiumBorder(side: BorderSide(color: C.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 19, color: C.green), const SizedBox(width: 6)],
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: C.text)),
          ]),
        ),
      ),
    );
  }
}

/// The Music / Video / Podcasts / Radio pill bar: white pill, green selected pill.
class SegTabs extends StatelessWidget {
  const SegTabs({super.key, required this.items, required this.selected, required this.onSelect, this.height = 52});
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
        color: C.surface,
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(color: C.line),
        boxShadow: softShadow,
      ),
      child: Row(children: [
        for (var i = 0; i < items.length; i++)
          Expanded(
            flex: i == selected ? 13 : 11,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                decoration: i == selected
                    ? BoxDecoration(gradient: gGreen, borderRadius: BorderRadius.circular(height / 2), boxShadow: greenShadow)
                    : const BoxDecoration(),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(items[i].$1, size: 20, color: i == selected ? Colors.white : C.icon),
                      const SizedBox(width: 6),
                      Text(items[i].$2,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: i == selected ? FontWeight.w700 : FontWeight.w500,
                            color: i == selected ? Colors.white : C.icon,
                          )),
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
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        gradient: selected ? gGreen : null,
        color: selected ? null : C.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: selected ? Colors.transparent : C.line),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, size: 17, color: selected ? Colors.white : C.icon), const SizedBox(width: 6)],
              Text(label, style: TextStyle(color: selected ? Colors.white : C.text, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, fontSize: 14)),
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
      padding: const EdgeInsets.fromLTRB(2, 18, 2, 12),
      child: Row(children: [
        if (icon != null) ...[
          iconBg
              ? Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: C.green),
                  child: Icon(icon, size: 19, color: Colors.white),
                )
              : Icon(icon, size: 26, color: C.green),
          const SizedBox(width: 10),
        ],
        Expanded(
            child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.text))),
        if (trailing != null) trailing!,
        if (onAll != null)
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(children: [
                Text(t('view_all'), style: const TextStyle(color: C.muted, fontSize: 14)),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right_rounded, color: C.muted, size: 20),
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
            decoration: const BoxDecoration(shape: BoxShape.circle, color: C.mint),
            child: Icon(icon, size: 40, color: C.green),
          ),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: C.text)),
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
        actions: [GreenButton(label: t('retry'), icon: Icons.refresh_rounded, small: true, onTap: onRetry)],
      );
}

// =================================================================== artwork
/// Built-in scenery photos (from the design) used when a file has no cover of its own.
const sampleArt = ['assets/art/lake.jpg', 'assets/art/sunset.jpg', 'assets/art/city.jpg', 'assets/art/space.jpg', 'assets/art/forest.jpg'];

class GradientArt extends StatelessWidget {
  const GradientArt({super.key, required this.seed, required this.icon, this.iconScale = .34, this.showIcon = true});
  final String seed;
  final IconData icon;
  final double iconScale;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final h = fnv(seed);
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth.isFinite ? c.maxWidth : 120.0;
      final s = math.min(w, c.maxHeight.isFinite ? c.maxHeight : 60);
      return Stack(fit: StackFit.expand, children: [
        Image.asset(sampleArt[h % sampleArt.length], fit: BoxFit.cover, cacheWidth: decodeWidth(context, math.min(w, 400)), gaplessPlayback: true),
        if (showIcon && s >= 40) ...[
          const ColoredBox(color: Color(0x22000000)),
          Center(child: Icon(icon, size: s * iconScale * .8, color: Colors.white.withValues(alpha: .9))),
        ],
      ]);
    });
  }
}

class NetArt extends StatelessWidget {
  const NetArt({super.key, required this.url, required this.seed, required this.icon, this.iconScale = .34, this.fit = BoxFit.cover, this.decode = 360});
  final String url, seed;
  final IconData icon;
  final double iconScale;
  final BoxFit fit;
  final int decode;
  @override
  Widget build(BuildContext context) {
    final fallback = GradientArt(seed: seed, icon: icon, iconScale: iconScale);
    if (url.isEmpty || !url.startsWith('http')) return fallback;
    return Image.network(
      url,
      fit: fit,
      cacheWidth: decode,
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

/// Artwork for any media item: cover tag → captured frame → singer/reciter photo → remote art → gradient.
class MediaArt extends StatelessWidget {
  const MediaArt(this.item, {super.key, this.iconScale = .34, this.decode = 360});
  final MediaItem item;
  final double iconScale;
  final int decode;

  @override
  Widget build(BuildContext context) {
    final fallback = GradientArt(seed: item.path, icon: iconFor(item), iconScale: iconScale);
    final local = item.meta?.cover ?? app.thumbs[item.path] ?? (item.isVideo || item.isUrl ? null : app.artistPhoto(item.artist));
    if (local != null) {
      return Image.file(File(local), fit: BoxFit.cover, cacheWidth: decode, gaplessPlayback: true, errorBuilder: (_, __, ___) => fallback);
    }
    final r = item.remote;
    if (r != null && r.art.isNotEmpty) {
      return Container(
        color: C.surface2,
        child: NetArt(url: r.art, seed: item.path, icon: iconFor(item), iconScale: iconScale, decode: decode, fit: item.isLive ? BoxFit.contain : BoxFit.cover),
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
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(width: width, height: height, child: MediaArt(item, decode: decodeWidth(context, width ?? 96))),
      );
}

/// Round photo of a singer / Quran reciter (downloaded once and cached), else their initials.
class ArtistArt extends StatelessWidget {
  const ArtistArt({super.key, required this.name, this.size = 56, this.fallbackCover});
  final String name;
  final double size;
  final String? fallbackCover;

  @override
  Widget build(BuildContext context) {
    final path = app.artistPhoto(name) ?? fallbackCover;
    final initials = name.trim().isEmpty ? '?' : name.trim().split(RegExp(r'\s+')).take(2).map((w) => w.characters.first).join().toUpperCase();
    final pal = artPalettes[fnv(name) % artPalettes.length];
    final fallback = DecoratedBox(
      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: pal)),
      child: Center(child: Text(initials, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * .3))),
    );
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: path == null
            ? fallback
            : Image.file(File(path), fit: BoxFit.cover, cacheWidth: decodeWidth(context, size), gaplessPlayback: true, errorBuilder: (_, __, ___) => fallback),
      ),
    );
  }
}

// =================================================================== player pieces
/// Big round green play / pause button.
class PlayRing extends StatelessWidget {
  const PlayRing({super.key, required this.playing, required this.onTap, this.size = 80, this.filled = true});
  final bool playing;
  final VoidCallback onTap;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: gGreen, boxShadow: greenShadow),
      child: Material(
        type: MaterialType.transparency,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Center(child: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: size * .52)),
        ),
      ),
    );
  }
}

class SquareGlassButton extends StatelessWidget {
  const SquareGlassButton({super.key, required this.icon, required this.onTap, this.size = 52, this.tooltip, this.active = false});
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final String? tooltip;
  final bool active;
  @override
  Widget build(BuildContext context) {
    final b = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: active ? C.mint : C.surface,
        borderRadius: BorderRadius.circular(size * .32),
        border: Border.all(color: active ? C.green.withValues(alpha: .4) : C.line),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(borderRadius: BorderRadius.circular(size * .32), onTap: onTap, child: Icon(icon, size: size * .46, color: active ? C.green : C.icon)),
      ),
    );
    return tooltip == null ? b : Tooltip(message: tooltip!, child: b);
  }
}

/// Animated spectrum bars in green (decorative). Only ticks while playing.
class Waveform extends StatefulWidget {
  const Waveform({super.key, required this.active, this.height = 50, this.bars = 48, this.light = false});
  final bool active;
  final double height;
  final int bars;
  final bool light;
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
        child: AnimatedBuilder(animation: c, builder: (_, __) => CustomPaint(painter: _SpectrumPainter(c.value, widget.active, widget.bars, widget.light))),
      ),
    );
  }
}

class _SpectrumPainter extends CustomPainter {
  _SpectrumPainter(this.t, this.active, this.n, this.light);
  final double t;
  final bool active, light;
  final int n;

  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    final p = Paint()
      ..shader = LinearGradient(colors: light ? const [Colors.white70, Colors.white] : const [C.greenDeep, C.green, C.greenLight]).createShader(r);
    final bw = s.width / n;
    for (var i = 0; i < n; i++) {
      final k = i / n;
      final env = .25 + .75 * math.max(math.exp(-math.pow((k - .3) / .14, 2)), .85 * math.exp(-math.pow((k - .68) / .16, 2)));
      final wob = active ? (.45 + .55 * (math.sin(t * math.pi * 2 * (1.5 + (i % 5) * .3) + i * .9).abs())) : .35;
      final h = math.max(2.0, s.height * env * wob);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(i * bw + bw * .22, s.height - h, bw * .56, h), Radius.circular(bw)), p);
    }
  }

  @override
  bool shouldRepaint(_SpectrumPainter o) => o.t != t || o.active != active;
}

class EqBars extends StatefulWidget {
  const EqBars({super.key, this.active = true, this.size = 18, this.color = C.green});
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
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: c,
          builder: (_, __) => CustomPaint(size: Size.square(widget.size), painter: _BarsPainter(c.value, widget.active, widget.color)),
        ),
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
  const SeekBar({super.key, this.showTimes = true, this.height = 28, this.light = false});
  final bool showTimes;
  final double height;

  /// White-on-dark variant (video overlay / fullscreen).
  final bool light;
  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> {
  double? drag;
  Duration _pos = Duration.zero;
  StreamSubscription<Duration>? _sub;

  @override
  void initState() {
    super.initState();
    _pos = app.player.state.position;
    // the player reports the position many times a second; redraw about 4 times a second
    _sub = app.player.stream.position.listen((p) {
      if (!mounted) return;
      if ((p - _pos).abs() >= const Duration(milliseconds: 250) || p < _pos) setState(() => _pos = p);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = app.player;
    final live = app.current?.isLive ?? false;
    final ts = widget.light ? tsTime.copyWith(color: Colors.white) : tsTime;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Builder(
        builder: (context) {
          final dur = p.state.duration;
          final total = live ? 0 : dur.inMilliseconds;
          final pos = _pos;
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
              child: SizedBox(
                height: widget.height,
                width: double.infinity,
                child: RepaintBoundary(child: CustomPaint(painter: _SeekPainter(v.toDouble(), drag != null, live, widget.light))),
              ),
            );
          });
          if (!widget.showTimes) return bar;
          return Row(children: [
            SizedBox(width: 50, child: Text(fmtDur(shown), style: ts)),
            Expanded(child: bar),
            SizedBox(
              width: 56,
              child: live
                  ? Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(8)),
                        child: Text(t('live'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                    )
                  : Text(fmtDur(dur), textAlign: TextAlign.right, style: ts),
            ),
          ]);
        },
      ),
    );
  }
}

class _SeekPainter extends CustomPainter {
  _SeekPainter(this.v, this.active, this.live, this.light);
  final double v;
  final bool active, live, light;

  @override
  void paint(Canvas c, Size s) {
    final y = s.height / 2;
    final h = active ? 6.0 : 4.5;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, y - h / 2, s.width, h), Radius.circular(h)),
        Paint()..color = light ? Colors.white.withValues(alpha: .3) : const Color(0xFFDCE4DF));
    final w = s.width * v;
    if (w > 0) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, y - h / 2, w, h), Radius.circular(h)), Paint()..color = C.green);
    }
    if (live) return;
    final r = active ? 10.0 : 8.5;
    final cx = math.max(r, math.min(s.width - r, w));
    c.drawCircle(Offset(cx, y + 1), r + 1.5, Paint()..color = const Color(0x22000000));
    c.drawCircle(Offset(cx, y), r, Paint()..color = Colors.white);
    c.drawCircle(
        Offset(cx, y),
        r - 1.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = C.green);
  }

  @override
  bool shouldRepaint(_SeekPainter o) => o.v != v || o.active != active || o.live != live;
}

/// shuffle · prev · play · next · repeat
class TransportControls extends StatelessWidget {
  const TransportControls({super.key, this.ring = 78, this.light = false});
  final double ring;
  final bool light;
  @override
  Widget build(BuildContext context) {
    final base = light ? Colors.white : C.icon;
    final strong = light ? Colors.white : C.text;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        IconButton(onPressed: app.toggleShuffle, iconSize: 28, icon: Icon(Icons.shuffle_rounded, color: app.shuffle ? C.green : base)),
        IconButton(onPressed: app.previous, iconSize: 42, icon: Icon(Icons.skip_previous_rounded, color: strong)),
        PlayRing(playing: app.playing, onTap: app.playPause, size: ring),
        IconButton(onPressed: app.next, iconSize: 42, icon: Icon(Icons.skip_next_rounded, color: strong)),
        IconButton(
          onPressed: app.cycleMode,
          iconSize: 28,
          icon: Icon(app.mode == PlaylistMode.single ? Icons.repeat_one_rounded : Icons.repeat_rounded, color: app.mode == PlaylistMode.none ? base : C.green),
        ),
      ]),
    );
  }
}

// =================================================================== cover flow (hero carousel)
class CoverFlow extends StatefulWidget {
  const CoverFlow(
      {super.key, required this.count, required this.builder, required this.onTapCenter, this.height = 300, this.initial = 0, this.onCenterChanged});
  final int count;
  final Widget Function(BuildContext context, int index, bool center) builder;
  final ValueChanged<int> onTapCenter;
  final ValueChanged<int>? onCenterChanged;
  final double height;
  final int initial;
  @override
  State<CoverFlow> createState() => _CoverFlowState();
}

class _CoverFlowState extends State<CoverFlow> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController.unbounded(vsync: this, value: widget.initial.toDouble());
  double cardW = 260;
  int _last = -1;

  @override
  void initState() {
    super.initState();
    a.addListener(() {
      final c = a.value.round().clamp(0, math.max(0, widget.count - 1)).toInt();
      if (c != _last) {
        _last = c;
        widget.onCenterChanged?.call(c);
      }
    });
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  void _to(int i) {
    a.animateTo(i.clamp(0, widget.count - 1).toDouble(), duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(builder: (context, box) {
        final W = box.maxWidth;
        final H = widget.height;
        cardW = math.min(W * .56, H * 1.0);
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
                  for (var i = (pos - 2).floor(); i <= (pos + 2).ceil(); i++)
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
    final scale = 1 - .18 * math.min(ab, 1.0) - .1 * math.max(0.0, math.min(ab - 1, 1.0));
    final dx = o.sign * (math.min(ab, 1.0) * cardW * .62 + math.max(0.0, ab - 1) * cardW * .22);
    final opacity = (1 - math.max(0.0, ab - 1.5)).clamp(0.0, 1.0).toDouble();
    final center = ab < .5;
    final m = Matrix4.identity()
      ..setEntry(3, 2, .0012)
      // ignore: deprecated_member_use
      ..translate(dx, 0.0, 0.0)
      ..rotateY(-o.clamp(-1.2, 1.2).toDouble() * .34)
      // ignore: deprecated_member_use
      ..scale(scale, scale, 1.0);
    return Opacity(
      opacity: opacity,
      child: Transform(
        alignment: Alignment.center,
        transform: m,
        child: GestureDetector(
          onTap: () => center ? widget.onTapCenter(i) : _to(i),
          child: SizedBox(width: cardW, height: H, child: RepaintBoundary(child: widget.builder(context, i, center))),
        ),
      ),
    );
  }
}

// =================================================================== cards & tiles
/// White library tile with a green icon, label and count.
class LibCard extends StatelessWidget {
  const LibCard({super.key, required this.icon, required this.label, required this.count, required this.onTap, this.iconColor = C.green, this.tint});
  final IconData icon;
  final String label, count;
  final Color iconColor;
  final Color? tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: C.line),
        boxShadow: softShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 30, color: iconColor),
              const SizedBox(height: 8),
              FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: C.text))),
              const SizedBox(height: 2),
              FittedBox(fit: BoxFit.scaleDown, child: Text(count, style: const TextStyle(fontSize: 11.5, color: C.muted))),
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
          Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: softShadow),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 1.7,
                child: Stack(fit: StackFit.expand, children: [
                  MediaArt(item, iconScale: .3, decode: decodeWidth(context, width)),
                  Center(
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withValues(alpha: .45)),
                      child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 26),
                    ),
                  ),
                  if (d != null)
                    PositionedDirectional(
                      end: 7,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .65), borderRadius: BorderRadius.circular(7)),
                        child: Text(fmtDur(d), style: tsTime.copyWith(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white)),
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
                          height: 3.5,
                          color: Colors.white.withValues(alpha: .5),
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(widthFactor: progress!.clamp(0.02, 1.0), child: Container(color: C.green)),
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.title,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: C.text)),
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
        color: current ? C.mint : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            child: Row(children: [
              SizedBox(
                width: item.isVideo ? 92 : 56,
                height: 56,
                child: Stack(fit: StackFit.expand, children: [
                  MediaThumb(item, width: item.isVideo ? 92 : 56, height: 56, radius: 12),
                  if (progress != null && progress! > 0)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                        child: LinearProgressIndicator(value: progress, minHeight: 3, backgroundColor: Colors.white54, color: C.green),
                      ),
                    ),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(app.isQuran(item) ? app.quranTitle(item) : item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: current ? C.greenDeep : C.text)),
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
            decoration: BoxDecoration(gradient: gGreen, borderRadius: BorderRadius.circular(12)),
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
              decoration: BoxDecoration(color: C.mint, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.queue_music_rounded, color: C.green),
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
  const ItemMenu({super.key, required this.item, this.small = false, this.playlist, this.color = C.muted});
  final MediaItem item;
  final bool small;
  final String? playlist;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final fav = app.favorites.contains(item.path);
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      iconSize: small ? 20 : 24,
      icon: Icon(Icons.more_vert_rounded, color: color),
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
  Widget build(BuildContext context) => Row(children: [Icon(icon, size: 20, color: C.green), const SizedBox(width: 12), Flexible(child: Text(label))]);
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
      style: const TextStyle(fontSize: 15.5, color: C.text),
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
        fillColor: C.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: C.line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: C.line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: C.green, width: 1.4)),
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
                IconButton(onPressed: () => Navigator.maybePop(context), icon: const BackButtonIcon(), color: C.text),
                const SizedBox(width: 2),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: C.text)),
                    if (subtitle != null) Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: tsMuted),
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
  const RoundIcon({super.key, required this.icon, required this.onTap, this.tooltip, this.active = false, this.badge = false});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool active;
  final bool badge;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 6),
      child: Stack(clipBehavior: Clip.none, children: [
        Material(
          color: active ? C.green : C.surface,
          shape: const CircleBorder(side: BorderSide(color: C.line)),
          child: IconButton(onPressed: onTap, icon: Icon(icon, size: 21, color: active ? Colors.white : C.icon), tooltip: tooltip),
        ),
        if (badge)
          PositionedDirectional(
            top: 9,
            end: 10,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: C.green, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
            ),
          ),
      ]),
    );
  }
}
