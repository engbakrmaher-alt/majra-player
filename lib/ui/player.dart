import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:window_manager/window_manager.dart';

import '../i18n.dart';
import '../state.dart';
import '../theme.dart';
import 'shell.dart';
import 'widgets.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

bool _vid(MediaItem i) => i.showsVideo || app.hasVideo;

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
      if (app.current != null && _vid(app.current!)) {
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

  void _toggleFull() {
    if (full) {
      _exitFull();
    } else {
      _enterFull();
    }
  }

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
    Widget body;
    if (item == null) {
      body = PageBackground(
        child: SafeArea(
          child: Column(children: [
            Align(
                alignment: AlignmentDirectional.centerStart,
                child: IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32))),
            Expanded(
              child: app.queue.isEmpty && app.library.isEmpty
                  ? EmptyState(
                      icon: Icons.play_circle_outline_rounded,
                      title: t('nothing_playing'),
                      actions: [GreenButton(label: t('open_files'), icon: Icons.file_open_rounded, onTap: app.pickAndPlay)])
                  : const Loading(),
            ),
          ]),
        ),
      );
    } else if (full) {
      body = _fullView(item);
    } else if (isWide(context)) {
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
  Widget _surface(MediaItem item) {
    final content = _vid(item)
        ? Video(controller: app.controller, controls: NoVideoControls, fill: Colors.black)
        : ColoredBox(color: Colors.white, child: MediaArt(item, iconScale: .28, decode: 900));
    return LayoutBuilder(builder: (context, c) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (full) {
            setState(() => ui = !ui);
            if (ui) _bump();
          } else {
            app.playPause();
          }
        },
        onDoubleTapDown: locked || item.isLive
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
        onDoubleTap: locked || item.isLive ? null : () {},
        child: Stack(fit: StackFit.expand, children: [
          content,
          if (app.buffering) const Center(child: CircularProgressIndicator(color: C.green)),
          if (hint != null)
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(30)),
                child: Text(hint!, style: brand(20, color: Colors.white)),
              ),
            ),
        ]),
      );
    });
  }

  // ---------------------------------------------------------------- mobile
  Widget _mobileView(MediaItem item) {
    final w = MediaQuery.sizeOf(context).width;
    return Stack(children: [
      Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: WavePainter(bottomEdge: false)))),
      SafeArea(
        child: Column(children: [
          _topBar(item),
          const SizedBox(height: 8),
          Flexible(
            flex: 8,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Center(
                child: AspectRatio(
                  aspectRatio: _vid(item) ? 16 / 9 : 1.12,
                  child: GlowBorder(radius: 28, width: 4, child: ClipRRect(borderRadius: BorderRadius.circular(24), child: _surface(item))),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.title,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: C.text)),
                  const SizedBox(height: 2),
                  Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, color: C.muted)),
                ]),
              ),
              IconButton(
                onPressed: () => app.toggleFav(item.path),
                icon: Icon(app.favorites.contains(item.path) ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    size: 30, color: app.favorites.contains(item.path) ? C.red : C.icon),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(children: [
              SquareGlassButton(icon: Icons.tune_rounded, size: 52, onTap: () => openEqualizer(context)),
              const SizedBox(width: 10),
              Expanded(child: Waveform(active: app.playing, height: 42, bars: math.max(30, (w / 7).round()))),
              const SizedBox(width: 10),
              SquareGlassButton(icon: Icons.playlist_play_rounded, size: 52, onTap: () => openQueue(context)),
            ]),
          ),
          const SizedBox(height: 8),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 18), child: SeekBar()),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: TransportControls(ring: 86)),
          const Spacer(flex: 1),
          _tools(item),
          const SizedBox(height: 14),
        ]),
      ),
    ]);
  }

  Widget _topBar(MediaItem item) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
      child: Row(children: [
        IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 34)),
        Expanded(
          child: Column(children: [
            Text(t('now_playing'), style: tsMuted.copyWith(fontSize: 12.5)),
            Text(
              item.isLive
                  ? t('radio')
                  : item.isPodcast
                      ? t('podcasts')
                      : _vid(item)
                          ? t('video')
                          : t('music'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: C.text),
            ),
          ]),
        ),
        if (_vid(item)) IconButton(onPressed: _toggleFull, icon: const Icon(Icons.fullscreen_rounded, size: 30)),
        IconButton(onPressed: () => castSheet(context), icon: const Icon(Icons.cast_rounded)),
        IconButton(onPressed: () => _moreSheet(context), icon: const Icon(Icons.more_vert_rounded)),
      ]),
    );
  }

  Widget _tools(MediaItem item) {
    final tools = [
      (Icons.speed_rounded, app.rate == 1 ? t('speed') : '${_r(app.rate)}x', () => _speedSheet(context)),
      (Icons.volume_up_rounded, t('audio'), () => _audioSheet(context)),
      (Icons.closed_caption_outlined, t('subtitle'), () => _subSheet(context)),
      (Icons.more_horiz_rounded, t('more'), () => _moreSheet(context)),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        for (final (icon, label, onTap) in tools)
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Column(children: [
                Icon(icon, color: C.green, size: 26),
                const SizedBox(height: 5),
                Text(label, style: const TextStyle(fontSize: 13, color: C.muted)),
              ]),
            ),
          ),
      ]),
    );
  }

  // ---------------------------------------------------------------- desktop
  Widget _wideView(MediaItem item) {
    return PageBackground(
      child: Column(children: [
        DesktopTopBar(onBack: () => Navigator.maybePop(context), title: item.title),
        Expanded(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(22, 0, 12, 16),
                child: Column(children: [
                  Expanded(
                    child: Center(
                      child: _vid(item)
                          ? GlowBorder(radius: 22, child: _surface(item))
                          : AspectRatio(aspectRatio: 1.12, child: GlowBorder(radius: 28, child: _surface(item))),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(item.title,
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.text)),
                        Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: tsMuted.copyWith(fontSize: 14)),
                      ]),
                    ),
                    IconButton(
                      onPressed: () => app.toggleFav(item.path),
                      icon: Icon(app.favorites.contains(item.path) ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: app.favorites.contains(item.path) ? C.red : C.icon),
                    ),
                    IconButton(onPressed: () => _speedSheet(context), icon: const Icon(Icons.speed_rounded), tooltip: t('speed')),
                    IconButton(onPressed: () => _audioSheet(context), icon: const Icon(Icons.volume_up_rounded), tooltip: t('audio_track')),
                    IconButton(onPressed: () => _subSheet(context), icon: const Icon(Icons.closed_caption_outlined), tooltip: t('subtitles')),
                    IconButton(onPressed: () => openEqualizer(context), icon: const Icon(Icons.tune_rounded), tooltip: t('equalizer')),
                    if (_vid(item)) IconButton(onPressed: _toggleFull, icon: const Icon(Icons.fullscreen_rounded), tooltip: 'F'),
                    IconButton(onPressed: () => _moreSheet(context), icon: const Icon(Icons.more_horiz_rounded)),
                  ]),
                  const SizedBox(height: 6),
                  const SeekBar(),
                  Row(children: [
                    const Expanded(child: SizedBox()),
                    const SizedBox(width: 420, child: TransportControls(ring: 70)),
                    Expanded(
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                          IconButton(onPressed: app.toggleMute, icon: Icon(app.volume == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded)),
                          SizedBox(width: 140, child: Slider(value: app.volume.clamp(0, 100).toDouble(), max: 100, onChanged: app.setVolume)),
                        ]),
                      ),
                    ),
                  ]),
                ]),
              ),
            ),
            Container(
              width: 370,
              margin: const EdgeInsetsDirectional.fromSTEB(0, 0, 20, 16),
              child: Glass(
                padding: const EdgeInsets.fromLTRB(10, 14, 10, 0),
                child: Column(children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(children: [
                      Text('${t('queue')} (${app.queue.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: C.text)),
                      const Spacer(),
                      IconButton(onPressed: app.pickAndPlay, icon: const Icon(Icons.add_rounded)),
                    ]),
                  ),
                  const Expanded(child: QueueList(padding: EdgeInsets.only(bottom: 12))),
                ]),
              ),
            ),
          ]),
        ),
      ]),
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
                child: IconButton(iconSize: 30, onPressed: () => setState(() => locked = false), icon: const Icon(Icons.lock_rounded, color: Colors.white)),
              ),
            ),
          )
        : IconTheme(
            data: const IconThemeData(color: Colors.white),
            child: Column(children: [
              Container(
                decoration: const BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black87, Colors.transparent])),
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 30),
                child: SafeArea(
                  bottom: false,
                  child: Row(children: [
                    IconButton(onPressed: _exitFull, icon: const BackButtonIcon()),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white))),
                    if (!Platform.isWindows)
                      IconButton(onPressed: () => setState(() => locked = true), icon: const Icon(Icons.lock_outline_rounded), tooltip: t('lock')),
                    IconButton(onPressed: () => _subSheet(context), icon: const Icon(Icons.closed_caption_outlined)),
                    IconButton(onPressed: () => _speedSheet(context), icon: const Icon(Icons.speed_rounded)),
                    IconButton(onPressed: () => _moreSheet(context), icon: const Icon(Icons.more_vert_rounded)),
                  ]),
                ),
              ),
              const Spacer(),
              Container(
                decoration: const BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black87, Colors.transparent])),
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 10),
                child: SafeArea(
                  top: false,
                  child: Column(children: [
                    const SeekBar(light: true),
                    Row(children: [
                      const Expanded(child: SizedBox()),
                      const SizedBox(width: 400, child: TransportControls(ring: 66, light: true)),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: IconButton(onPressed: _exitFull, icon: const Icon(Icons.fullscreen_exit_rounded, size: 30)),
                        ),
                      ),
                    ]),
                  ]),
                ),
              ),
            ]));
    return MouseRegion(
      onHover: (_) => _bump(),
      child: Stack(fit: StackFit.expand, children: [
        _surface(item),
        IgnorePointer(
          ignoring: !ui,
          child: AnimatedOpacity(
            opacity: ui ? 1 : 0,
            duration: const Duration(milliseconds: 250),
            child: Listener(onPointerDown: (_) => _bump(), child: overlay),
          ),
        ),
      ]),
    );
  }
}

String _r(double r) => r == r.roundToDouble() ? r.toStringAsFixed(0) : r.toString();

// ------------------------------------------------------------------ sheets
Widget _sheetTitle(String s) => Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
      child: Row(children: [Text(s, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))]),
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
          _sheetTitle(t('speed')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Wrap(spacing: 10, runSpacing: 10, children: [
              for (final s in speeds) Pill(label: '${_r(s)}x', selected: app.rate == s, onTap: () => app.setRate(s)),
            ]),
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
      final list = app.tracks.audio.where((tr) => tr.id != 'auto' && tr.id != 'no').toList();
      final cur = app.player.state.track.audio.id;
      return SafeArea(
        child: ListView(shrinkWrap: true, children: [
          _sheetTitle(t('audio_track')),
          if (list.isEmpty) ListTile(title: Text(t('single_audio'))),
          for (final tr in list)
            ListTile(
              leading: Icon(Icons.audiotrack_rounded, color: tr.id == cur ? C.green : C.muted),
              title: Text(_trackName(tr.id, tr.title, tr.language, '#')),
              trailing: tr.id == cur ? const Icon(Icons.check_rounded, color: C.green) : null,
              onTap: () {
                app.player.setAudioTrack(tr);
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
      final list = app.tracks.subtitle.where((tr) => tr.id != 'auto' && tr.id != 'no').toList();
      final cur = app.player.state.track.subtitle.id;
      return SafeArea(
        child: ListView(shrinkWrap: true, children: [
          _sheetTitle(t('subtitles')),
          ListTile(
            leading: const Icon(Icons.file_open_rounded, color: C.green),
            title: Text(t('sub_from_file'), style: const TextStyle(fontWeight: FontWeight.w700)),
            onTap: () async {
              Navigator.pop(ctx);
              final ok = await app.pickSubtitle();
              if (ok && context.mounted) toast(context, t('sub_added'));
            },
          ),
          ListTile(
            leading: Icon(Icons.subtitles_off_rounded, color: cur == 'no' ? C.green : C.muted),
            title: Text(t('no_subtitles')),
            trailing: cur == 'no' ? const Icon(Icons.check_rounded, color: C.green) : null,
            onTap: () {
              app.player.setSubtitleTrack(SubtitleTrack.no());
              Navigator.pop(ctx);
            },
          ),
          for (final tr in list)
            ListTile(
              leading: Icon(Icons.subtitles_rounded, color: tr.id == cur ? C.green : C.muted),
              title: Text(_trackName(tr.id, tr.title, tr.language, '#')),
              trailing: tr.id == cur ? const Icon(Icons.check_rounded, color: C.green) : null,
              onTap: () {
                app.player.setSubtitleTrack(tr);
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
              _sheetTitle(t('options')),
              if (it != null) ...[
                ListTile(
                  leading: Icon(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: fav ? C.red : C.muted),
                  title: Text(fav ? t('remove_fav') : t('add_fav')),
                  onTap: () => app.toggleFav(it.path),
                ),
                ListTile(
                  leading: const Icon(Icons.playlist_add_rounded, color: C.muted),
                  title: Text(t('add_to_playlist')),
                  onTap: () {
                    Navigator.pop(ctx);
                    pickPlaylist(context, it);
                  },
                ),
              ],
              ListTile(
                leading: const Icon(Icons.tune_rounded, color: C.muted),
                title: Text(t('equalizer')),
                trailing: Text(app.eqOn ? t('on') : t('off'), style: const TextStyle(color: C.green, fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  openEqualizer(context);
                },
              ),
              ListTile(
                leading: Icon(app.mode == PlaylistMode.single ? Icons.repeat_one_rounded : Icons.repeat_rounded, color: C.muted),
                title: Text(t('repeat')),
                trailing: Text(
                  switch (app.mode) {
                    PlaylistMode.none => t('repeat_off'),
                    PlaylistMode.loop => t('repeat_all'),
                    PlaylistMode.single => t('repeat_one'),
                  },
                  style: const TextStyle(color: C.green, fontWeight: FontWeight.w700),
                ),
                onTap: app.cycleMode,
              ),
              const Divider(indent: 16, endIndent: 16),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
                child: Row(children: [
                  const Icon(Icons.bedtime_rounded, color: C.muted),
                  const SizedBox(width: 14),
                  Text(t('sleep_timer'), style: const TextStyle(fontSize: 16)),
                  const Spacer(),
                  if (left != null) Text(tf('min_left', [left.inMinutes + 1]), style: const TextStyle(color: C.green)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  Pill(label: t('off'), selected: app.sleepAt == null, onTap: () => app.setSleep(null)),
                  for (final m in [15, 30, 45, 60, 90])
                    Pill(
                        label: '$m ${t('min')}',
                        selected: false,
                        onTap: () {
                          app.setSleep(Duration(minutes: m));
                          toast(context, tf('sleep_set', [m]));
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
