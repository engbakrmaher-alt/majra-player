import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:window_manager/window_manager.dart';

import '../state.dart';
import '../theme.dart';
import 'pages.dart' show QueueList;
import 'shell.dart';
import 'widgets.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  bool full = false, locked = false, ui = true;
  Timer? _hide, _hintT;
  String? hint;

  @override
  void initState() {
    super.initState();
    app.addListener(_onApp);
    _bump();
  }

  void _onApp() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    app.removeListener(_onApp);
    _hide?.cancel();
    _hintT?.cancel();
    if (full) _restoreSystem();
    super.dispose();
  }

  void _bump() {
    _hide?.cancel();
    if (!ui) setState(() => ui = true);
    _hide = Timer(const Duration(seconds: 3), () {
      if (mounted && app.playing && full) setState(() => ui = false);
    });
  }

  void _hint(String h) {
    _hintT?.cancel();
    setState(() => hint = h);
    _hintT = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => hint = null);
    });
  }

  Future<void> _enterFull() async {
    setState(() {
      full = true;
      ui = true;
    });
    _bump();
    if (Platform.isAndroid) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      if (app.current?.isVideo ?? false) {
        await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
      }
    } else if (Platform.isWindows) {
      await windowManager.setFullScreen(true);
    }
  }

  Future<void> _restoreSystem() async {
    if (Platform.isAndroid) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      await SystemChrome.setPreferredOrientations([]);
    } else if (Platform.isWindows) {
      await windowManager.setFullScreen(false);
    }
  }

  Future<void> _exitFull() async {
    if (mounted) {
      setState(() {
        full = false;
        locked = false;
        ui = true;
      });
    }
    await _restoreSystem();
  }

  void _toggleFull() => full ? _exitFull() : _enterFull();

  Map<ShortcutActivator, VoidCallback> get _keys => {
        const SingleActivator(LogicalKeyboardKey.space): app.playPause,
        const SingleActivator(LogicalKeyboardKey.keyK): app.playPause,
        const SingleActivator(LogicalKeyboardKey.arrowRight): () {
          app.seekBy(10);
          _hint('+10');
        },
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () {
          app.seekBy(-10);
          _hint('-10');
        },
        const SingleActivator(LogicalKeyboardKey.arrowUp): () {
          app.setVolume(app.volume + 5);
          _hint('${(app.volume + 5).clamp(0, 100).round()}%');
        },
        const SingleActivator(LogicalKeyboardKey.arrowDown): () {
          app.setVolume(app.volume - 5);
          _hint('${(app.volume - 5).clamp(0, 100).round()}%');
        },
        const SingleActivator(LogicalKeyboardKey.keyF): _toggleFull,
        const SingleActivator(LogicalKeyboardKey.keyM): app.toggleMute,
        const SingleActivator(LogicalKeyboardKey.keyN): app.next,
        const SingleActivator(LogicalKeyboardKey.keyP): app.previous,
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (full) {
            _exitFull();
          } else {
            Navigator.maybePop(context);
          }
        },
      };

  @override
  Widget build(BuildContext context) {
    final item = app.current;
    final wide = isWide(context);
    Widget body;
    if (item == null) {
      body = SpaceBackground(
        child: SafeArea(
          child: Column(children: [
            Align(alignment: AlignmentDirectional.centerStart, child: IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_rounded))),
            const Expanded(child: EmptyState(icon: Icons.play_circle_outline_rounded, title: 'مفيش حاجة شغالة')),
          ]),
        ),
      );
    } else if (full) {
      body = _fullView(item);
    } else if (wide) {
      body = _wideView(item);
    } else {
      body = _mobileView(item);
    }
    return CallbackShortcuts(
      bindings: _keys,
      child: Focus(
        autofocus: true,
        child: PopScope(
          canPop: !full,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && full) _exitFull();
          },
          child: Scaffold(backgroundColor: full ? Colors.black : C.bg, body: body),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- surfaces
  Widget _surface(MediaItem item, {bool rounded = false}) {
    final content = item.isVideo
        ? Video(controller: app.controller, controls: NoVideoControls, fill: Colors.black)
        : AudioArt(item: item);
    return LayoutBuilder(builder: (context, c) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (full) {
            setState(() => ui = !ui);
            if (ui) _bump();
          } else if (item.isVideo) {
            app.playPause();
          }
        },
        onDoubleTapDown: locked
            ? null
            : (d) {
                if (Platform.isWindows) {
                  _toggleFull();
                  return;
                }
                final left = d.localPosition.dx < c.maxWidth / 2;
                app.seekBy(left ? -10 : 10);
                _hint(left ? '-10' : '+10');
              },
        onDoubleTap: locked ? null : () {},
        child: Container(
          color: item.isVideo ? Colors.black : Colors.transparent,
          child: Stack(
            fit: StackFit.expand,
            children: [
              content,
              if (app.buffering && item.isVideo) const Center(child: CircularProgressIndicator(color: C.glow)),
              if (hint != null)
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(30)),
                    child: Text(hint!, style: brand.copyWith(fontSize: 20)),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }

  // ---------------------------------------------------------------- mobile
  Widget _mobileView(MediaItem item) {
    return SpaceBackground(
      child: SafeArea(
        child: Column(
          children: [
            _topBar(item),
            if (item.isVideo)
              AspectRatio(aspectRatio: 16 / 9, child: _surface(item))
            else
              Expanded(flex: 6, child: _surface(item)),
            Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 0), child: const SeekBar()),
            _controls(item, big: true),
            const SizedBox(height: 6),
            _tools(item),
            if (item.isVideo) ...[
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 14, 20, 4),
                child: Row(children: [Text('التالي في القائمة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))]),
              ),
              const Expanded(child: QueueList(padding: EdgeInsets.fromLTRB(12, 0, 12, 16))),
            ] else
              const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _topBar(MediaItem item) {
    final fav = app.favorites.contains(item.path);
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
      child: Row(children: [
        IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32)),
        Expanded(
          child: Column(children: [
            Text(item.isVideo ? 'بيشتغل دلوقتي' : 'بتسمع دلوقتي', style: tsMuted.copyWith(fontSize: 12)),
            Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ]),
        ),
        IconButton(
          onPressed: () => app.toggleFav(item.path),
          icon: Icon(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: fav ? C.red : C.text),
        ),
        IconButton(onPressed: () => _moreSheet(context), icon: const Icon(Icons.more_vert_rounded)),
      ]),
    );
  }

  Widget _controls(MediaItem item, {bool big = false, bool overlay = false}) {
    final s = big ? 76.0 : 62.0;
    final leading = item.isVideo && !Platform.isWindows
        ? IconButton(
            onPressed: () async {
              if (!full) await _enterFull();
              setState(() => locked = true);
            },
            icon: const Icon(Icons.lock_outline_rounded),
            tooltip: 'قفل الشاشة',
          )
        : IconButton(
            onPressed: app.toggleShuffle,
            icon: Icon(Icons.shuffle_rounded, color: app.shuffle ? C.glow : C.text),
            tooltip: 'عشوائي',
          );
    final trailing = item.isVideo
        ? IconButton(
            onPressed: _toggleFull,
            icon: Icon(full ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded, size: 28),
            tooltip: 'ملء الشاشة',
          )
        : IconButton(
            onPressed: app.cycleMode,
            icon: Icon(app.mode == PlaylistMode.single ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                color: app.mode == PlaylistMode.none ? C.text : C.glow),
            tooltip: 'تكرار',
          );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            leading,
            IconButton(onPressed: app.previous, icon: const Icon(Icons.skip_previous_rounded), iconSize: big ? 40 : 34),
            RingPlayButton(playing: app.playing, onTap: app.playPause, size: s),
            IconButton(onPressed: app.next, icon: const Icon(Icons.skip_next_rounded), iconSize: big ? 40 : 34),
            trailing,
          ],
        ),
      ),
    );
  }

  Widget _tools(MediaItem item) {
    final tools = [
      (Icons.speed_rounded, app.rate == 1 ? 'السرعة' : '${_r(app.rate)}x', () => _speedSheet(context)),
      (Icons.graphic_eq_rounded, 'الصوت', () => _audioSheet(context)),
      (Icons.closed_caption_rounded, 'الترجمة', () => _subSheet(context)),
      (Icons.equalizer_rounded, 'إكوالايزر', () => openEqualizer(context)),
      (Icons.more_horiz_rounded, 'المزيد', () => _moreSheet(context)),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final (icon, label, onTap) in tools)
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Column(children: [
                  Icon(icon, color: C.text, size: 23),
                  const SizedBox(height: 4),
                  Text(label, style: tsMuted.copyWith(fontSize: 12, color: C.text.withValues(alpha: .8))),
                ]),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- desktop
  Widget _wideView(MediaItem item) {
    return SpaceBackground(
      child: Column(
        children: [
          TitleBar(search: false, onBack: () => Navigator.maybePop(context), title: 'Majra Player  —  ${item.title}'),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 10, 16),
                    child: Column(children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: C.line),
                            boxShadow: [BoxShadow(color: C.violet.withValues(alpha: .25), blurRadius: 40)],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _surface(item),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const SeekBar(timesInline: true),
                      const SizedBox(height: 4),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(children: [
                          Expanded(
                            child: Row(children: [
                              IconButton(onPressed: () => _speedSheet(context), icon: const Icon(Icons.speed_rounded), tooltip: 'السرعة'),
                              IconButton(onPressed: () => _audioSheet(context), icon: const Icon(Icons.graphic_eq_rounded), tooltip: 'مسار الصوت'),
                              IconButton(onPressed: () => _subSheet(context), icon: const Icon(Icons.closed_caption_rounded), tooltip: 'الترجمة'),
                              IconButton(onPressed: () => openEqualizer(context), icon: const Icon(Icons.equalizer_rounded), tooltip: 'الإكوالايزر'),
                            ]),
                          ),
                          _controls(item),
                          Expanded(
                            child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                              IconButton(
                                onPressed: app.toggleMute,
                                icon: Icon(app.volume == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded),
                              ),
                              SizedBox(
                                width: 140,
                                child: Slider(value: app.volume.clamp(0, 100).toDouble(), max: 100, onChanged: app.setVolume),
                              ),
                              IconButton(onPressed: () => _moreSheet(context), icon: const Icon(Icons.more_horiz_rounded)),
                            ]),
                          ),
                        ]),
                      ),
                    ]),
                  ),
                ),
                Container(
                  width: 360,
                  margin: const EdgeInsetsDirectional.fromSTEB(0, 0, 20, 16),
                  child: Glass(
                    padding: const EdgeInsets.fromLTRB(10, 14, 10, 0),
                    child: Column(children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(children: [
                          Text('قائمة التشغيل (${app.queue.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          const Spacer(),
                          IconButton(onPressed: app.pickAndPlay, icon: const Icon(Icons.add_rounded), tooltip: 'ضيف'),
                        ]),
                      ),
                      const Expanded(child: QueueList(padding: EdgeInsets.only(bottom: 12))),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- fullscreen
  Widget _fullView(MediaItem item) {
    final overlay = locked
        ? Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Material(
                color: Colors.black54,
                shape: const CircleBorder(),
                child: IconButton(
                  iconSize: 30,
                  onPressed: () => setState(() => locked = false),
                  icon: const Icon(Icons.lock_rounded, color: Colors.white),
                  tooltip: 'فك القفل',
                ),
              ),
            ),
          )
        : Column(
            children: [
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black87, Colors.transparent]),
                ),
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 30),
                child: SafeArea(
                  bottom: false,
                  child: Row(children: [
                    IconButton(onPressed: _exitFull, icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
                    const SizedBox(width: 6),
                    Expanded(child: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
                    IconButton(onPressed: () => _subSheet(context), icon: const Icon(Icons.closed_caption_rounded)),
                    IconButton(onPressed: () => _speedSheet(context), icon: const Icon(Icons.speed_rounded)),
                    IconButton(onPressed: () => _moreSheet(context), icon: const Icon(Icons.more_vert_rounded)),
                  ]),
                ),
              ),
              const Spacer(),
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black87, Colors.transparent]),
                ),
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 10),
                child: SafeArea(
                  top: false,
                  child: Column(children: [
                    const SeekBar(timesInline: true),
                    _controls(item),
                  ]),
                ),
              ),
            ],
          );
    return MouseRegion(
      onHover: (_) => _bump(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _surface(item),
          IgnorePointer(
            ignoring: !ui,
            child: AnimatedOpacity(
              opacity: ui ? 1 : 0,
              duration: const Duration(milliseconds: 250),
              child: Listener(onPointerDown: (_) => _bump(), child: overlay),
            ),
          ),
        ],
      ),
    );
  }
}

String _r(double r) => r == r.roundToDouble() ? r.toStringAsFixed(0) : r.toString();

// ------------------------------------------------------------------ sheets
Widget _sheetTitle(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
      child: Row(children: [Text(t, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))]),
    );

void _speedSheet(BuildContext context) {
  const speeds = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 3.0];
  showModalBottomSheet(
    context: context,
    builder: (ctx) => ListenableBuilder(
      listenable: app,
      builder: (ctx, _) => Padding(
        padding: const EdgeInsets.only(bottom: 28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _sheetTitle('سرعة التشغيل'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [for (final s in speeds) Pill(label: '${_r(s)}x', selected: app.rate == s, onTap: () => app.setRate(s))],
            ),
          ),
        ]),
      ),
    ),
  );
}

String _trackName(String id, String? title, String? lang, String fallback) {
  final parts = [title, lang].whereType<String>().where((s) => s.trim().isNotEmpty).toList();
  return parts.isEmpty ? '$fallback $id' : parts.join(' • ');
}

void _audioSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    builder: (ctx) {
      final list = app.tracks.audio.where((t) => t.id != 'auto' && t.id != 'no').toList();
      final cur = app.player.state.track.audio.id;
      return SafeArea(
        child: ListView(shrinkWrap: true, children: [
          _sheetTitle('مسار الصوت'),
          if (list.isEmpty) const ListTile(title: Text('الملف فيه مسار صوت واحد')),
          for (final t in list)
            ListTile(
              leading: Icon(Icons.audiotrack_rounded, color: t.id == cur ? C.glow : C.muted),
              title: Text(_trackName(t.id, t.title, t.language, 'مسار')),
              trailing: t.id == cur ? const Icon(Icons.check_rounded, color: C.glow) : null,
              onTap: () {
                app.player.setAudioTrack(t);
                Navigator.pop(ctx);
              },
            ),
          const SizedBox(height: 12),
        ]),
      );
    },
  );
}

void _subSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    builder: (ctx) {
      final list = app.tracks.subtitle.where((t) => t.id != 'auto' && t.id != 'no').toList();
      final cur = app.player.state.track.subtitle.id;
      return SafeArea(
        child: ListView(shrinkWrap: true, children: [
          _sheetTitle('الترجمة'),
          ListTile(
            leading: const Icon(Icons.file_open_rounded, color: C.purple),
            title: const Text('ضيف ترجمة من ملف (SRT, ASS, VTT)', style: TextStyle(fontWeight: FontWeight.w700)),
            onTap: () async {
              Navigator.pop(ctx);
              final ok = await app.pickSubtitle();
              if (ok && context.mounted) toast(context, 'اتضافت الترجمة');
            },
          ),
          ListTile(
            leading: Icon(Icons.subtitles_off_rounded, color: cur == 'no' ? C.glow : C.muted),
            title: const Text('بدون ترجمة'),
            trailing: cur == 'no' ? const Icon(Icons.check_rounded, color: C.glow) : null,
            onTap: () {
              app.player.setSubtitleTrack(SubtitleTrack.no());
              Navigator.pop(ctx);
            },
          ),
          for (final t in list)
            ListTile(
              leading: Icon(Icons.subtitles_rounded, color: t.id == cur ? C.glow : C.muted),
              title: Text(_trackName(t.id, t.title, t.language, 'ترجمة')),
              trailing: t.id == cur ? const Icon(Icons.check_rounded, color: C.glow) : null,
              onTap: () {
                app.player.setSubtitleTrack(t);
                Navigator.pop(ctx);
              },
            ),
          const SizedBox(height: 12),
        ]),
      );
    },
  );
}

void _moreSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => ListenableBuilder(
      listenable: app,
      builder: (ctx, _) {
        final it = app.current;
        final fav = it != null && app.favorites.contains(it.path);
        final left = app.sleepAt?.difference(DateTime.now());
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _sheetTitle('خيارات'),
              if (it != null)
                ListTile(
                  leading: Icon(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: fav ? C.red : C.muted),
                  title: Text(fav ? 'إزالة من المفضلة' : 'إضافة للمفضلة'),
                  onTap: () => app.toggleFav(it.path),
                ),
              SwitchListTile(
                secondary: const Icon(Icons.shuffle_rounded, color: C.muted),
                title: const Text('تشغيل عشوائي'),
                value: app.shuffle,
                onChanged: (_) => app.toggleShuffle(),
              ),
              ListTile(
                leading: Icon(app.mode == PlaylistMode.single ? Icons.repeat_one_rounded : Icons.repeat_rounded, color: C.muted),
                title: const Text('التكرار'),
                trailing: Text(
                  switch (app.mode) {
                    PlaylistMode.none => 'مقفول',
                    PlaylistMode.loop => 'القائمة كلها',
                    PlaylistMode.single => 'الملف ده',
                  },
                  style: const TextStyle(color: C.glow, fontWeight: FontWeight.w700),
                ),
                onTap: app.cycleMode,
              ),
              const Divider(indent: 16, endIndent: 16),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
                child: Row(children: [
                  const Icon(Icons.bedtime_rounded, color: C.muted),
                  const SizedBox(width: 14),
                  const Text('مؤقت النوم', style: TextStyle(fontSize: 16)),
                  const Spacer(),
                  if (left != null) Text('باقي ${left.inMinutes + 1} دقيقة', style: const TextStyle(color: C.glow)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  Pill(label: 'مقفول', selected: app.sleepAt == null, onTap: () => app.setSleep(null)),
                  for (final m in [15, 30, 45, 60, 90])
                    Pill(label: '$m د', selected: false, onTap: () {
                      app.setSleep(Duration(minutes: m));
                      toast(context, 'التشغيل هيقف بعد $m دقيقة');
                    }),
                ]),
              ),
            ]),
          ),
        );
      },
    ),
  );
}

// ------------------------------------------------------------------ audio artwork
class AudioArt extends StatefulWidget {
  const AudioArt({super.key, required this.item});
  final MediaItem item;
  @override
  State<AudioArt> createState() => _AudioArtState();
}

class _AudioArtState extends State<AudioArt> with SingleTickerProviderStateMixin {
  late final AnimationController spin = AnimationController(vsync: this, duration: const Duration(seconds: 24));

  @override
  void initState() {
    super.initState();
    app.addListener(_sync);
    _sync();
  }

  void _sync() {
    if (app.playing && !spin.isAnimating) spin.repeat();
    if (!app.playing && spin.isAnimating) spin.stop();
  }

  @override
  void dispose() {
    app.removeListener(_sync);
    spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final it = widget.item;
    return LayoutBuilder(builder: (context, c) {
      final s = (math.min(c.maxWidth * .62, c.maxHeight * .62)).clamp(110.0, 340.0);
      return Center(
        child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
        width: c.maxWidth,
        child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: s * 1.5,
            height: s * 1.08,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: s * .9,
                  height: s * .9,
                  decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
                    BoxShadow(color: C.violet.withValues(alpha: .55), blurRadius: 70, spreadRadius: 6),
                    BoxShadow(color: C.glow.withValues(alpha: .18), blurRadius: 110),
                  ]),
                ),
                IgnorePointer(child: CustomPaint(size: Size(s * 1.5, s * .62), painter: _OrbitPainter(front: false))),
                RotationTransition(
                  turns: spin,
                  child: Container(
                    width: s,
                    height: s,
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: SweepGradient(colors: [C.violet, C.blue, C.glow, C.purple, C.violet]),
                    ),
                    child: ClipOval(child: MediaThumb(it, width: s, height: s, radius: s, iconScale: .3)),
                  ),
                ),
                Container(
                  width: s * .16,
                  height: s * .16,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: C.bg, border: Border.all(color: Colors.white24, width: 2)),
                ),
                IgnorePointer(child: CustomPaint(size: Size(s * 1.5, s * .62), painter: _OrbitPainter(front: true))),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Text(it.title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 4),
          Text('${it.ext}  •  ${it.folder}', style: tsMuted),
          const SizedBox(height: 6),
          SizedBox(width: math.min(c.maxWidth, 420), child: WaveLine(active: app.playing, height: 44)),
        ],
      ))));
    });
  }
}

class _OrbitPainter extends CustomPainter {
  _OrbitPainter({required this.front});
  final bool front;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.save();
    canvas.translate(s.width / 2, s.height / 2);
    canvas.rotate(-.28);
    final r = Rect.fromCenter(center: Offset.zero, width: s.width, height: s.height * .62);
    final shader = const LinearGradient(colors: [C.glow, C.purple, C.blue, C.glow]).createShader(r);
    final start = front ? 0.0 : math.pi;
    canvas.drawArc(
      r,
      start,
      math.pi,
      false,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawArc(
      r,
      start,
      math.pi,
      false,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = front ? 3.2 : 2,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OrbitPainter o) => false;
}
