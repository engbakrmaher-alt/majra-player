import 'dart:io';

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../online.dart';
import '../state.dart';
import '../theme.dart';
import 'library.dart' show pagePad, PageTitle;
import 'shell.dart';
import 'widgets.dart';

String countryCode() {
  final l = Platform.localeName; // e.g. ar_EG, en_US
  final m = RegExp(r'[_-]([A-Za-z]{2})').firstMatch(l);
  return (m?.group(1) ?? 'EG').toUpperCase();
}

/// Memoised network calls so tabs don't reload every rebuild.
class OnlineCache {
  static Future<List<Station>>? _country;
  static Future<List<Podcast>>? _top;
  static final Map<String, Future<List<Station>>> _tags = {};

  static Future<List<Station>> countryStations() => _country ??= RadioApi.country(countryCode()).then((l) async {
        if (l.length >= 5) return l;
        return RadioApi.top();
      }).catchError((Object e) {
        _country = null;
        throw e;
      });

  static Future<List<Podcast>> topPodcasts() => _top ??= PodcastApi.top(countryCode().toLowerCase()).then((l) async {
        if (l.isNotEmpty) return l;
        return PodcastApi.top('us');
      }).catchError((Object e) {
        _top = null;
        throw e;
      });

  static Future<List<Station>> tag(String tag) => _tags[tag] ??= (tag == '__top' ? RadioApi.top() : RadioApi.tag(tag)).catchError((Object e) {
        _tags.remove(tag);
        throw e;
      });

  static void reset() {
    _country = null;
    _top = null;
    _tags.clear();
  }
}

void openPodcast(BuildContext context, Podcast p) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => PodcastPage(podcast: p)));
}

// =================================================================== discover tab
class DiscoverPage extends StatefulWidget {
  const DiscoverPage({super.key});
  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  int seg = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => Column(children: [
        Padding(
          padding: pagePad(context).copyWith(bottom: 0),
          child: Column(children: [
            PageTitle(t('discover')),
            SegTabs(
              height: 50,
              items: [(Icons.radio_rounded, t('radio')), (Icons.mic_none_rounded, t('podcasts'))],
              selected: seg,
              onSelect: (i) => setState(() => seg = i),
            ),
            const SizedBox(height: 14),
          ]),
        ),
        Expanded(child: seg == 0 ? const RadioTab() : const PodcastsTab()),
      ]),
    );
  }
}

// =================================================================== radio
class RadioTab extends StatefulWidget {
  const RadioTab({super.key});
  @override
  State<RadioTab> createState() => _RadioTabState();
}

class _RadioTabState extends State<RadioTab> {
  String chip = '__country';
  String query = '';
  Future<List<Station>>? searchF;

  Future<List<Station>> _future() {
    if (searchF != null) return searchF!;
    if (chip == '__country') return OnlineCache.countryStations();
    return OnlineCache.tag(chip);
  }

  @override
  Widget build(BuildContext context) {
    final chips = <(String, String)>[
      ('__country', t('stations_near')),
      ('__top', t('top_stations')),
      ('quran', 'Quran • قرآن'),
      ('news', 'News • أخبار'),
      ('arabic', 'Arabic • عربي'),
      ('pop', 'Pop'),
      ('classical', 'Classical'),
      ('jazz', 'Jazz'),
      ('rock', 'Rock'),
      ('sports', 'Sports'),
    ];
    final pad = pagePad(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(pad.left, 0, pad.right, pad.bottom),
      children: [
        SearchField(
          hint: t('search_stations'),
          onChanged: (v) {
            query = v;
            if (v.trim().isEmpty) setState(() => searchF = null);
          },
          onSubmitted: (v) {
            if (v.trim().isNotEmpty) setState(() => searchF = RadioApi.search(v.trim()));
          },
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: chips.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => Pill(
              label: chips[i].$2,
              selected: searchF == null && chip == chips[i].$1,
              onTap: () => setState(() {
                chip = chips[i].$1;
                searchF = null;
              }),
            ),
          ),
        ),
        if (app.favStations.isNotEmpty && searchF == null) ...[
          SectionHeader(t('favorite_stations'), icon: Icons.star_rounded),
          SizedBox(
            height: 150,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: app.favStations.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, i) => StationCard(station: app.favStations[i], onTap: () => app.playStations(app.favStations, i)),
            ),
          ),
        ],
        const SizedBox(height: 8),
        FutureBuilder<List<Station>>(
          future: _future(),
          builder: (context, s) {
            if (s.hasError) return ErrorRetry(onRetry: () => setState(OnlineCache.reset));
            if (!s.hasData) return const Loading();
            final list = s.data!;
            if (list.isEmpty) return EmptyState(icon: Icons.radio_rounded, title: t('no_results'));
            return Column(children: [
              for (var i = 0; i < list.length; i++) StationTile(station: list[i], onTap: () => app.playStations(list, i)),
            ]);
          },
        ),
      ],
    );
  }
}

class StationCard extends StatelessWidget {
  const StationCard({super.key, required this.station, required this.onTap});
  final Station station;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 112,
      child: GestureDetector(
        onTap: onTap,
        child: Column(children: [
          GlowBorder(
            radius: 20,
            width: 1.2,
            glow: false,
            child: SizedBox(
              width: 108,
              height: 108,
              child: Container(
                  color: C.surface2,
                  padding: const EdgeInsets.all(10),
                  child: NetArt(url: station.favicon, seed: station.url, icon: Icons.radio_rounded, fit: BoxFit.contain)),
            ),
          ),
          const SizedBox(height: 6),
          Text(station.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        ]),
      ),
    );
  }
}

class StationTile extends StatelessWidget {
  const StationTile({super.key, required this.station, required this.onTap});
  final Station station;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cur = app.current?.path == station.url;
    final fav = app.isFavStation(station);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: cur ? C.surface2 : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: cur ? () => openPlayer(context) : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 58,
                  height: 58,
                  color: C.surface2,
                  padding: const EdgeInsets.all(5),
                  child: NetArt(url: station.favicon, seed: station.url, icon: Icons.radio_rounded, fit: BoxFit.contain),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(station.name,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: cur ? C.green : C.text)),
                  const SizedBox(height: 3),
                  Text(station.info, maxLines: 1, overflow: TextOverflow.ellipsis, style: tsMuted.copyWith(fontSize: 12.5)),
                ]),
              ),
              if (cur) Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: EqBars(active: app.playing)),
              IconButton(
                onPressed: () => app.toggleFavStation(station),
                icon: Icon(fav ? Icons.star_rounded : Icons.star_outline_rounded, color: fav ? C.amber : C.muted),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// =================================================================== podcasts
class PodcastsTab extends StatefulWidget {
  const PodcastsTab({super.key});
  @override
  State<PodcastsTab> createState() => _PodcastsTabState();
}

class _PodcastsTabState extends State<PodcastsTab> {
  Future<List<Podcast>>? searchF;

  @override
  Widget build(BuildContext context) {
    final pad = pagePad(context);
    final wide = isWide(context);
    Widget grid(List<Podcast> list) => GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate:
              SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: wide ? 200 : 170, mainAxisSpacing: 14, crossAxisSpacing: 12, childAspectRatio: .74),
          itemCount: list.length,
          itemBuilder: (context, i) => PodcastCard(podcast: list[i]),
        );
    return ListView(
      padding: EdgeInsets.fromLTRB(pad.left, 0, pad.right, pad.bottom),
      children: [
        SearchField(
          hint: t('search_podcasts'),
          onChanged: (v) {
            if (v.trim().isEmpty) setState(() => searchF = null);
          },
          onSubmitted: (v) {
            if (v.trim().isNotEmpty) setState(() => searchF = PodcastApi.search(v.trim()));
          },
        ),
        if (searchF != null)
          FutureBuilder<List<Podcast>>(
            future: searchF,
            builder: (context, s) {
              if (s.hasError) return ErrorRetry(onRetry: () => setState(() {}));
              if (!s.hasData) return const Loading();
              if (s.data!.isEmpty) return EmptyState(icon: Icons.search_off_rounded, title: t('no_results'));
              return Padding(padding: const EdgeInsets.only(top: 16), child: grid(s.data!));
            },
          )
        else ...[
          if (app.subscriptions.isNotEmpty) ...[
            SectionHeader(t('your_podcasts'), icon: Icons.podcasts_rounded),
            SizedBox(
              height: 170,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: app.subscriptions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, i) => SizedBox(width: 120, child: PodcastCard(podcast: app.subscriptions[i], compact: true)),
              ),
            ),
          ],
          if (app.latestEpisodes.isNotEmpty) ...[
            SectionHeader(t('latest_episodes'), icon: Icons.new_releases_rounded),
            for (var i = 0; i < app.latestEpisodes.length.clamp(0, 8); i++)
              EpisodeTile(episode: app.latestEpisodes[i], onTap: () => app.playEpisodes(app.latestEpisodes, i)),
          ],
          SectionHeader(t('top_podcasts'), icon: Icons.trending_up_rounded),
          FutureBuilder<List<Podcast>>(
            future: OnlineCache.topPodcasts(),
            builder: (context, s) {
              if (s.hasError) return ErrorRetry(onRetry: () => setState(OnlineCache.reset));
              if (!s.hasData) return const Loading();
              return grid(s.data!);
            },
          ),
        ],
      ],
    );
  }
}

class PodcastCard extends StatelessWidget {
  const PodcastCard({super.key, required this.podcast, this.compact = false});
  final Podcast podcast;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => openPodcast(context, podcast),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 1,
          child: GlowBorder(radius: 18, width: 1.2, glow: false, child: NetArt(url: podcast.art, seed: podcast.id, icon: Icons.mic_rounded)),
        ),
        const SizedBox(height: 7),
        Text(podcast.title,
            maxLines: compact ? 1 : 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, height: 1.25)),
        if (!compact) Text(podcast.author, maxLines: 1, overflow: TextOverflow.ellipsis, style: tsMuted.copyWith(fontSize: 12)),
      ]),
    );
  }
}

class EpisodeTile extends StatelessWidget {
  const EpisodeTile({super.key, required this.episode, required this.onTap, this.showArt = true});
  final Episode episode;
  final VoidCallback onTap;
  final bool showArt;

  String _date(DateTime? d) => d == null ? '' : '${d.day}/${d.month}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final cur = app.current?.path == episode.url || (app.current?.remote?.title == episode.title && app.current?.isPodcast == true);
    final dl = app.downloading[episode.url];
    final done = app.isDownloaded(episode.url);
    final meta = [
      _date(episode.date),
      if (episode.duration > 0) fmtDur(Duration(seconds: episode.duration)),
      if (!showArt) '' else episode.podcast,
    ].where((s) => s.isNotEmpty).join('  •  ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: cur ? C.surface2 : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: cur ? () => openPlayer(context) : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            child: Row(children: [
              if (showArt) ...[
                ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(width: 58, height: 58, child: NetArt(url: episode.art, seed: episode.url, icon: Icons.mic_rounded))),
                const SizedBox(width: 12),
              ] else
                Container(
                  width: 42,
                  height: 42,
                  margin: const EdgeInsetsDirectional.only(end: 12),
                  decoration: BoxDecoration(shape: BoxShape.circle, gradient: cur ? gGreen : null, color: cur ? null : C.surface2),
                  child: Icon(cur && app.playing ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded, color: Colors.white),
                ),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(episode.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, height: 1.3, color: cur ? C.green : C.text)),
                  const SizedBox(height: 3),
                  Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: tsMuted.copyWith(fontSize: 12)),
                ]),
              ),
              if (dl != null)
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(value: dl > 0 ? dl : null, strokeWidth: 2.6)),
                )
              else
                IconButton(
                  tooltip: done ? t('downloaded') : t('download'),
                  onPressed: done ? null : () => app.download(episode),
                  icon: Icon(done ? Icons.download_done_rounded : Icons.download_rounded, color: done ? C.teal : C.muted),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

class PodcastPage extends StatefulWidget {
  const PodcastPage({super.key, required this.podcast});
  final Podcast podcast;
  @override
  State<PodcastPage> createState() => _PodcastPageState();
}

class _PodcastPageState extends State<PodcastPage> {
  late Future<List<Episode>> f = PodcastApi.episodes(widget.podcast);

  @override
  Widget build(BuildContext context) {
    final p = widget.podcast;
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final sub = app.isSubscribed(p);
        return SubPage(
          title: p.title,
          child: FutureBuilder<List<Episode>>(
            future: f,
            builder: (context, s) {
              final eps = s.data ?? const <Episode>[];
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
                children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(width: 130, height: 130, child: GlowBorder(radius: 22, child: NetArt(url: p.art, seed: p.id, icon: Icons.mic_rounded))),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(p.title,
                            maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.25)),
                        const SizedBox(height: 4),
                        Text(p.author, maxLines: 2, overflow: TextOverflow.ellipsis, style: tsMuted),
                        const SizedBox(height: 12),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          sub
                              ? GhostButton(label: t('subscribed'), icon: Icons.check_rounded, onTap: () => app.toggleSubscribe(p))
                              : GreenButton(label: t('subscribe'), icon: Icons.add_rounded, small: true, onTap: () => app.toggleSubscribe(p)),
                          if (eps.isNotEmpty)
                            GhostButton(
                                label: t('play'),
                                icon: Icons.play_arrow_rounded,
                                onTap: () {
                                  app.playEpisodes(eps, 0, podcast: p);
                                  openPlayer(context);
                                }),
                        ]),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  SectionHeader(eps.isEmpty ? t('latest_episodes') : '${t('latest_episodes')} (${eps.length})'),
                  if (s.hasError) ErrorRetry(onRetry: () => setState(() => f = PodcastApi.episodes(p))),
                  if (!s.hasData && !s.hasError) const Loading(),
                  for (var i = 0; i < eps.length; i++) EpisodeTile(episode: eps[i], showArt: false, onTap: () => app.playEpisodes(eps, i, podcast: p)),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
