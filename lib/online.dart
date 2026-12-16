import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:xml/xml.dart';

// ------------------------------------------------------------------ http
Future<String> httpGet(Uri u, {Duration timeout = const Duration(seconds: 15)}) async {
  final c = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10)
    ..userAgent = 'MajraPlayer/1.2 (+https://github.com/engbakrmaher-alt/majra-player)';
  try {
    final req = await c.getUrl(u).timeout(timeout);
    final res = await req.close().timeout(timeout);
    if (res.statusCode >= 300 && res.statusCode < 400) {
      final loc = res.headers.value(HttpHeaders.locationHeader);
      if (loc != null) return httpGet(u.resolve(loc), timeout: timeout);
    }
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}', uri: u);
    return await res.transform(const Utf8Decoder(allowMalformed: true)).join().timeout(timeout);
  } finally {
    c.close(force: false);
  }
}

Future<dynamic> getJson(Uri u) async => jsonDecode(await httpGet(u));

// ------------------------------------------------------------------ radio (radio-browser.info)
class Station {
  Station({required this.id, required this.name, required this.url, this.favicon = '', this.country = '', this.tags = '', this.codec = '', this.bitrate = 0});
  final String id, name, url, favicon, country, tags, codec;
  final int bitrate;

  String get info {
    final parts = <String>[
      if (country.isNotEmpty) country,
      if (codec.isNotEmpty) codec,
      if (bitrate > 0) '$bitrate kbps',
    ];
    return parts.join(' • ');
  }

  Map<String, dynamic> toJson() => {'id': id, 'n': name, 'u': url, 'f': favicon, 'c': country, 't': tags, 'k': codec, 'b': bitrate};
  static Station fromJson(Map<String, dynamic> j) => Station(
        id: '${j['id'] ?? ''}',
        name: '${j['n'] ?? ''}',
        url: '${j['u'] ?? ''}',
        favicon: '${j['f'] ?? ''}',
        country: '${j['c'] ?? ''}',
        tags: '${j['t'] ?? ''}',
        codec: '${j['k'] ?? ''}',
        bitrate: (j['b'] as num?)?.toInt() ?? 0,
      );

  static Station? fromApi(Map<String, dynamic> j) {
    final url = '${j['url_resolved'] ?? ''}'.isNotEmpty ? '${j['url_resolved']}' : '${j['url'] ?? ''}';
    final name = '${j['name'] ?? ''}'.trim();
    if (url.isEmpty || name.isEmpty) return null;
    return Station(
      id: '${j['stationuuid'] ?? url}',
      name: name,
      url: url,
      favicon: '${j['favicon'] ?? ''}',
      country: '${j['country'] ?? ''}',
      tags: '${j['tags'] ?? ''}',
      codec: '${j['codec'] ?? ''}',
      bitrate: (j['bitrate'] as num?)?.toInt() ?? 0,
    );
  }
}

class RadioApi {
  static const _hosts = ['de1.api.radio-browser.info', 'nl1.api.radio-browser.info', 'at1.api.radio-browser.info', 'de2.api.radio-browser.info'];

  static Future<List<Station>> _get(String path, [Map<String, String>? q]) async {
    Object? last;
    for (final h in _hosts) {
      try {
        final data = await getJson(Uri.https(h, path, {'hidebroken': 'true', ...?q}));
        final seen = <String>{};
        final out = <Station>[];
        for (final e in (data as List)) {
          final s = Station.fromApi((e as Map).cast<String, dynamic>());
          if (s != null && seen.add(s.url)) out.add(s);
        }
        return out;
      } catch (e) {
        last = e;
      }
    }
    throw last ?? Exception('radio');
  }

  static Future<List<Station>> top() => _get('/json/stations/topclick/40');
  static Future<List<Station>> country(String cc) =>
      _get('/json/stations/bycountrycodeexact/$cc', {'order': 'clickcount', 'reverse': 'true', 'limit': '60'});
  static Future<List<Station>> tag(String tag) =>
      _get('/json/stations/bytag/$tag', {'order': 'clickcount', 'reverse': 'true', 'limit': '50'});
  static Future<List<Station>> search(String q) =>
      _get('/json/stations/search', {'name': q, 'order': 'clickcount', 'reverse': 'true', 'limit': '50'});
}

// ------------------------------------------------------------------ podcasts (iTunes + RSS)
class Podcast {
  Podcast({required this.id, required this.title, this.author = '', this.art = '', this.feed = ''});
  final String id, title, author, art;
  String feed;

  Map<String, dynamic> toJson() => {'id': id, 't': title, 'a': author, 'i': art, 'f': feed};
  static Podcast fromJson(Map<String, dynamic> j) =>
      Podcast(id: '${j['id']}', title: '${j['t'] ?? ''}', author: '${j['a'] ?? ''}', art: '${j['i'] ?? ''}', feed: '${j['f'] ?? ''}');
}

class Episode {
  Episode({required this.title, required this.url, this.date, this.duration = 0, this.art = '', this.video = false, this.podcast = ''});
  final String title, url, art, podcast;
  final DateTime? date;
  final int duration; // seconds
  final bool video;

  Map<String, dynamic> toJson() => {'t': title, 'u': url, 'd': date?.millisecondsSinceEpoch, 's': duration, 'i': art, 'v': video, 'p': podcast};
  static Episode fromJson(Map<String, dynamic> j) => Episode(
        title: '${j['t'] ?? ''}',
        url: '${j['u'] ?? ''}',
        date: j['d'] == null ? null : DateTime.fromMillisecondsSinceEpoch((j['d'] as num).toInt()),
        duration: (j['s'] as num?)?.toInt() ?? 0,
        art: '${j['i'] ?? ''}',
        video: j['v'] == true,
        podcast: '${j['p'] ?? ''}',
      );
}

class PodcastApi {
  static Future<List<Podcast>> top(String country) async {
    final data = await getJson(Uri.parse('https://rss.marketingtools.apple.com/api/v2/$country/podcasts/top/30/podcasts.json'));
    final results = ((data as Map)['feed']?['results'] as List?) ?? [];
    return [
      for (final r in results.cast<Map>())
        Podcast(
          id: '${r['id']}',
          title: '${r['name'] ?? ''}',
          author: '${r['artistName'] ?? ''}',
          art: '${r['artworkUrl100'] ?? ''}'.replaceAll('100x100', '600x600'),
        ),
    ];
  }

  static Future<List<Podcast>> search(String q) async {
    final data = await getJson(Uri.https('itunes.apple.com', '/search', {'media': 'podcast', 'limit': '40', 'term': q}));
    final results = ((data as Map)['results'] as List?) ?? [];
    return [
      for (final r in results.cast<Map>())
        if ('${r['feedUrl'] ?? ''}'.isNotEmpty)
          Podcast(
            id: '${r['collectionId']}',
            title: '${r['collectionName'] ?? ''}',
            author: '${r['artistName'] ?? ''}',
            art: '${r['artworkUrl600'] ?? r['artworkUrl100'] ?? ''}',
            feed: '${r['feedUrl']}',
          ),
    ];
  }

  static Future<String> feedOf(Podcast p) async {
    if (p.feed.isNotEmpty) return p.feed;
    final data = await getJson(Uri.https('itunes.apple.com', '/lookup', {'id': p.id}));
    final r = ((data as Map)['results'] as List?) ?? [];
    if (r.isEmpty) throw Exception('no feed');
    p.feed = '${(r.first as Map)['feedUrl'] ?? ''}';
    if (p.feed.isEmpty) throw Exception('no feed');
    return p.feed;
  }

  static Future<List<Episode>> episodes(Podcast p) async {
    final feed = await feedOf(p);
    final doc = XmlDocument.parse(await httpGet(Uri.parse(feed), timeout: const Duration(seconds: 25)));
    final channel = doc.findAllElements('channel').first;
    var chArt = p.art;
    final chImg = channel.findElements('image', namespace: '*').firstOrNull;
    if (chArt.isEmpty && chImg != null) {
      chArt = chImg.getAttribute('href') ?? chImg.findElements('url').firstOrNull?.innerText ?? '';
    }
    final out = <Episode>[];
    for (final it in channel.findElements('item')) {
      final enc = it.findElements('enclosure').firstOrNull;
      final url = enc?.getAttribute('url') ?? '';
      if (url.isEmpty) continue;
      final type = enc?.getAttribute('type') ?? '';
      final img = it.findElements('image', namespace: '*').firstOrNull?.getAttribute('href');
      out.add(Episode(
        title: it.findElements('title').firstOrNull?.innerText.trim() ?? '',
        url: url,
        date: _parseDate(it.findElements('pubDate').firstOrNull?.innerText ?? ''),
        duration: _parseDuration(it.findElements('duration', namespace: '*').firstOrNull?.innerText ?? ''),
        art: (img == null || img.isEmpty) ? chArt : img,
        video: type.startsWith('video'),
        podcast: p.title,
      ));
      if (out.length >= 100) break;
    }
    return out;
  }

  static int _parseDuration(String s) {
    s = s.trim();
    if (s.isEmpty) return 0;
    final parts = s.split(':').map((e) => int.tryParse(e.trim()) ?? 0).toList();
    var sec = 0;
    for (final p in parts) {
      sec = sec * 60 + p;
    }
    return sec;
  }

  static const _months = {'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6, 'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12};

  static DateTime? _parseDate(String s) {
    // RFC 822: "Tue, 10 Jun 2025 04:00:00 +0000"
    try {
      final m = RegExp(r'(\d{1,2})\s+([A-Za-z]{3})\w*\s+(\d{4})').firstMatch(s);
      if (m == null) return DateTime.tryParse(s);
      return DateTime(int.parse(m.group(3)!), _months[m.group(2)!.toLowerCase()] ?? 1, int.parse(m.group(1)!));
    } catch (_) {
      return null;
    }
  }
}

// ------------------------------------------------------------------ artist photos (Deezer, no key needed)
Future<String> deezerArtistImage(String name) async {
  final data = await getJson(Uri.https('api.deezer.com', '/search/artist', {'q': name, 'limit': '1'}));
  final list = ((data as Map)['data'] as List?) ?? [];
  if (list.isEmpty) return '';
  final m = list.first as Map;
  final pic = '${m['picture_xl'] ?? m['picture_big'] ?? m['picture_medium'] ?? ''}';
  // Deezer returns a generic placeholder for artists without a photo
  if (pic.contains('/artist//') || pic.isEmpty) return '';
  return pic;
}

// ------------------------------------------------------------------ downloads
Future<void> downloadFile(String url, File target, void Function(double) onProgress) async {
  final c = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    var uri = Uri.parse(url);
    HttpClientResponse res;
    var hops = 0;
    while (true) {
      final req = await c.getUrl(uri);
      req.followRedirects = false;
      res = await req.close();
      if (res.isRedirect && hops < 8) {
        final loc = res.headers.value(HttpHeaders.locationHeader);
        await res.drain<void>();
        if (loc == null) break;
        uri = uri.resolve(loc);
        hops++;
        continue;
      }
      break;
    }
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
    final total = res.contentLength;
    final tmp = File('${target.path}.part');
    final sink = tmp.openWrite();
    var got = 0;
    var last = 0;
    await for (final chunk in res) {
      sink.add(chunk);
      got += chunk.length;
      if (total > 0 && got - last > 256 * 1024) {
        last = got;
        onProgress(got / total);
      }
    }
    await sink.close();
    if (await target.exists()) await target.delete();
    await tmp.rename(target.path);
    onProgress(1);
  } finally {
    c.close(force: true);
  }
}
