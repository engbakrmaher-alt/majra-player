import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

// Majra palette
const kAccent = Color(0xFF7C3AED); // violet - primary
const kBlue = Color(0xFF3B6BFF); // electric blue - secondary
const kGlow = Color(0xFF22D3EE); // neon cyan - glow only
const kBg = Color(0xFF0A0B1E); // deep space
const kSurface = Color(0xFF15173A); // cards & lists
const kText = Color(0xFFF2F3FF);
const kMuted = Color(0xFF9A9CC4);
const kGradient = LinearGradient(colors: [kAccent, kBlue]);

const mediaExt = [
  'mp3', 'mp4', 'mkv', 'avi', 'wmv', 'mov', 'flv', 'webm', 'm4a', 'm4v',
  'aac', 'wav', 'flac', 'ogg', 'oga', 'opus', 'wma', '3gp', 'ts', 'mts',
  'm2ts', 'mpg', 'mpeg', 'vob', 'amr', 'ape', 'mka', 'ac3', 'dts', 'asf',
  'f4v', 'rm', 'rmvb', 'divx', 'm3u', 'm3u8', 'srt', 'ass', 'ssa', 'vtt', 'sub',
];
const subExt = ['srt', 'ass', 'ssa', 'vtt', 'sub'];

String extOf(String p) {
  final i = p.lastIndexOf('.');
  return i < 0 ? '' : p.substring(i + 1).toLowerCase();
}

bool isSub(String p) => subExt.contains(extOf(p));

String nameOf(String uri) {
  var n = uri.split(RegExp(r'[\\/]')).last;
  try {
    n = Uri.decodeComponent(n);
  } catch (_) {}
  return n.isEmpty ? uri : n;
}

void main(List<String> args) {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  final initial = args.where((a) => a.startsWith('http') || File(a).existsSync()).toList();
  runApp(App(initial: initial));
}

class App extends StatelessWidget {
  const App({super.key, required this.initial});
  final List<String> initial;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Majra Player',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      themeMode: ThemeMode.dark,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: kAccent),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: const ColorScheme.dark(
          primary: kAccent,
          secondary: kBlue,
          tertiary: kGlow,
          surface: kBg,
          surfaceContainer: kSurface,
          surfaceContainerHigh: kSurface,
          onSurface: kText,
          onSurfaceVariant: kMuted,
        ),
        scaffoldBackgroundColor: kBg,
        appBarTheme: const AppBarTheme(backgroundColor: kBg, foregroundColor: kText, elevation: 0),
        dividerColor: kSurface,
        sliderTheme: const SliderThemeData(activeTrackColor: kAccent, thumbColor: kText),
      ),
      home: PlayerPage(initial: initial),
    );
  }
}

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key, required this.initial});
  final List<String> initial;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  final Player player = Player();
  late final VideoController controller = VideoController(player);
  final List<StreamSubscription> _subs = [];

  Playlist playlist = Playlist([]);
  Tracks tracks = Tracks();
  bool playing = false;
  bool shuffle = false;
  bool hasVideo = false;
  PlaylistMode mode = PlaylistMode.none;
  double rate = 1.0;

  @override
  void initState() {
    super.initState();
    _subs.addAll([
      player.stream.playlist.listen((p) => setState(() => playlist = p)),
      player.stream.playing.listen((p) => setState(() => playing = p)),
      player.stream.tracks.listen((t) => setState(() => tracks = t)),
      player.stream.width.listen((w) => setState(() => hasVideo = (w ?? 0) > 0)),
      player.stream.error.listen((e) => toast('خطأ في التشغيل: $e')),
    ]);
    if (widget.initial.isNotEmpty) addPaths(widget.initial);
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    player.dispose();
    super.dispose();
  }

  void toast(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  String? get current {
    if (playlist.medias.isEmpty) return null;
    final i = playlist.index.clamp(0, playlist.medias.length - 1);
    return nameOf(playlist.medias[i].uri);
  }

  Future<void> addPaths(List<String> paths) async {
    final subs = paths.where(isSub).toList();
    final medias = paths.where((p) => !isSub(p)).map((p) => Media(p)).toList();
    if (medias.isNotEmpty) {
      if (playlist.medias.isEmpty) {
        await player.open(Playlist(medias));
      } else {
        for (final m in medias) {
          await player.add(m);
        }
        toast('اتضاف ${medias.length} ملف للقائمة');
      }
    }
    if (subs.isNotEmpty) await loadSub(subs.first);
  }

  Future<void> pickMedia() async {
    final r = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: Platform.isAndroid ? FileType.any : FileType.custom,
      allowedExtensions: Platform.isAndroid ? null : mediaExt,
      dialogTitle: 'اختار ملفات صوت أو فيديو',
    );
    if (r == null) return;
    await addPaths(r.files.map((f) => f.path).whereType<String>().toList());
  }

  Future<void> pickSub() async {
    if (playlist.medias.isEmpty) return toast('شغّل فيديو الأول وبعدين ضيف الترجمة');
    final r = await FilePicker.platform.pickFiles(
      type: Platform.isAndroid ? FileType.any : FileType.custom,
      allowedExtensions: Platform.isAndroid ? null : subExt,
      dialogTitle: 'اختار ملف ترجمة',
    );
    final p = r?.files.single.path;
    if (p != null) await loadSub(p);
  }

  Future<void> loadSub(String path) async {
    await player.setSubtitleTrack(SubtitleTrack.uri(path, title: nameOf(path)));
    toast('اتضافت الترجمة: ${nameOf(path)}');
  }

  Future<void> openUrl() async {
    final c = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تشغيل رابط'),
        content: TextField(
          controller: c,
          autofocus: true,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(hintText: 'https://...  (mp4, m3u8, mp3...)'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('شغّل')),
        ],
      ),
    );
    if (url != null && url.trim().isNotEmpty) await addPaths([url.trim()]);
  }

  void cycleMode() {
    final next = {
      PlaylistMode.none: PlaylistMode.loop,
      PlaylistMode.loop: PlaylistMode.single,
      PlaylistMode.single: PlaylistMode.none,
    }[mode]!;
    player.setPlaylistMode(next);
    setState(() => mode = next);
    toast({
      PlaylistMode.none: 'التكرار مقفول',
      PlaylistMode.loop: 'تكرار القائمة كلها',
      PlaylistMode.single: 'تكرار الملف ده',
    }[next]!);
  }

  void showTracks() {
    final audio = tracks.audio.where((t) => t.id != 'auto' && t.id != 'no').toList();
    final subs = tracks.subtitle.where((t) => t.id != 'auto').toList();
    String label(String id, String? title, String? lang) =>
        id == 'no' ? 'بدون' : [title, lang].whereType<String>().where((s) => s.isNotEmpty).join(' · ').ifEmpty('مسار $id');
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        children: [
          const ListTile(title: Text('الصوت', style: TextStyle(fontWeight: FontWeight.bold))),
          if (audio.isEmpty) const ListTile(title: Text('مسار واحد بس')),
          for (final t in audio)
            ListTile(
              leading: const Icon(Icons.audiotrack),
              title: Text(label(t.id, t.title, t.language)),
              onTap: () {
                player.setAudioTrack(t);
                Navigator.pop(ctx);
              },
            ),
          const Divider(),
          ListTile(
            title: const Text('الترجمة', style: TextStyle(fontWeight: FontWeight.bold)),
            trailing: TextButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                pickSub();
              },
              icon: const Icon(Icons.add),
              label: const Text('من ملف'),
            ),
          ),
          for (final t in subs)
            ListTile(
              leading: const Icon(Icons.subtitles),
              title: Text(label(t.id, t.title, t.language)),
              onTap: () {
                player.setSubtitleTrack(t);
                Navigator.pop(ctx);
              },
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget buildStage() {
    final empty = playlist.medias.isEmpty;
    return Container(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Video(controller: controller),
          if (!empty && !hasVideo)
            IgnorePointer(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.graphic_eq, size: 96, color: (playing ? kGlow : kAccent).withValues(alpha: playing ? 1 : .6)),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(current ?? '',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 18)),
                    ),
                  ],
                ),
              ),
            ),
          if (empty)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ShaderMask(
                    shaderCallback: (r) => kGradient.createShader(r),
                    child: const Text('Majra Player',
                        style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: 8),
                  const Text('افتح أي ملف صوت أو فيديو',
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text('MP3 · MP4 · MKV · AVI · WMV · FLAC · وغيرهم',
                      style: TextStyle(color: kMuted)),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: pickMedia,
                    icon: const Icon(Icons.folder_open),
                    label: const Text('افتح ملفات'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget buildBar() {
    final cs = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'عشوائي',
              color: shuffle ? kAccent : null,
              icon: const Icon(Icons.shuffle),
              onPressed: () {
                setState(() => shuffle = !shuffle);
                player.setShuffle(shuffle);
              },
            ),
            IconButton(tooltip: 'السابق', icon: const Icon(Icons.skip_previous), iconSize: 32, onPressed: player.previous),
            const SizedBox(width: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: kGradient,
                boxShadow: [BoxShadow(color: kGlow.withValues(alpha: playing ? .45 : .2), blurRadius: 22)],
              ),
              child: IconButton(
                color: Colors.white,
                iconSize: 40,
                icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                onPressed: playlist.medias.isEmpty ? pickMedia : player.playOrPause,
              ),
            ),
            const SizedBox(width: 8),
            IconButton(tooltip: 'التالي', icon: const Icon(Icons.skip_next), iconSize: 32, onPressed: player.next),
            IconButton(
              tooltip: 'تكرار',
              color: mode == PlaylistMode.none ? cs.onSurfaceVariant : kAccent,
              icon: Icon(mode == PlaylistMode.single ? Icons.repeat_one : Icons.repeat),
              onPressed: cycleMode,
            ),
          ],
        ),
      ),
    );
  }

  Widget buildList() {
    final medias = playlist.medias;
    if (medias.isEmpty) {
      return const Center(child: Text('القائمة فاضية', style: TextStyle(color: kMuted)));
    }
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      itemCount: medias.length,
      onReorder: (a, b) {
        if (b > a) b--;
        player.move(a, b);
      },
      itemBuilder: (ctx, i) {
        final sel = i == playlist.index;
        return ListTile(
          key: ValueKey('${medias[i].uri}#$i'),
          selected: sel,
          selectedTileColor: kSurface,
          selectedColor: kText,
          leading: ReorderableDragStartListener(
            index: i,
            child: sel && playing ? const Icon(Icons.equalizer, color: kGlow) : Text('${i + 1}', style: TextStyle(color: sel ? kAccent : kMuted)),
          ),
          title: Text(nameOf(medias[i].uri), maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(extOf(medias[i].uri).toUpperCase()),
          trailing: IconButton(icon: const Icon(Icons.close, size: 20), onPressed: () => player.remove(i)),
          onTap: () => player.jump(i),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width > 900;
    final appBar = AppBar(
      title: Text(current ?? 'Majra Player', overflow: TextOverflow.ellipsis),
      actions: [
        IconButton(tooltip: 'افتح ملفات', icon: const Icon(Icons.folder_open), onPressed: pickMedia),
        IconButton(tooltip: 'تشغيل رابط', icon: const Icon(Icons.link), onPressed: openUrl),
        IconButton(tooltip: 'الصوت والترجمة', icon: const Icon(Icons.subtitles_outlined), onPressed: showTracks),
        PopupMenuButton<double>(
          tooltip: 'السرعة',
          icon: Text('${rate}x', style: const TextStyle(fontWeight: FontWeight.bold)),
          onSelected: (r) {
            player.setRate(r);
            setState(() => rate = r);
          },
          itemBuilder: (_) => [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]
              .map((r) => PopupMenuItem(value: r, child: Text('${r}x')))
              .toList(),
        ),
      ],
    );
    if (wide) {
      return Scaffold(
        appBar: appBar,
        body: Row(
          children: [
            Expanded(child: Column(children: [Expanded(child: buildStage()), buildBar()])),
            const VerticalDivider(width: 1),
            SizedBox(width: 340, child: buildList()),
          ],
        ),
      );
    }
    return Scaffold(
      appBar: appBar,
      body: Column(
        children: [
          AspectRatio(aspectRatio: 16 / 9, child: buildStage()),
          buildBar(),
          const Divider(height: 1),
          Expanded(child: buildList()),
        ],
      ),
    );
  }
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}
