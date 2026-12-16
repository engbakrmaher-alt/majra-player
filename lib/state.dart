import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'i18n.dart';
import 'online.dart';

const appVersion = '1.3';

const videoExt = {
  'mp4',
  'mkv',
  'avi',
  'wmv',
  'mov',
  'flv',
  'webm',
  'm4v',
  '3gp',
  'ts',
  'mts',
  'm2ts',
  'mpg',
  'mpeg',
  'vob',
  'asf',
  'f4v',
  'rm',
  'rmvb',
  'divx',
  'ogv',
  'm3u8',
};
const audioExt = {
  'mp3',
  'm4a',
  'aac',
  'wav',
  'flac',
  'ogg',
  'oga',
  'opus',
  'wma',
  'amr',
  'ape',
  'mka',
  'ac3',
  'dts',
  'aiff',
  'alac',
  'mid',
  'midi',
};
const subExt = {'srt', 'ass', 'ssa', 'vtt', 'sub'};
const _tagExt = {'mp3', 'm4a', 'flac', 'ogg', 'opus', 'oga', 'wav', 'aiff', 'ape', 'mp4'};

String extOf(String p) {
  final s = p.split('?').first;
  final i = s.lastIndexOf('.');
  if (i < 0 || i < s.lastIndexOf('/') || i < s.lastIndexOf('\\')) return '';
  return s.substring(i + 1).toLowerCase();
}

String baseName(String p) {
  var n = p.split('?').first.split(RegExp(r'[\\/]')).where((s) => s.isNotEmpty).lastOrNull ?? p;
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
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$ss' : '$m:$ss';
}

final _reDash = RegExp(r'\s[-–—]\s');
final _reDigits = RegExp(r'^\d+$');
final _reLeadNum = RegExp(r'^\s*\d{1,4}\b');
final _reSep = RegExp(r'[\\/]');
final _reTashkeel = RegExp('[ً-ْـ]');
final _reAlef = RegExp('[أإآ]');
final _rePrefix = RegExp(r'^(الشيخ|الشيخة|القارئ|المنشد|المطرب|المطربة|الفنان|الفنانة|sheikh|shaikh|sheik|qari|dr\.?)\s+');
final _rePunct = RegExp(r'[^\p{L}\p{N}\s]', unicode: true);
final _reSpaces = RegExp(r'\s+');

int _dashAt(String t) {
  final m = _reDash.firstMatch(t);
  if (m == null) return -1;
  final left = t.substring(0, m.start).trim();
  if (left.isEmpty || left.length > 40 || _reDigits.hasMatch(left)) return -1;
  return m.start;
}

const _genericDirs = {
  'music',
  'audio',
  'audios',
  'download',
  'downloads',
  'documents',
  'telegram',
  'telegram audio',
  'recordings',
  'podcasts',
  'audiobooks',
  'movies',
  'videos',
  'dcim',
  'whatsapp',
  'whatsapp audio',
  'media',
  'sounds',
  'songs',
  'mp3',
  'majra downloads',
  'desktop',
  '0',
  'emulated',
  'اغاني',
  'أغاني',
  'موسيقى',
  'تحميلات',
  'قران',
  'قرآن',
  'القرآن',
  'القران',
  'القرآن الكريم',
  'القران الكريم',
};

/// Artist guessed from "Artist - Title" file names, or from the folder name when
/// the files are numbered (e.g. a reciter's folder of 001.mp3, 002.mp3 …).
String guessArtist(String path) {
  final t = titleOf(path);
  final i = _dashAt(t);
  if (i > 0) return t.substring(0, i).trim();
  if (_reLeadNum.hasMatch(t)) {
    final parts = path.split(_reSep).where((s) => s.isNotEmpty).toList();
    if (parts.length > 1) {
      final d = parts[parts.length - 2].replaceAll('_', ' ').trim();
      if (d.isNotEmpty && !_genericDirs.contains(d.toLowerCase()) && !_reDigits.hasMatch(d)) return d;
    }
  }
  return '';
}

/// Normalised key for matching artist names (Latin + Arabic).
final _keyCache = <String, String>{};
String artistKey(String n) {
  final c = _keyCache[n];
  if (c != null) return c;
  if (_keyCache.length > 20000) _keyCache.clear();
  return _keyCache[n] = _normKey(n);
}

String _normKey(String n) {
  var s = n.toLowerCase().trim();
  s = s.replaceAll(_reTashkeel, '');
  s = s.replaceAll(_reAlef, 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي');
  s = s.replaceAll(_rePrefix, '');
  s = s.replaceAll(_rePunct, ' ');
  return s.replaceAll(_reSpaces, ' ').trim();
}

// ------------------------------------------------------------------ Quran
const _surahNames = [
  'الفاتحة', 'البقرة', 'آل عمران', 'النساء', 'المائدة', 'الأنعام', 'الأعراف', 'الأنفال', 'التوبة', 'يونس', //
  'هود', 'يوسف', 'الرعد', 'إبراهيم', 'الحجر', 'النحل', 'الإسراء', 'الكهف', 'مريم', 'طه', //
  'الأنبياء', 'الحج', 'المؤمنون', 'النور', 'الفرقان', 'الشعراء', 'النمل', 'القصص', 'العنكبوت', 'الروم', //
  'لقمان', 'السجدة', 'الأحزاب', 'سبأ', 'فاطر', 'يس', 'الصافات', 'ص', 'الزمر', 'غافر', //
  'فصلت', 'الشورى', 'الزخرف', 'الدخان', 'الجاثية', 'الأحقاف', 'محمد', 'الفتح', 'الحجرات', 'ق', //
  'الذاريات', 'الطور', 'النجم', 'القمر', 'الرحمن', 'الواقعة', 'الحديد', 'المجادلة', 'الحشر', 'الممتحنة', //
  'الصف', 'الجمعة', 'المنافقون', 'التغابن', 'الطلاق', 'التحريم', 'الملك', 'القلم', 'الحاقة', 'المعارج', //
  'نوح', 'الجن', 'المزمل', 'المدثر', 'القيامة', 'الإنسان', 'المرسلات', 'النبأ', 'النازعات', 'عبس', //
  'التكوير', 'الانفطار', 'المطففين', 'الانشقاق', 'البروج', 'الطارق', 'الأعلى', 'الغاشية', 'الفجر', 'البلد', //
  'الشمس', 'الليل', 'الضحى', 'الشرح', 'التين', 'العلق', 'القدر', 'البينة', 'الزلزلة', 'العاديات', //
  'القارعة', 'التكاثر', 'العصر', 'الهمزة', 'الفيل', 'قريش', 'الماعون', 'الكوثر', 'الكافرون', 'النصر', //
  'المسد', 'الإخلاص', 'الفلق', 'الناس',
];

/// Surah name for 1..114, as written in the Mushaf.
String surahName(int n) => (n >= 1 && n <= 114) ? _surahNames[n - 1] : '';

final Map<String, int> _surahByKey = {for (var i = 0; i < _surahNames.length; i++) _normKey(_surahNames[i]): i + 1};

const _quranWords = [
  'quran', "qur'an", 'koran', 'mushaf', 'surah', 'surat', 'tilawa', 'tajweed', 'recitation', //
  'قران', 'القران', 'مصحف', 'المصحف', 'سوره', 'تلاوه', 'تلاوات', 'تجويد', 'ترتيل', 'مرتل', 'مجود',
];

/// Known reciters (normalised); matched as whole words inside the artist / folder name.
const _reciterNames = [
  'عبد الباسط', 'عبدالباسط', 'المنشاوي', 'الحصري', 'العفاسي', 'مشاري راشد', 'السديس', 'الشريم', 'المعيقلي', //
  'سعد الغامدي', 'ياسر الدوسري', 'محمد ايوب', 'احمد العجمي', 'فارس عباد', 'ناصر القطامي', 'مصطفي اسماعيل', //
  'محمد رفعت', 'الطبلاوي', 'هزاع البلوشي', 'اسلام صبحي', 'عبدالله الجهني', 'عبد الله الجهني', 'بندر بليله', //
  'الشاطري', 'الحذيفي', 'خالد الجليل', 'ادريس ابكر', 'العيون الكوشي', 'بصفر', 'محمود علي البنا', 'رعد الكردي', //
  'منصور السالمي', 'محمد صديق المنشاوي', 'محمود خليل الحصري', 'عبدالرحمن مسعد', 'نورين محمد صديق', 'شيرزاد طاهر', //
  'alafasy', 'afasy', 'sudais', 'shuraim', 'minshawi', 'husary', 'hussary', 'abdul basit', 'abdulbasit', 'abdelbasset', //
  'muaiqly', 'ghamdi', 'dossari', 'ajmi', 'shatri', 'hudhaify', 'qatami', 'jaleel', 'tablawi', 'banna', 'basfar',
];

bool _hasWord(String hay, String w) => ' $hay '.contains(' $w ');

/// Surah number guessed from a file title: "001", "002 - البقرة", "سورة الكهف", "Al-Baqarah" (Arabic names only).
int surahOf(String title) {
  final t = title.trim();
  final m = RegExp(r'^\s*(\d{1,3})(?!\d)').firstMatch(t);
  if (m != null) {
    final n = int.parse(m.group(1)!);
    if (n >= 1 && n <= 114) return n;
  }
  var k = _normKey(t).replaceAll(RegExp(r'\d+'), ' ');
  k = k.replaceAll(RegExp(r'^(سوره|surah|surat|sura)\s+'), '').replaceAll(_reSpaces, ' ').trim();
  final exact = _surahByKey[k];
  if (exact != null) return exact;
  final sm = RegExp(r'سوره\s+(.+)$').firstMatch(_normKey(t));
  if (sm != null) {
    final words = sm.group(1)!.split(' ');
    for (var n = words.length; n > 0; n--) {
      final hit = _surahByKey[words.take(n).join(' ')];
      if (hit != null) return hit;
    }
  }
  return 0;
}

class FolderNode {
  FolderNode(this.path, this.name, this.count, this.sample);
  final String path, name;
  final int count;
  final MediaItem? sample;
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

/// Home tab / content category.
enum Cat { music, video, podcasts, radio }

Kind? kindOf(String p) {
  final e = extOf(p);
  if (videoExt.contains(e)) return Kind.video;
  if (audioExt.contains(e)) return Kind.audio;
  if (p.startsWith('http')) return Kind.video;
  return null;
}

/// Tags read from an audio file.
class TrackMeta {
  TrackMeta({this.title, this.artist, this.album, this.dur, this.cover});
  final String? title, artist, album, cover;
  final int? dur;
  Map<String, dynamic> toJson() => {'t': title, 'a': artist, 'l': album, 'd': dur, 'c': cover};
  static TrackMeta fromJson(Map<String, dynamic> j) => TrackMeta(
        title: j['t'] as String?,
        artist: j['a'] as String?,
        album: j['l'] as String?,
        dur: (j['d'] as num?)?.toInt(),
        cover: j['c'] as String?,
      );
}

/// Info about a streamed item (radio station or podcast episode).
class RemoteInfo {
  RemoteInfo({required this.title, this.subtitle = '', this.art = '', this.live = false, this.podcast = false, this.video = false});
  final String title, subtitle, art;
  final bool live, podcast, video;
  Map<String, dynamic> toJson() => {'t': title, 's': subtitle, 'a': art, 'l': live, 'p': podcast, 'v': video};
  static RemoteInfo fromJson(Map<String, dynamic> j) => RemoteInfo(
        title: '${j['t'] ?? ''}',
        subtitle: '${j['s'] ?? ''}',
        art: '${j['a'] ?? ''}',
        live: j['l'] == true,
        podcast: j['p'] == true,
        video: j['v'] == true,
      );
}

class MediaItem {
  MediaItem(this.path, this.kind, {this.modified, this.size});
  final String path;
  final Kind kind;
  final DateTime? modified;
  final int? size;

  late final String _fileTitle = titleOf(path);
  late final int _dash = _dashAt(_fileTitle);
  late final String _guessed = guessArtist(path);

  bool get isUrl => path.startsWith('http');
  bool get isVideo => kind == Kind.video;

  /// Should the player show a picture for this item (not just the cover)?
  bool get showsVideo => isUrl ? (remote?.video ?? true) : isVideo;
  RemoteInfo? get remote => app.remote[path];
  TrackMeta? get meta => app.meta[path];
  bool get isLive => remote?.live ?? false;
  bool get isPodcast => remote?.podcast ?? false;

  String get title {
    final r = remote;
    if (r != null && r.title.isNotEmpty) return r.title;
    final m = meta?.title;
    if (m != null && m.trim().isNotEmpty) return m.trim();
    if (!isUrl && !isVideo) {
      final t = _fileTitle;
      final i = _dash;
      if (i > 0 && (meta?.artist ?? '').trim().isEmpty) return t.substring(i).replaceFirst(RegExp(r'^\s*[-–—]\s*'), '').trim();
      return t;
    }
    return _fileTitle;
  }

  String get artist {
    final a = meta?.artist;
    if (a != null && a.trim().isNotEmpty) return a.trim();
    if (isUrl || isVideo) return '';
    return _guessed;
  }

  String get album {
    final a = meta?.album;
    return (a == null || a.trim().isEmpty) ? '' : a.trim();
  }

  String get subtitle {
    final r = remote;
    if (r != null) return r.subtitle;
    if (artist.isNotEmpty) return artist;
    return folder;
  }

  String get ext => isUrl ? (isLive ? 'LIVE' : extOf(path).toUpperCase()) : extOf(path).toUpperCase();

  String get folder {
    if (isUrl) return Uri.tryParse(path)?.host ?? '';
    final parts = path.split(RegExp(r'[\\/]')).where((s) => s.isNotEmpty).toList();
    return parts.length > 1 ? parts[parts.length - 2] : '';
  }

  String get dir {
    final i = path.lastIndexOf(RegExp(r'[\\/]'));
    return i > 0 ? path.substring(0, i) : path;
  }

  Duration? get duration {
    final d = app.durations[path] ?? meta?.dur;
    return d == null || d <= 0 ? null : Duration(milliseconds: d);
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
  static HistoryEntry fromJson(Map<String, dynamic> j) => HistoryEntry(j['p'] as String, (j['o'] ?? 0) as int, (j['d'] ?? 0) as int, (j['a'] ?? 0) as int);
}

class AppNote {
  AppNote(this.title, this.body, this.at, {this.read = false});
  final String title, body;
  final int at;
  bool read;
  Map<String, dynamic> toJson() => {'t': title, 'b': body, 'a': at, 'r': read};
  static AppNote fromJson(Map<String, dynamic> j) => AppNote('${j['t']}', '${j['b']}', (j['a'] as num).toInt(), read: j['r'] == true);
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

final app = AppState();

/// Main tabs: 0 home · 1 library · 2 discover · 3 settings
final nav = ValueNotifier<int>(0);

// Runs in a background isolate: read tags (and save cover art) for a batch of files.
List<Map<String, dynamic>> _readTags(List<String> paths, String? coverDir) {
  final out = <Map<String, dynamic>>[];
  for (final p in paths) {
    try {
      final m = readMetadata(File(p), getImage: coverDir != null);
      String? cover;
      if (coverDir != null && m.pictures.isNotEmpty) {
        final f = File('$coverDir${Platform.pathSeparator}${fnv(p).toRadixString(16)}.img');
        f.writeAsBytesSync(m.pictures.first.bytes);
        cover = f.path;
      }
      out.add({'p': p, 't': m.title, 'a': m.artist, 'l': m.album, 'd': m.duration?.inMilliseconds, 'c': cover});
    } catch (_) {
      out.add({'p': p});
    }
  }
  return out;
}

class AppState extends ChangeNotifier {
  final Player player = Player();
  late final VideoController controller = VideoController(player);
  Timer? _saveTimer;

  // artist photos (cached on disk, looked up online once)
  Map<String, String> artistPics = {};
  Set<String> _artistMiss = {};
  final _artistQueue = <String>[];
  final _artistAsked = <String>{};
  bool _artistBusy = false;

  // derived lists, rebuilt only when the library or tags change
  List<MediaItem>? _audios, _videos, _songs, _quran;
  Map<String, List<MediaItem>>? _albums, _artists, _reciters, _folderGroups;
  Set<String>? _quranDirs;
  final _searchCache = <String, List<MediaItem>>{};
  Timer? _notifyTimer;

  /// Many small updates (tags, photos) in a row: redraw once, not every time.
  void _notifySoon() {
    if (_notifyTimer?.isActive ?? false) return;
    _notifyTimer = Timer(const Duration(milliseconds: 700), notifyListeners);
  }
  List<String>? _roots;
  final Map<String, List<FolderNode>> _subCache = {};
  final Map<String, List<MediaItem>> _filesCache = {};

  void _invalidate() {
    _audios = _videos = _songs = _quran = null;
    _albums = _artists = _reciters = _folderGroups = null;
    _quranDirs = null;
    _qCache.clear();
    _searchCache.clear();
    _roots = null;
    _subCache.clear();
    _filesCache.clear();
  }

  SharedPreferences? _prefs;
  final _subs = <StreamSubscription>[];

  // settings
  bool arabic = Platform.localeName.toLowerCase().startsWith('ar');
  bool resume = true;
  String userName = '';
  Cat cat = Cat.music;

  // library
  final Map<String, MediaItem> library = {};
  List<MediaItem> sorted = [];
  List<String> folders = [];
  List<String> extraFiles = [];
  Set<String> favorites = {};
  List<HistoryEntry> history = [];
  Map<String, int> durations = {};
  Map<String, String> thumbs = {};
  Map<String, TrackMeta> meta = {};
  Map<String, RemoteInfo> remote = {};
  Map<String, List<String>> playlists = {};
  bool scanning = false;
  bool _scannedOnce = false;
  String? _thumbDir, _coverDir, _supportDir;
  String? downloadDir;
  final Map<String, double> downloading = {};

  // online
  List<Station> favStations = [];
  List<Podcast> subscriptions = [];
  Map<String, String> _lastEpisode = {};
  List<Episode> latestEpisodes = [];
  List<AppNote> notes = [];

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

  Timer? _sleep;
  DateTime? sleepAt;

  String query = '';

  String? _curPath;
  bool _thumbTried = false;
  int _lastSave = 0;
  int? _pendingSeekMs;

  MediaItem? get current => index >= 0 && index < queue.length ? queue[index] : null;
  List<MediaItem> get audios => _audios ??= sorted.where((m) => !m.isVideo).toList();
  List<MediaItem> get videos => _videos ??= sorted.where((m) => m.isVideo).toList();

  /// Songs: local audio that isn't Quran.
  List<MediaItem> get songs => _songs ??= audios.where((m) => !isQuran(m)).toList();

  /// Quran recitations, by reciter then surah number.
  List<MediaItem> get quran => _quran ??= _buildQuran();
  List<MediaItem> _buildQuran() {
    final l = audios.where(isQuran).toList();
    l.sort((a, b) {
      final r = artistKey(reciterOf(a)).compareTo(artistKey(reciterOf(b)));
      if (r != 0) return r;
      final x = surahOf(a.title), y = surahOf(b.title);
      if (x != y) return (x == 0 ? 999 : x).compareTo(y == 0 ? 999 : y);
      return a.title.compareTo(b.title);
    });
    return l;
  }

  String _parentDir(String p) {
    final i = p.lastIndexOf(RegExp(r'[\\/]'));
    return i > 0 ? p.substring(0, i) : p;
  }

  /// Folders where most files are numbered 1..114 or named after a surah.
  Set<String> get _qDirs => _quranDirs ??= _buildQuranDirs();
  Set<String> _buildQuranDirs() {
    final total = <String, int>{}, hits = <String, int>{};
    for (final m in audios) {
      if (m.isUrl) continue;
      final d = _parentDir(m.path);
      total[d] = (total[d] ?? 0) + 1;
      final t = titleOf(m.path);
      final bare = RegExp(r'^\s*\d{1,3}\s*$').hasMatch(t) || _surahByKey.containsKey(_normKey(t).replaceAll(RegExp(r'^(سوره|surah|surat)\s+'), ''));
      if (bare && surahOf(t) > 0) hits[d] = (hits[d] ?? 0) + 1;
    }
    return {
      for (final e in total.entries)
        if ((hits[e.key] ?? 0) >= 5 && (hits[e.key]! / e.value) >= .8) e.key
    };
  }

  final _qCache = <String, bool>{};
  bool isQuran(MediaItem m) => _qCache[m.path] ??= _isQuran(m);
  bool _isQuran(MediaItem m) {
    if (m.isUrl || m.isVideo) return false;
    final low = _normKey(m.path.replaceAll(RegExp(r'[\\/_.\-]'), ' '));
    for (final w in _quranWords) {
      if (_hasWord(low, w)) return true;
    }
    final a = artistKey(m.artist);
    final d = artistKey(baseName(_parentDir(m.path)));
    for (final r in _reciterNames) {
      if (_hasWord(a, r) || _hasWord(d, r)) return true;
    }
    return _qDirs.contains(_parentDir(m.path));
  }

  /// Who recites it: the tag / file-name artist, else the folder name.
  String reciterOf(MediaItem m) {
    final a = m.artist;
    if (a.isNotEmpty) return a;
    final d = baseName(_parentDir(m.path)).replaceAll('_', ' ').trim();
    if (d.isEmpty || _genericDirs.contains(d.toLowerCase())) return t('quran');
    return d;
  }

  /// Display title for a Quran file: "سورة البقرة" when the surah is known.
  String quranTitle(MediaItem m) {
    final t = m.title.trim();
    if (!RegExp(r'^\d{1,3}$').hasMatch(t)) return t;
    final n = surahOf(t);
    if (n == 0) return t;
    return arabic ? 'سورة ${surahName(n)}' : 'Surah ${surahName(n)}';
  }

  /// reciter name → recitations (sorted by surah)
  Map<String, List<MediaItem>> get reciters => _reciters ??= _buildReciters();
  Map<String, List<MediaItem>> _buildReciters() {
    final byKey = <String, List<MediaItem>>{};
    final names = <String, String>{};
    for (final m in quran) {
      final r = reciterOf(m);
      final k = artistKey(r);
      names.putIfAbsent(k, () => r);
      (byKey[k] ??= []).add(m);
    }
    final keys = byKey.keys.toList()..sort((a, b) => byKey[b]!.length.compareTo(byKey[a]!.length));
    return {for (final k in keys) names[k]!: byKey[k]!};
  }
  int get unread => notes.where((n) => !n.read).length;

  MediaItem itemFor(String path) {
    final k = library[path];
    if (k != null) return k;
    final r = remote[path];
    if (r != null) return MediaItem(path, r.video ? Kind.video : Kind.audio);
    return MediaItem(path, kindOf(path) ?? Kind.video);
  }

  bool exists(String path) {
    if (path.startsWith('http')) return true;
    if (library.containsKey(path)) return true;
    try {
      return File(path).existsSync();
    } catch (_) {
      return false;
    }
  }

  void setArabic(bool v) {
    arabic = v;
    _save();
    notifyListeners();
  }

  void setCat(Cat c) {
    cat = c;
    notifyListeners();
  }

  void setUserName(String v) {
    userName = v.trim();
    _save();
    notifyListeners();
  }

  // ---------------------------------------------------------------- init
  Future<void> init(List<String> args) async {
    try {
      _prefs = await SharedPreferences.getInstance();
      _load();
    } catch (_) {}
    try {
      final d = await getApplicationSupportDirectory();
      _supportDir = d.path;
      final sep = Platform.pathSeparator;
      final t = Directory('${d.path}${sep}thumbs');
      await t.create(recursive: true);
      _thumbDir = t.path;
      final c = Directory('${d.path}${sep}covers');
      await c.create(recursive: true);
      _coverDir = c.path;
      await _loadMeta();
    } catch (_) {}
    try {
      Directory? base;
      if (Platform.isAndroid) {
        base = await getExternalStorageDirectory();
      } else {
        base = await getDownloadsDirectory();
      }
      base ??= await getApplicationDocumentsDirectory();
      final dd = Directory('${base.path}${Platform.pathSeparator}Majra Downloads');
      await dd.create(recursive: true);
      downloadDir = dd.path;
    } catch (_) {}
    controller; // create the video output before the first file opens
    _listen();
    _audioSetup();
    _applyAf();
    if (args.isNotEmpty) unawaited(playPaths(args));
    unawaited(scan());
    unawaited(refreshSubscriptions());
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
    if (c.isLive) return;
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
    if (current?.isLive ?? false) return;
    durations[p] = d.inMilliseconds;
    final s = _pendingSeekMs;
    if (s != null) {
      _pendingSeekMs = null;
      player.seek(Duration(milliseconds: s));
    }
  }

  void _onPosition(Duration pos) {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastSave > 10000) {
      _lastSave = now;
      _saveProgress();
    }
    final p = _curPath;
    if (p != null && !Platform.isAndroid && !_thumbTried && hasVideo && playing && pos.inSeconds >= 4 && thumbs[p] == null && _thumbDir != null && !(current?.isUrl ?? true)) {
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
    history.insert(0, HistoryEntry(path, 0, durations[path] ?? 0, DateTime.now().millisecondsSinceEpoch));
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
  List<T> _jsonList<T>(String key, T Function(Map<String, dynamic>) f) {
    try {
      return (jsonDecode(_prefs?.getString(key) ?? '[]') as List).map((e) => f((e as Map).cast<String, dynamic>())).toList();
    } catch (_) {
      return [];
    }
  }

  void _load() {
    final p = _prefs;
    if (p == null) return;
    folders = p.getStringList('folders') ?? [];
    extraFiles = p.getStringList('files') ?? [];
    favorites = (p.getStringList('favs') ?? []).toSet();
    resume = p.getBool('resume') ?? true;
    final ar = p.getBool('arabic');
    if (ar != null) arabic = ar;
    userName = p.getString('name') ?? '';
    history = _jsonList('history', HistoryEntry.fromJson);
    favStations = _jsonList('stations', Station.fromJson);
    subscriptions = _jsonList('subs', Podcast.fromJson);
    latestEpisodes = _jsonList('episodes', Episode.fromJson);
    notes = _jsonList('notes', AppNote.fromJson);
    try {
      durations = Map<String, int>.from(jsonDecode(p.getString('durations') ?? '{}') as Map);
    } catch (_) {}
    try {
      thumbs = Map<String, String>.from(jsonDecode(p.getString('thumbs') ?? '{}') as Map);
    } catch (_) {}
    try {
      _lastEpisode = Map<String, String>.from(jsonDecode(p.getString('lastep') ?? '{}') as Map);
    } catch (_) {}
    try {
      final r = jsonDecode(p.getString('remote') ?? '{}') as Map;
      remote = r.map((k, v) => MapEntry('$k', RemoteInfo.fromJson((v as Map).cast<String, dynamic>())));
    } catch (_) {}
    try {
      final r = jsonDecode(p.getString('playlists') ?? '{}') as Map;
      playlists = r.map((k, v) => MapEntry('$k', (v as List).map((e) => '$e').toList()));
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
    try {
      artistPics = Map<String, String>.from(jsonDecode(p.getString('artistPics') ?? '{}') as Map);
    } catch (_) {}
    _artistMiss = (p.getStringList('artistMiss') ?? []).toSet();
  }

  /// Saving is batched: many changes in a row write the settings only once.
  void _save() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 1500), _flush);
  }

  void _flush() {
    _saveTimer?.cancel();
    _saveTimer = null;
    final p = _prefs;
    if (p == null) return;
    p.setStringList('folders', folders);
    p.setStringList('files', extraFiles);
    p.setStringList('favs', favorites.toList());
    p.setBool('resume', resume);
    p.setBool('arabic', arabic);
    p.setString('name', userName);
    p.setString('history', jsonEncode(history.map((e) => e.toJson()).toList()));
    p.setString('stations', jsonEncode(favStations.map((e) => e.toJson()).toList()));
    p.setString('subs', jsonEncode(subscriptions.map((e) => e.toJson()).toList()));
    p.setString('episodes', jsonEncode(latestEpisodes.take(60).map((e) => e.toJson()).toList()));
    p.setString('notes', jsonEncode(notes.take(50).map((e) => e.toJson()).toList()));
    p.setString('durations', jsonEncode(durations));
    p.setString('thumbs', jsonEncode(thumbs));
    p.setString('lastep', jsonEncode(_lastEpisode));
    p.setString('remote', jsonEncode(remote.map((k, v) => MapEntry(k, v.toJson()))));
    p.setString('playlists', jsonEncode(playlists));
    p.setString('eq', jsonEncode({'on': eqOn, 'bass': bass, 'sur': surround, 'loud': loud, 'preset': preset, 'g': gains}));
    p.setString('artistPics', jsonEncode(artistPics));
    p.setStringList('artistMiss', _artistMiss.toList());
  }

  File? get _metaFile => _supportDir == null ? null : File('$_supportDir${Platform.pathSeparator}meta.json');

  Future<void> _loadMeta() async {
    try {
      final f = _metaFile;
      if (f == null || !await f.exists()) return;
      final m = jsonDecode(await f.readAsString()) as Map;
      meta = m.map((k, v) => MapEntry('$k', TrackMeta.fromJson((v as Map).cast<String, dynamic>())));
    } catch (_) {}
  }

  Future<void> _saveMeta() async {
    try {
      await _metaFile?.writeAsString(jsonEncode(meta.map((k, v) => MapEntry(k, v.toJson()))));
    } catch (_) {}
  }

  // ---------------------------------------------------------------- notifications
  void addNote(String title, String body) {
    notes.insert(0, AppNote(title, body, DateTime.now().millisecondsSinceEpoch));
    _save();
    notifyListeners();
  }

  void markNotesRead() {
    for (final n in notes) {
      n.read = true;
    }
    _save();
    notifyListeners();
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
    final before = library.keys.toSet();
    final known = (_prefs?.getStringList('known') ?? []).toSet();
    final found = <String, MediaItem>{};
    for (final d in {...autoFolders, ...folders, if (downloadDir != null) downloadDir!}) {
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
    final fresh = found.keys.where((k) => !known.contains(k) && !before.contains(k)).length;
    if (_scannedOnce || known.isNotEmpty) {
      if (fresh > 0 && known.isNotEmpty) addNote('note_new_files', '$fresh');
    }
    _scannedOnce = true;
    _prefs?.setStringList('known', found.keys.toList());
    notifyListeners();
    unawaited(_readAllTags());
  }

  Future<void> _scanDir(Directory d, Map<String, MediaItem> out) async {
    try {
      if (!await d.exists()) return;
      final sep = Platform.pathSeparator;
      await for (final e in d.list(recursive: true, followLinks: false).handleError((_) {})) {
        if (e is! File) continue;
        final k = kindOf(e.path);
        if (k == null || e.path.contains('$sep.') || e.path.endsWith('.part')) continue;
        try {
          final st = await e.stat();
          if (st.size < 60 * 1024) continue; // skip ringtones / notification sounds
          out[e.path] = MediaItem(e.path, k, modified: st.modified, size: st.size);
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<void> _readAllTags() async {
    final todo = library.values.where((m) => !m.isVideo && !meta.containsKey(m.path) && _tagExt.contains(extOf(m.path))).map((m) => m.path).toList();
    if (todo.isEmpty) {
      for (final a in artists.keys.take(120)) {
        artistPhoto(a);
      }
      return;
    }
    final dir = _coverDir;
    for (var i = 0; i < todo.length; i += 120) {
      final batch = todo.sublist(i, (i + 120).clamp(0, todo.length));
      try {
        final res = await Isolate.run(() => _readTags(batch, dir));
        for (final r in res) {
          final p = r['p'] as String;
          meta[p] = TrackMeta(
            title: r['t'] as String?,
            artist: r['a'] as String?,
            album: r['l'] as String?,
            dur: r['d'] as int?,
            cover: r['c'] as String?,
          );
        }
      } catch (_) {
        for (final p in batch) {
          meta[p] = TrackMeta();
        }
      }
      _invalidate();
      _notifySoon();
    }
    await _saveMeta();
    for (final a in [...artists.keys.take(120), ...reciters.keys.take(40)]) {
      artistPhoto(a);
    }
  }

  void _sort() {
    _invalidate();
    sorted = library.values.toList()..sort((a, b) => (b.modified ?? DateTime(2000)).compareTo(a.modified ?? DateTime(2000)));
  }

  List<MediaItem> search(String q, {Kind? kind}) {
    q = q.trim().toLowerCase();
    if (q.isEmpty) return kind == null ? sorted : (kind == Kind.video ? videos : audios);
    return _searchCache.putIfAbsent('${kind?.name}|$q', () {
      if (_searchCache.length > 30) _searchCache.clear();
      return sorted.where((m) => (kind == null || m.kind == kind) && '${m.title} ${m.artist} ${m.album}'.toLowerCase().contains(q)).toList();
    });
  }

  List<MediaItem> get favoriteItems => favorites.where(exists).map(itemFor).toList();
  List<HistoryEntry> get validHistory => history.where((e) => exists(e.path)).toList();

  List<MediaItem> get downloadItems {
    final dd = downloadDir;
    return sorted.where((m) {
      final p = m.path.toLowerCase();
      return (dd != null && m.path.startsWith(dd)) || p.contains('${Platform.pathSeparator}download');
    }).toList();
  }

  /// album name → tracks
  Map<String, List<MediaItem>> get albums => _albums ??= _buildAlbums();
  Map<String, List<MediaItem>> _buildAlbums() {
    final out = <String, List<MediaItem>>{};
    for (final m in audios) {
      if (m.album.isEmpty) continue;
      (out[m.album] ??= []).add(m);
    }
    return out;
  }

  /// artist name → tracks
  Map<String, List<MediaItem>> get artists => _artists ??= _buildArtists();
  Map<String, List<MediaItem>> _buildArtists() {
    final byKey = <String, List<MediaItem>>{};
    final names = <String, String>{};
    for (final m in songs) {
      final a = m.artist;
      if (a.isEmpty) continue;
      final k = artistKey(a);
      if (k.isEmpty) continue;
      names.putIfAbsent(k, () => a);
      (byKey[k] ??= []).add(m);
    }
    final keys = byKey.keys.toList()..sort((a, b) => byKey[b]!.length.compareTo(byKey[a]!.length));
    return {for (final k in keys) names[k]!: byKey[k]!};
  }

  /// folder path → items
  Map<String, List<MediaItem>> get folderGroups => _folderGroups ??= _buildFolderGroups();
  Map<String, List<MediaItem>> _buildFolderGroups() {
    final out = <String, List<MediaItem>>{};
    for (final m in sorted) {
      if (m.isUrl) continue;
      (out[m.dir] ??= []).add(m);
    }
    return out;
  }

  String _norm(String p) => p.endsWith(Platform.pathSeparator) || p.endsWith('/') ? p.substring(0, p.length - 1) : p;
  bool _under(String path, String dir) => path.startsWith('$dir/') || path.startsWith('$dir\\');

  /// Top-level folders shown in the folder browser: the scanned roots that hold media,
  /// plus the folders of files added one by one.
  List<String> get folderRoots => _roots ??= _buildRoots();
  List<String> _buildRoots() {
    final scanRoots = {...autoFolders, ...folders, if (downloadDir != null) downloadDir!}.map(_norm).toList()..sort((a, b) => b.length.compareTo(a.length));
    final out = <String>{};
    for (final dir in folderGroups.keys) {
      String? root;
      for (final r in scanRoots) {
        if (dir == r || _under(dir, r)) {
          root = r;
          break;
        }
      }
      out.add(root ?? dir);
    }
    // drop roots nested inside another root
    final list = out.toList();
    list.removeWhere((a) => list.any((b) => b != a && _under(a, b)));
    list.sort((a, b) => baseName(a).toLowerCase().compareTo(baseName(b).toLowerCase()));
    return list;
  }

  /// Folders directly inside [path] that contain media somewhere below them.
  List<FolderNode> subfolders(String path) => _subCache[path] ??= _buildSub(path);
  List<FolderNode> _buildSub(String path) {
    final counts = <String, int>{};
    final samples = <String, MediaItem>{};
    final cut = path.length + 1;
    folderGroups.forEach((dir, items) {
      if (!_under(dir, path)) return;
      final rest = dir.substring(cut);
      final j = rest.indexOf(RegExp(r'[\\/]'));
      final child = '${path}${dir[path.length]}${j < 0 ? rest : rest.substring(0, j)}';
      counts[child] = (counts[child] ?? 0) + items.length;
      samples.putIfAbsent(child, () => items.first);
    });
    final out = counts.keys.map((c) => FolderNode(c, baseName(c), counts[c]!, samples[c])).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return out;
  }

  /// Media files directly inside [path], by name.
  List<MediaItem> filesIn(String path) => _filesCache[path] ??=
      ([...(folderGroups[path] ?? const <MediaItem>[])]..sort((a, b) => baseName(a.path).toLowerCase().compareTo(baseName(b.path).toLowerCase())));

  /// Number of media files at or below [path].
  int countUnder(String path) {
    var n = folderGroups[path]?.length ?? 0;
    for (final s in subfolders(path)) {
      n += s.count;
    }
    return n;
  }

  // ---------------------------------------------------------------- artist photos
  /// Local picture for an artist or reciter, or null. Looks it up online the first time.
  String? artistPhoto(String name) {
    final k = artistKey(name);
    if (k.length < 2) return null;
    final p = artistPics[k];
    if (p != null) return p;
    if (!_artistMiss.contains(k) && _artistAsked.add(k)) {
      _artistQueue.add(name);
      scheduleMicrotask(_pumpArtists);
    }
    return null;
  }

  Future<void> _pumpArtists() async {
    if (_artistBusy || _coverDir == null) return;
    _artistBusy = true;
    try {
      while (_artistQueue.isNotEmpty) {
        await _fetchArtist(_artistQueue.removeAt(0));
        // go easy while something is playing, so the player never waits on the network
        await Future<void>.delayed(Duration(milliseconds: playing ? 700 : 200));
      }
    } finally {
      _artistBusy = false;
    }
  }

  Future<void> _fetchArtist(String name) async {
    final k = artistKey(name);
    final arabicName = RegExp('[؀-ۿ]').hasMatch(k);
    try {
      final j = await getJson(Uri.https('api.deezer.com', '/search/artist', {'q': name.trim(), 'limit': '5'}));
      final data = (j is Map && j['data'] is List) ? j['data'] as List : const [];
      String? url;
      String? pic(Map e) {
        final p = '${e['picture_big'] ?? e['picture_medium'] ?? ''}';
        return (p.isEmpty || p.contains('/artist//')) ? null : p;
      }

      final maps = data.whereType<Map>().toList();
      // 1) same name
      for (final e in maps) {
        if (artistKey('${e['name'] ?? ''}') == k) url ??= pic(e);
      }
      // 2) one name holds the other, as long as the shorter one has two words or more
      if (url == null) {
        for (final e in maps) {
          final n = artistKey('${e['name'] ?? ''}');
          final short = n.length < k.length ? n : k;
          if (n.isEmpty || short.split(' ').length < 2) continue;
          if (k.contains(n) || n.contains(k)) {
            url = pic(e);
            if (url != null) break;
          }
        }
      }
      // 3) Arabic names: Deezer often lists the singer in Latin letters, so take a well-known top result
      if (url == null && arabicName && maps.isNotEmpty && ((maps.first['nb_fan'] as num?) ?? 0) >= 1000) url = pic(maps.first);
      if (url == null) {
        _artistMiss.add(k);
        _save();
        return;
      }
      final f = File('$_coverDir${Platform.pathSeparator}art_${fnv(k).toRadixString(16)}.jpg');
      await downloadFile(url, f, (_) {});
      if (await f.exists() && await f.length() > 1000) {
        artistPics[k] = f.path;
        _save();
        _notifySoon();
      }
    } catch (_) {
      // offline or blocked: try again next time the app starts
    }
  }

  Future<void> addFolder() async {
    final d = await FilePicker.getDirectoryPath();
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
    );
    final paths = files.map((f) => f.path).whereType<String>().toList();
    if (paths.isEmpty) return;
    if (!Platform.isAndroid) {
      for (final p in paths) {
        final k = kindOf(p);
        if (k != null && !extraFiles.contains(p) && !library.containsKey(p)) {
          extraFiles.add(p);
          library[p] = MediaItem(p, k, modified: DateTime.now());
        }
      }
      _sort();
      _save();
      unawaited(_readAllTags());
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

  // ---------------------------------------------------------------- playlists
  void createPlaylist(String name) {
    name = name.trim();
    if (name.isEmpty || playlists.containsKey(name)) return;
    playlists[name] = [];
    _save();
    notifyListeners();
  }

  void deletePlaylist(String name) {
    playlists.remove(name);
    _save();
    notifyListeners();
  }

  void renamePlaylist(String from, String to) {
    to = to.trim();
    if (to.isEmpty || playlists.containsKey(to)) return;
    final l = playlists.remove(from);
    if (l != null) playlists[to] = l;
    _save();
    notifyListeners();
  }

  void addToPlaylist(String name, String path) {
    final l = playlists[name] ??= [];
    if (!l.contains(path)) l.add(path);
    _save();
    notifyListeners();
  }

  void removeFromPlaylist(String name, String path) {
    playlists[name]?.remove(path);
    _save();
    notifyListeners();
  }

  List<MediaItem> playlistItems(String name) => (playlists[name] ?? []).where(exists).map(itemFor).toList();

  // ---------------------------------------------------------------- radio & podcasts
  bool isFavStation(Station s) => favStations.any((e) => e.url == s.url);

  void toggleFavStation(Station s) {
    if (isFavStation(s)) {
      favStations.removeWhere((e) => e.url == s.url);
    } else {
      favStations.insert(0, s);
    }
    _save();
    notifyListeners();
  }

  Future<void> playStations(List<Station> list, int i) async {
    for (final s in list) {
      remote[s.url] = RemoteInfo(title: s.name, subtitle: s.info, art: s.favicon, live: true);
    }
    _save();
    await playItems(list.map((s) => MediaItem(s.url, Kind.audio)).toList(), i);
  }

  bool isSubscribed(Podcast p) => subscriptions.any((e) => e.id == p.id);

  void toggleSubscribe(Podcast p) {
    if (isSubscribed(p)) {
      subscriptions.removeWhere((e) => e.id == p.id);
      latestEpisodes.removeWhere((e) => e.podcast == p.title);
    } else {
      subscriptions.insert(0, p);
      unawaited(refreshSubscriptions());
    }
    _save();
    notifyListeners();
  }

  void _registerEpisodes(List<Episode> eps, Podcast? p) {
    for (final e in eps) {
      remote[e.url] = RemoteInfo(title: e.title, subtitle: e.podcast, art: e.art.isNotEmpty ? e.art : (p?.art ?? ''), podcast: true, video: e.video);
      if (e.duration > 0) durations[e.url] ??= e.duration * 1000;
    }
  }

  Future<void> playEpisodes(List<Episode> eps, int i, {Podcast? podcast}) async {
    _registerEpisodes(eps, podcast);
    _save();
    final items = eps.map((e) {
      final local = _downloadedPath(e.url);
      if (local != null) {
        remote[local] = remote[e.url]!;
        return MediaItem(local, e.video ? Kind.video : Kind.audio);
      }
      return MediaItem(e.url, e.video ? Kind.video : Kind.audio);
    }).toList();
    await playItems(items, i);
  }

  Future<void> refreshSubscriptions() async {
    if (subscriptions.isEmpty) return;
    final all = <Episode>[];
    for (final p in subscriptions.toList()) {
      try {
        final eps = await PodcastApi.episodes(p);
        if (eps.isEmpty) continue;
        _registerEpisodes(eps, p);
        all.addAll(eps.take(5));
        final prev = _lastEpisode[p.id];
        if (prev != null && prev != eps.first.url) addNote('note_new_episodes', p.title);
        _lastEpisode[p.id] = eps.first.url;
      } catch (_) {}
    }
    if (all.isNotEmpty) {
      all.sort((a, b) => (b.date ?? DateTime(2000)).compareTo(a.date ?? DateTime(2000)));
      latestEpisodes = all;
    }
    _save();
    notifyListeners();
  }

  String _fileNameFor(String url) {
    var n = baseName(url);
    n = n.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_');
    if (extOf(n).isEmpty) n = '$n.mp3';
    return '${fnv(url).toRadixString(16)}_$n';
  }

  String? _downloadedPath(String url) {
    final d = downloadDir;
    if (d == null) return null;
    final f = File('$d${Platform.pathSeparator}${_fileNameFor(url)}');
    return f.existsSync() ? f.path : null;
  }

  bool isDownloaded(String url) => _downloadedPath(url) != null;

  Future<void> download(Episode e) async {
    final d = downloadDir;
    if (d == null || downloading.containsKey(e.url) || isDownloaded(e.url)) return;
    downloading[e.url] = 0;
    notifyListeners();
    final target = File('$d${Platform.pathSeparator}${_fileNameFor(e.url)}');
    try {
      await downloadFile(e.url, target, (v) {
        downloading[e.url] = v;
        notifyListeners();
      });
      remote[target.path] = RemoteInfo(title: e.title, subtitle: e.podcast, art: e.art, podcast: true, video: e.video);
      library[target.path] = MediaItem(target.path, e.video ? Kind.video : Kind.audio, modified: DateTime.now());
      _sort();
      addNote('note_download_done', e.title);
    } catch (_) {}
    downloading.remove(e.url);
    _save();
    notifyListeners();
  }

  // ---------------------------------------------------------------- playback
  Media _media(MediaItem m) => Media(m.path, extras: {'p': m.path});

  Future<void> playItems(List<MediaItem> list, int i) async {
    if (list.isEmpty) return;
    i = i.clamp(0, list.length - 1);
    // a huge queue (thousands of songs) makes the player slow to answer; keep a window around the pick
    const before = 30, after = 270;
    if (list.length > before + after) {
      final start = (i - before).clamp(0, list.length);
      final end = (i + after).clamp(0, list.length);
      list = list.sublist(start, end);
      i -= start;
    }
    final c = current;
    if (c != null && c.path == list[i].path && queue.length == list.length) {
      if (!playing) await player.play();
      return;
    }
    await player.open(Playlist(list.map(_media).toList(), index: i));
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

  /// Big orange button: resume what was playing, or the latest thing in history.
  Future<void> resumeOrPlay() async {
    if (queue.isNotEmpty) {
      await player.playOrPause();
      return;
    }
    final h = validHistory;
    if (h.isNotEmpty) {
      await playItems(h.map((e) => itemFor(e.path)).toList(), 0);
    } else if (sorted.isNotEmpty) {
      await playItems(sorted, 0);
    }
  }

  void playPause() => queue.isEmpty ? resumeOrPlay() : player.playOrPause();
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

  /// Make sure every video plays with sound: down-mix 5.1/7.1 tracks to stereo
  /// (some phones play multichannel tracks silently) and always pick an audio track.
  void _audioSetup() {
    _prop('audio-channels', Platform.isAndroid ? 'stereo' : 'auto-safe');
    _prop('aid', 'auto');
    _prop('audio-display', 'no');
    _prop('mute', 'no');
  }

  void _prop(String k, String v) {
    try {
      final r = (player.platform as dynamic).setProperty(k, v);
      if (r is Future) unawaited(r.catchError((Object e) {}));
    } catch (e) {
      if (kDebugMode) print('mpv $k: $e');
    }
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
    // force stereo first so the filters work on any channel layout
    final af = f.isEmpty ? '' : 'lavfi=[aformat=channel_layouts=stereo,${f.join(',')}]';
    _prop('af', af);
  }

  @override
  void dispose() {
    _notifyTimer?.cancel();
    _saveProgress(force: true);
    _flush();
    for (final s in _subs) {
      s.cancel();
    }
    player.dispose();
    super.dispose();
  }
}
