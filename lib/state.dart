import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

const videoExt = {
  'mp4', 'mkv', 'avi', 'wmv', 'mov', 'flv', 'webm', 'm4v', '3gp', 'ts', 'mts', 'm2ts',
  'mpg', 'mpeg', 'vob', 'asf', 'f4v', 'rm', 'rmvb', 'divx', 'ogv', 'm3u8',
};
const audioExt = {
  'mp3', 'm4a', 'aac', 'wav', 'flac', 'ogg', 'oga', 'opus', 'wma', 'amr', 'ape', 'mka',
  'ac3', 'dts', 'aiff', 'alac', 'mid', 'midi',
};
const subExt = {'srt', 'ass', 'ssa', 'vtt', 'sub'};

String extOf(String p) {
  final s = p.split('?').first;
  final i = s.lastIndexOf('.');
  if (i < 0 || i < s.lastIndexOf('/') || i < s.lastIndexOf('\\')) return '';
  return s.substring(i + 1).toLowerCase();
}

String baseName(String p) {
  var n = p.split(RegExp(r'[\\/]')).where((s) => s.isNotEmpty).lastOrNull ?? p;
  try {
    n = Uri.decodeComponent(n);
  } catch (_) {}
  return n;
}

String titleOf(String p) {
  final n = baseName(p);
  final i = n.lastIndexOf('.');
  return (i > 0 ? n.substring(0, i) : n).replaceAll('_', ' ');
}

String fmtDur(Duration d) {
  final t = d.inSeconds;
  final h = t ~/ 3600, m = (t % 3600) ~/ 60, s = t % 60;
  final ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$ss' : '${m.toString().padLeft(2, '0')}:$ss';
}

int fnv(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h;
}

enum Kind { video, audio }

Kind? kindOf(String p) {
  if (p.startsWith('http')) return Kind.video;
  final e = extOf(p);
  if (videoExt.contains(e)) return Kind.video;
  if (audioExt.contains(e)) return Kind.audio;
  return null;
}

class MediaItem {
  MediaItem(this.path, this.kind, {this.modified, this.size});
  final String path;
  final Kind kind;
  final DateTime? modified;
  final int? size;

  bool get isUrl => path.startsWith('http');
  bool get isVideo => kind == Kind.video;
  String get title => isUrl ? baseName(path.split('?').first) : titleOf(path);
  String get ext => isUrl ? 'رابط' : extOf(path).toUpperCase();
  String get folder {
    if (isUrl) return Uri.tryParse(path)?.host ?? '';
    final parts = path.split(RegExp(r'[\\/]')).where((s) => s.isNotEmpty).toList();
    return parts.length > 1 ? parts[parts.length - 2] : '';
  }
}

class HistoryEntry {
  HistoryEntry(this.path, this.pos, this.dur, this.at);
  final String path;
  int pos;
  int dur;
  int at;
  double get progress => dur > 0 ? (pos / dur).clamp(0.0, 1.0) : 0.0;
  Map<String, dynamic> toJson() => {'p': path, 'o': pos, 'd': dur, 'a': at};
  static HistoryEntry fromJson(Map<String, dynamic> j) =>
      HistoryEntry(j['p'] as String, (j['o'] ?? 0) as int, (j['d'] ?? 0) as int, (j['a'] ?? 0) as int);
}

const eqBands = [60, 230, 910, 3600, 14000];
const eqLabels = ['60', '230', '910', '3.6K', '14K'];
const eqPresets = <String, List<double>>{
  'normal': [0, 0, 0, 0, 0],
  'rock': [5, 3, -2, 3, 5],
  'pop': [-1, 2, 4, 2, -1],
  'classical': [3, 1, -1, 2, 4],
  'jazz': [3, 2, -1, 2, 3],
  'dance': [6, 4, 0, 2, 4],
  'bass': [8, 5, 0, 0, 0],
  'vocal': [-2, 0, 4, 3, 0],
};
const eqPresetNames = <String, String>{
  'normal': 'عادي',
  'rock': 'روك',
  'pop': 'بوب',
  'classical': 'كلاسيك',
  'jazz': 'جاز',
  'dance': 'دانس',
  'bass': 'بيز',
  'vocal': 'غناء',
};

final app = AppState();

/// Selected tab of the main shell.
/// 0 home · 1 library · 2 queue · 3 favourites · 4 history · 5 settings · 6 more (mobile)
final nav = ValueNotifier<int>(0);

class AppState extends ChangeNotifier {
  final Player player = Player();
  late final VideoController controller = VideoController(player);
  SharedPreferences? _prefs;
  final _subs = <StreamSubscription>[];

  // library
  final Map<String, MediaItem> library = {};
  List<MediaItem> sorted = [];
  List<String> folders = [];
  List<String> extraFiles = [];
  Set<String> favorites = {};
  List<HistoryEntry> history = [];
  Map<String, int> durations = {};
  Map<String, String> thumbs = {};
  bool scanning = false;
  bool resume = true;
  String? _thumbDir;

  // playback
  List<MediaItem> queue = [];
  int index = -1;
  bool playing = false, shuffle = false, hasVideo = false, buffering = false;
  PlaylistMode mode = PlaylistMode.none;
  double rate = 1, volume = 100;
  double _volBeforeMute = 100;
  Tracks tracks = Tracks();
  String? lastError;

  // equalizer / effects
  bool eqOn = false, bass = false, surround = false, loud = false;
  List<double> gains = [0, 0, 0, 0, 0];
  String preset = 'normal';

  // sleep timer
  Timer? _sleep;
  DateTime? sleepAt;

  // ui
  String query = '';
  Kind? filter;

  String? _curPath;
  bool _thumbTried = false;
  int _lastSave = 0;
  int? _pendingSeekMs;

  MediaItem? get current => index >= 0 && index < queue.length ? queue[index] : null;
  int get videoCount => library.values.where((m) => m.isVideo).length;
  int get audioCount => library.values.where((m) => !m.isVideo).length;

  MediaItem itemFor(String path) {
    final k = library[path];
    if (k != null) return k;
    return MediaItem(path, kindOf(path) ?? Kind.video);
  }

  bool exists(String path) {
    if (path.startsWith('http')) return true;
    try {
      return File(path).existsSync();
    } catch (_) {
      return false;
    }
  }

  // ---------------------------------------------------------------- init
  Future<void> init(List<String> args) async {
    try {
      _prefs = await SharedPreferences.getInstance();
      _load();
    } catch (_) {}
    try {
      final d = await getApplicationSupportDirectory();
      final t = Directory('${d.path}${Platform.pathSeparator}thumbs');
      await t.create(recursive: true);
      _thumbDir = t.path;
    } catch (_) {}
    _listen();
    _applyAf();
    if (args.isNotEmpty) unawaited(playPaths(args));
    unawaited(scan());
  }

  void _listen() {
    _subs.addAll([
      player.stream.playlist.listen((p) {
        queue = p.medias.map((m) => itemFor((m.extras?['p'] as String?) ?? m.uri)).toList();
        index = p.index;
        _onIndex();
        notifyListeners();
      }),
      player.stream.playing.listen((v) {
        playing = v;
        notifyListeners();
      }),
      player.stream.buffering.listen((v) {
        buffering = v;
        notifyListeners();
      }),
      player.stream.tracks.listen((t) {
        tracks = t;
        notifyListeners();
      }),
      player.stream.width.listen((w) {
        hasVideo = (w ?? 0) > 0;
        notifyListeners();
      }),
      player.stream.rate.listen((r) {
        rate = r;
        notifyListeners();
      }),
      player.stream.volume.listen((v) {
        volume = v;
        notifyListeners();
      }),
      player.stream.duration.listen(_onDuration),
      player.stream.position.listen(_onPosition),
      player.stream.error.listen((e) {
        lastError = e;
        notifyListeners();
      }),
    ]);
  }

  void _onIndex() {
    final c = current;
    if (c == null || c.path == _curPath) return;
    _saveProgress(force: true);
    _curPath = c.path;
    _thumbTried = false;
    _pendingSeekMs = null;
    HistoryEntry? h;
    for (final e in history) {
      if (e.path == c.path) h = e;
    }
    if (resume && h != null && h.pos > 15000 && (h.dur == 0 || h.pos < h.dur - 15000)) {
      _pendingSeekMs = h.pos;
    }
    _touchHistory(c.path);
  }

  void _onDuration(Duration d) {
    final p = _curPath;
    if (p == null || d.inMilliseconds <= 0) return;
    durations[p] = d.inMilliseconds;
    final s = _pendingSeekMs;
    if (s != null) {
      _pendingSeekMs = null;
      player.seek(Duration(milliseconds: s));
    }
  }

  void _onPosition(Duration pos) {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastSave > 5000) {
      _lastSave = now;
      _saveProgress();
    }
    final p = _curPath;
    if (p != null && !_thumbTried && hasVideo && playing && pos.inSeconds >= 4 && thumbs[p] == null && _thumbDir != null) {
      _thumbTried = true;
      unawaited(_captureThumb(p));
    }
  }

  Future<void> _captureThumb(String path) async {
    try {
      final bytes = await player.screenshot();
      if (bytes == null || bytes.isEmpty) return;
      final f = File('$_thumbDir${Platform.pathSeparator}${fnv(path).toRadixString(16)}.jpg');
      await f.writeAsBytes(bytes, flush: true);
      thumbs[path] = f.path;
      _save();
      notifyListeners();
    } catch (_) {}
  }

  void _touchHistory(String path) {
    history.removeWhere((e) => e.path == path);
    final pos = 0;
    history.insert(0, HistoryEntry(path, pos, durations[path] ?? 0, DateTime.now().millisecondsSinceEpoch));
    if (history.length > 200) history = history.sublist(0, 200);
    _save();
  }

  void _saveProgress({bool force = false}) {
    final p = _curPath;
    if (p == null) return;
    final pos = player.state.position.inMilliseconds;
    final dur = player.state.duration.inMilliseconds;
    for (final e in history) {
      if (e.path == p) {
        if (pos > 0 || force) e.pos = pos;
        if (dur > 0) e.dur = dur;
        e.at = DateTime.now().millisecondsSinceEpoch;
        break;
      }
    }
    _save();
  }

  // ---------------------------------------------------------------- persistence
  void _load() {
    final p = _prefs;
    if (p == null) return;
    folders = p.getStringList('folders') ?? [];
    extraFiles = p.getStringList('files') ?? [];
    favorites = (p.getStringList('favs') ?? []).toSet();
    resume = p.getBool('resume') ?? true;
    try {
      history = ((jsonDecode(p.getString('history') ?? '[]') as List).cast<Map<String, dynamic>>())
          .map(HistoryEntry.fromJson)
          .toList();
    } catch (_) {}
    try {
      durations = Map<String, int>.from(jsonDecode(p.getString('durations') ?? '{}') as Map);
    } catch (_) {}
    try {
      thumbs = Map<String, String>.from(jsonDecode(p.getString('thumbs') ?? '{}') as Map);
    } catch (_) {}
    try {
      final e = jsonDecode(p.getString('eq') ?? '{}') as Map<String, dynamic>;
      eqOn = e['on'] == true;
      bass = e['bass'] == true;
      surround = e['sur'] == true;
      loud = e['loud'] == true;
      preset = (e['preset'] as String?) ?? 'normal';
      final g = e['g'];
      if (g is List && g.length == 5) gains = g.map((v) => (v as num).toDouble()).toList();
    } catch (_) {}
  }

  void _save() {
    final p = _prefs;
    if (p == null) return;
    p.setStringList('folders', folders);
    p.setStringList('files', extraFiles);
    p.setStringList('favs', favorites.toList());
    p.setBool('resume', resume);
    p.setString('history', jsonEncode(history.map((e) => e.toJson()).toList()));
    p.setString('durations', jsonEncode(durations));
    p.setString('thumbs', jsonEncode(thumbs));
    p.setString('eq', jsonEncode({'on': eqOn, 'bass': bass, 'sur': surround, 'loud': loud, 'preset': preset, 'g': gains}));
  }

  // ---------------------------------------------------------------- library
  List<String> get autoFolders {
    if (Platform.isAndroid) {
      return ['Movies', 'Music', 'Download', 'DCIM', 'Videos', 'Podcasts', 'Recordings', 'Audiobooks', 'Telegram', 'Documents']
          .map((d) => '/storage/emulated/0/$d')
          .toList();
    }
    final h = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
    if (h == null) return [];
    final sep = Platform.pathSeparator;
    return ['Videos', 'Music', 'Downloads', 'Desktop', 'Movies'].map((d) => '$h$sep$d').toList();
  }

  Future<void> scan() async {
    if (scanning) return;
    scanning = true;
    notifyListeners();
    if (Platform.isAndroid) {
      try {
        await [Permission.videos, Permission.audio, Permission.storage].request();
      } catch (_) {}
    }
    final found = <String, MediaItem>{};
    for (final d in {...autoFolders, ...folders}) {
      await _scanDir(Directory(d), found);
    }
    for (final f in extraFiles) {
      final k = kindOf(f);
      if (k == null) continue;
      try {
        final file = File(f);
        if (await file.exists()) found[f] = MediaItem(f, k, modified: (await file.stat()).modified);
      } catch (_) {}
    }
    library
      ..clear()
      ..addAll(found);
    _sort();
    scanning = false;
    notifyListeners();
  }

  Future<void> _scanDir(Directory d, Map<String, MediaItem> out) async {
    try {
      if (!await d.exists()) return;
      final sep = Platform.pathSeparator;
      await for (final e in d.list(recursive: true, followLinks: false).handleError((_) {})) {
        if (e is! File) continue;
        final k = kindOf(e.path);
        if (k == null || e.path.contains('$sep.')) continue;
        try {
          final st = await e.stat();
          if (st.size < 60 * 1024) continue; // skip ringtones / notification sounds
          out[e.path] = MediaItem(e.path, k, modified: st.modified, size: st.size);
        } catch (_) {}
      }
    } catch (_) {}
  }

  void _sort() {
    sorted = library.values.toList()
      ..sort((a, b) => (b.modified ?? DateTime(2000)).compareTo(a.modified ?? DateTime(2000)));
  }

  List<MediaItem> filtered({Kind? kind}) {
    final q = query.trim().toLowerCase();
    return sorted.where((m) => (kind == null || m.kind == kind) && (q.isEmpty || m.title.toLowerCase().contains(q))).toList();
  }

  List<MediaItem> get favoriteItems => favorites.where(exists).map(itemFor).toList();

  List<HistoryEntry> get validHistory => history.where((e) => exists(e.path)).toList();

  Future<void> addFolder() async {
    final d = await FilePicker.getDirectoryPath(dialogTitle: 'اختار فولدر فيه ميديا');
    if (d == null || folders.contains(d)) return;
    folders.add(d);
    _save();
    await scan();
  }

  void removeFolder(String d) {
    folders.remove(d);
    _save();
    scan();
  }

  Future<void> pickAndPlay() async {
    final files = await FilePicker.pickFiles(
      type: Platform.isAndroid ? FileType.any : FileType.custom,
      allowedExtensions: Platform.isAndroid ? null : [...videoExt, ...audioExt, ...subExt],
      dialogTitle: 'اختار ملفات صوت أو فيديو',
    );
    final paths = files.map((f) => f.path).whereType<String>().toList();
    if (paths.isEmpty) return;
    if (!Platform.isAndroid) {
      for (final p in paths) {
        if (kindOf(p) != null && !extraFiles.contains(p) && !library.containsKey(p)) {
          extraFiles.add(p);
          library[p] = MediaItem(p, kindOf(p)!, modified: DateTime.now());
        }
      }
      _sort();
      _save();
    }
    await playPaths(paths);
  }

  Future<void> playPaths(List<String> paths) async {
    final subs = paths.where((p) => subExt.contains(extOf(p))).toList();
    final items = paths.where((p) => !subExt.contains(extOf(p))).map(itemFor).toList();
    if (items.isNotEmpty) await playItems(items, 0);
    if (subs.isNotEmpty) await addSubtitle(subs.first);
  }

  void removeFromLibrary(MediaItem m) {
    library.remove(m.path);
    extraFiles.remove(m.path);
    _sort();
    _save();
    notifyListeners();
  }

  void toggleFav(String path) {
    favorites.contains(path) ? favorites.remove(path) : favorites.add(path);
    _save();
    notifyListeners();
  }

  void clearHistory() {
    history.clear();
    _save();
    notifyListeners();
  }

  void setResume(bool v) {
    resume = v;
    _save();
    notifyListeners();
  }

  void setQuery(String q) {
    query = q;
    notifyListeners();
  }

  // ---------------------------------------------------------------- playback
  Media _media(MediaItem m) => Media(m.path, extras: {'p': m.path});

  Future<void> playItems(List<MediaItem> list, int i) async {
    if (list.isEmpty) return;
    await player.open(Playlist(list.map(_media).toList(), index: i.clamp(0, list.length - 1)));
  }

  Future<void> enqueue(MediaItem m) async {
    if (queue.isEmpty) return playItems([m], 0);
    await player.add(_media(m));
  }

  Future<void> clearQueue() async {
    _saveProgress(force: true);
    await player.stop();
    queue = [];
    index = -1;
    _curPath = null;
    notifyListeners();
  }

  void playPause() => queue.isEmpty ? null : player.playOrPause();
  void next() => player.next();
  void previous() {
    if (player.state.position.inSeconds > 3) {
      player.seek(Duration.zero);
    } else {
      player.previous();
    }
  }

  void seekBy(int seconds) {
    final d = player.state.duration;
    var t = player.state.position + Duration(seconds: seconds);
    if (t < Duration.zero) t = Duration.zero;
    if (d > Duration.zero && t > d) t = d;
    player.seek(t);
  }

  void setRate(double r) => player.setRate(r);
  void setVolume(double v) => player.setVolume(v.clamp(0, 100).toDouble());
  void toggleMute() {
    if (volume > 0) {
      _volBeforeMute = volume;
      setVolume(0);
    } else {
      setVolume(_volBeforeMute == 0 ? 80 : _volBeforeMute);
    }
  }

  void toggleShuffle() {
    shuffle = !shuffle;
    player.setShuffle(shuffle);
    notifyListeners();
  }

  void cycleMode() {
    mode = switch (mode) {
      PlaylistMode.none => PlaylistMode.loop,
      PlaylistMode.loop => PlaylistMode.single,
      PlaylistMode.single => PlaylistMode.none,
    };
    player.setPlaylistMode(mode);
    notifyListeners();
  }

  Future<void> addSubtitle(String path) async {
    await player.setSubtitleTrack(SubtitleTrack.uri(path, title: baseName(path)));
  }

  Future<bool> pickSubtitle() async {
    final f = await FilePicker.pickFile(
      type: Platform.isAndroid ? FileType.any : FileType.custom,
      allowedExtensions: Platform.isAndroid ? null : subExt.toList(),
      dialogTitle: 'اختار ملف ترجمة',
    );
    final p = f?.path;
    if (p == null) return false;
    await addSubtitle(p);
    return true;
  }

  void setSleep(Duration? d) {
    _sleep?.cancel();
    if (d == null) {
      sleepAt = null;
    } else {
      sleepAt = DateTime.now().add(d);
      _sleep = Timer(d, () {
        player.pause();
        sleepAt = null;
        notifyListeners();
      });
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------- equalizer
  void setEqOn(bool v) {
    eqOn = v;
    _eqChanged();
  }

  void setGain(int i, double v) {
    gains[i] = v.clamp(-12, 12).toDouble();
    preset = 'custom';
    _eqChanged();
  }

  void applyPreset(String k) {
    final g = eqPresets[k];
    if (g == null) return;
    gains = [...g];
    preset = k;
    eqOn = true;
    _eqChanged();
  }

  void setBass(bool v) {
    bass = v;
    if (v) eqOn = true;
    _eqChanged();
  }

  void setSurround(bool v) {
    surround = v;
    if (v) eqOn = true;
    _eqChanged();
  }

  void setLoud(bool v) {
    loud = v;
    if (v) eqOn = true;
    _eqChanged();
  }

  void _eqChanged() {
    _applyAf();
    _save();
    notifyListeners();
  }

  void _applyAf() {
    final f = <String>[];
    if (eqOn) {
      for (var i = 0; i < 5; i++) {
        if (gains[i].abs() >= 0.5) f.add('equalizer=f=${eqBands[i]}:t=o:w=1.2:g=${gains[i].toStringAsFixed(1)}');
      }
      if (bass) f.add('bass=g=8:f=110');
      if (surround) f.add('extrastereo=m=1.8');
      if (loud) f.add('dynaudnorm=f=150:g=15');
    }
    final af = f.isEmpty ? '' : 'lavfi=[${f.join(',')}]';
    try {
      (player.platform as dynamic).setProperty('af', af);
    } catch (e) {
      if (kDebugMode) print('af: $e');
    }
  }

  @override
  void dispose() {
    _saveProgress(force: true);
    for (final s in _subs) {
      s.cancel();
    }
    player.dispose();
    super.dispose();
  }
}
