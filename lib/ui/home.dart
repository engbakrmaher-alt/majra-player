import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../online.dart';
import '../state.dart';
import '../theme.dart';
import 'discover.dart';
import 'library.dart';
import 'settings.dart';
import 'shell.dart';
import 'widgets.dart';

class HeroEntry {
  HeroEntry({required this.id, required this.title, required this.subtitle, required this.art, required this.badge, required this.onPlay, this.fav, this.onFav, this.menu, this.icon = Icons.graphic_eq_rounded});
  final String id, title, subtitle, badge;
  final Widget art;
  final IconData icon;
  final VoidCallback onPlay;
  final bool? fav;
  final VoidCallback? onFav;
  final Widget? menu;
}

List<(IconData, String)> catTabs() => [
      (Icons.music_note_rounded, t('music')),
      (Icons.movie_outlined, t('video')),
      (Icons.mic_none_rounded, t('podcasts')),
      (Icons.radio_rounded, t('radio')),
    ];

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final w = MediaQuery.sizeOf(context).width - (wide ? 260 : 0);
        final contentW = math.min(w, wide ? 1100.0 : w);
        final heroH = (contentW * (wide ? .3 : .47)).clamp(170.0, 330.0);
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            Stack(children: [
              Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: WavePainter()))),
              SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: contentW),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: Column(children: [
                        if (!wide) const HomeHeader(),
                        const SizedBox(height: 16),
                        SegTabs(items: catTabs(), selected: app.cat.index, onSelect: (i) => app.setCat(Cat.values[i])),
                        const SizedBox(height: 20),
                        HeroArea(height: heroH),
                        const SizedBox(height: 14),
                        Row(children: [
                          SquareGlassButton(icon: Icons.tune_rounded, tooltip: t('equalizer'), onTap: () => openEqualizer(context)),
                          const SizedBox(width: 12),
                          Expanded(child: Waveform(active: app.playing, height: 46)),
                          const SizedBox(width: 12),
                          SquareGlassButton(icon: Icons.playlist_play_rounded, tooltip: t('queue'), onTap: () => openQueue(context)),
                        ]),
                        const SizedBox(height: 8),
                        const SeekBar(),
                        const SizedBox(height: 4),
                        const TransportControls(),
                        SizedBox(height: wide ? 70 : 56),
                      ]),
                    ),
                  ),
                ),
              ),
            ]),
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: contentW),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    SectionHeader(t('my_library'), icon: Icons.folder_open_rounded, onAll: () => nav.value = 1),
                    const LibraryCards(compact: true),
                    ..._continue(context, contentW),
                    if (app.library.isEmpty && !app.scanning)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Glass(
                          child: EmptyState(
                            icon: Icons.travel_explore_rounded,
                            title: t('empty_library'),
                            subtitle: t('empty_library_sub'),
                            actions: [
                              OrangeButton(label: t('add_folder'), icon: Icons.create_new_folder_rounded, onTap: app.addFolder),
                              GhostButton(label: t('open_files'), icon: Icons.file_open_rounded, onTap: app.pickAndPlay),
                            ],
                          ),
                        ),
                      ),
                    if (app.scanning)
                      Padding(
                        padding: const EdgeInsets.only(top: 18),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                          const SizedBox(width: 10),
                          Text(t('scanning'), style: tsMuted),
                        ]),
                      ),
                    SizedBox(height: wide ? 30 : 120),
                  ]),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _continue(BuildContext context, double w) {
    final hist = app.validHistory;
    final useHistory = hist.isNotEmpty;
    final items = useHistory ? hist.take(15).map((e) => app.itemFor(e.path)).toList() : app.sorted.take(15).toList();
    if (items.isEmpty) return [];
    final cardW = ((w - 32 - 24) / (isWide(context) ? 4.4 : 2.75)).clamp(120.0, 260.0);
    return [
      SectionHeader(
        useHistory ? t('continue_watching') : t('recently_added'),
        icon: Icons.play_arrow_rounded,
        iconBg: true,
        onAll: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => useHistory ? const HistoryPage() : const AllMediaPage())),
      ),
      SizedBox(
        height: cardW / 1.75 + 62,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (context, i) => ContinueCard(
            item: items[i],
            width: cardW,
            progress: useHistory ? hist[i].progress : null,
            onTap: () => playFrom(context, items, i),
          ),
        ),
      ),
    ];
  }
}

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      const Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: FittedBox(fit: BoxFit.scaleDown, child: BrandHeader()))),
      const HeaderActions(),
    ]);
  }
}

class HeaderActions extends StatelessWidget {
  const HeaderActions({super.key});
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(onPressed: () => openSearch(context), icon: const Icon(Icons.search_rounded, size: 28), tooltip: t('search_media')),
      IconButton(onPressed: () => castSheet(context), icon: const Icon(Icons.cast_rounded, size: 26), tooltip: t('cast')),
      IconButton(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsPage())),
        tooltip: t('notifications'),
        icon: Stack(clipBehavior: Clip.none, children: [
          const Icon(Icons.notifications_none_rounded, size: 28),
          if (app.unread > 0)
            PositionedDirectional(
              end: 1,
              top: 0,
              child: Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(shape: BoxShape.circle, color: C.orange, border: Border.all(color: C.bg, width: 1.5)),
              ),
            ),
        ]),
      ),
      const SizedBox(width: 4),
      const Avatar(size: 46),
    ]);
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, this.size = 46});
  final double size;
  @override
  Widget build(BuildContext context) {
    final name = app.userName;
    return GestureDetector(
      onTap: () => profileSheet(context),
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [Colors.white.withValues(alpha: .5), C.blue.withValues(alpha: .5)]),
        ),
        child: Container(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3A4A6E), Color(0xFF1B2440)]),
          ),
          child: name.isEmpty
              ? Icon(Icons.person_rounded, color: const Color(0xFFC9D3EA), size: size * .62)
              : Center(child: Text(name.characters.first.toUpperCase(), style: brand(size * .4))),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ hero
class HeroArea extends StatefulWidget {
  const HeroArea({super.key, required this.height});
  final double height;
  @override
  State<HeroArea> createState() => _HeroAreaState();
}

class _HeroAreaState extends State<HeroArea> {
  @override
  void initState() {
    super.initState();
    OnlineCache.countryStations();
    OnlineCache.topPodcasts();
  }

  List<HeroEntry> _local(BuildContext context, List<MediaItem> base) {
    final list = <MediaItem>[];
    final cur = app.current;
    if (cur != null && base.any((m) => m.path == cur.path)) list.add(cur);
    for (final h in app.validHistory) {
      if (list.length >= 6) break;
      final m = app.library[h.path];
      if (m != null && base.contains(m) && !list.any((x) => x.path == m.path)) list.add(m);
    }
    for (final m in base) {
      if (list.length >= 15) break;
      if (!list.any((x) => x.path == m.path)) list.add(m);
    }
    return [
      for (var i = 0; i < list.length; i++)
        HeroEntry(
          id: list[i].path,
          title: list[i].title,
          subtitle: list[i].isVideo ? (list[i].folder) : (list[i].artist.isNotEmpty ? list[i].artist : list[i].folder),
          art: MediaArt(list[i], iconScale: .3),
          badge: list[i].ext,
          icon: list[i].isVideo ? Icons.hd_rounded : Icons.graphic_eq_rounded,
          fav: app.favorites.contains(list[i].path),
          onFav: () => app.toggleFav(list[i].path),
          menu: ItemMenu(item: list[i]),
          onPlay: () {
            if (app.current?.path == list[i].path) {
              openPlayer(context);
            } else {
              app.playItems(list, i);
            }
          },
        ),
    ];
  }

  List<HeroEntry> _stations(BuildContext context, List<Station> list) => [
        for (var i = 0; i < list.length; i++)
          HeroEntry(
            id: list[i].url,
            title: list[i].name,
            subtitle: list[i].info,
            art: Container(
              color: const Color(0xFF101828),
              child: NetArt(url: list[i].favicon, seed: list[i].url, icon: Icons.radio_rounded, iconScale: .3, fit: BoxFit.contain),
            ),
            badge: t('live'),
            icon: Icons.sensors_rounded,
            fav: app.isFavStation(list[i]),
            onFav: () => app.toggleFavStation(list[i]),
            onPlay: () {
              if (app.current?.path == list[i].url) {
                openPlayer(context);
              } else {
                app.playStations(list, i);
              }
            },
          ),
      ];

  List<HeroEntry> _episodes(BuildContext context, List<Episode> list) => [
        for (var i = 0; i < list.length; i++)
          HeroEntry(
            id: list[i].url,
            title: list[i].title,
            subtitle: list[i].podcast,
            art: NetArt(url: list[i].art, seed: list[i].url, icon: Icons.mic_rounded, iconScale: .3),
            badge: list[i].video ? 'VIDEO' : 'PODCAST',
            icon: Icons.podcasts_rounded,
            onPlay: () {
              if (app.current?.path == list[i].url) {
                openPlayer(context);
              } else {
                app.playEpisodes(list, i);
              }
            },
          ),
      ];

  List<HeroEntry> _podcasts(BuildContext context, List<Podcast> list) => [
        for (final p in list)
          HeroEntry(
            id: p.id,
            title: p.title,
            subtitle: p.author,
            art: NetArt(url: p.art, seed: p.id, icon: Icons.mic_rounded, iconScale: .3),
            badge: 'PODCAST',
            icon: Icons.podcasts_rounded,
            onPlay: () => openPodcast(context, p),
          ),
      ];

  @override
  Widget build(BuildContext context) {
    switch (app.cat) {
      case Cat.music:
        return _flow(context, _local(context, app.audios), emptyIcon: Icons.library_music_rounded);
      case Cat.video:
        return _flow(context, _local(context, app.videos), emptyIcon: Icons.video_library_rounded);
      case Cat.radio:
        if (app.favStations.isNotEmpty) return _flow(context, _stations(context, app.favStations), emptyIcon: Icons.radio_rounded);
        return FutureBuilder<List<Station>>(
          future: OnlineCache.countryStations(),
          builder: (context, s) {
            if (s.hasError) return _empty(Icons.wifi_off_rounded, t('offline'));
            if (!s.hasData) return SizedBox(height: widget.height, child: const Loading());
            return _flow(context, _stations(context, s.data!.take(20).toList()), emptyIcon: Icons.radio_rounded);
          },
        );
      case Cat.podcasts:
        if (app.latestEpisodes.isNotEmpty) return _flow(context, _episodes(context, app.latestEpisodes.take(20).toList()), emptyIcon: Icons.podcasts_rounded);
        return FutureBuilder<List<Podcast>>(
          future: OnlineCache.topPodcasts(),
          builder: (context, s) {
            if (s.hasError) return _empty(Icons.wifi_off_rounded, t('offline'));
            if (!s.hasData) return SizedBox(height: widget.height, child: const Loading());
            return _flow(context, _podcasts(context, s.data!.take(20).toList()), emptyIcon: Icons.podcasts_rounded);
          },
        );
    }
  }

  Widget _empty(IconData icon, String text) => SizedBox(
        height: widget.height,
        child: Center(
          child: GlowBorder(
            radius: 28,
            child: SizedBox(
              width: widget.height * 1.1,
              height: widget.height,
              child: Stack(fit: StackFit.expand, children: [
                GradientArt(seed: text, icon: icon, iconScale: .28),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: Text(text, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ]),
            ),
          ),
        ),
      );

  Widget _flow(BuildContext context, List<HeroEntry> entries, {required IconData emptyIcon}) {
    if (entries.isEmpty) {
      return GestureDetector(onTap: app.pickAndPlay, child: _empty(emptyIcon, t('pick_something')));
    }
    final cur = app.current?.path;
    final start = math.max(0, entries.indexWhere((e) => e.id == cur));
    return CoverFlow(
      key: ValueKey('${app.cat}-${entries.length}-${entries.first.id}'),
      height: widget.height,
      count: entries.length,
      initial: start,
      onTapCenter: (i) => entries[i].onPlay(),
      builder: (context, i, center) => HeroCard(entry: entries[i], center: center, playing: entries[i].id == cur && app.playing),
    );
  }
}

class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.entry, required this.center, this.playing = false});
  final HeroEntry entry;
  final bool center;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    return GlowBorder(
      radius: 28,
      width: center ? 1.8 : 1.2,
      glow: center,
      gradient: center ? gBorder : LinearGradient(colors: [Colors.white.withValues(alpha: .35), C.blue.withValues(alpha: .35)]),
      child: Stack(fit: StackFit.expand, children: [
        entry.art,
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x33000000), Colors.transparent, Color(0xCC060914)],
              stops: [0, .45, 1],
            ),
          ),
        ),
        if (center) ...[
          PositionedDirectional(
            start: 16,
            top: 14,
            child: Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .92), borderRadius: BorderRadius.circular(6)),
                child: Icon(entry.icon, size: 16, color: const Color(0xFF0B1020)),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: Colors.white, width: 1.6)),
                child: Text(entry.badge, style: brand(13, w: FontWeight.w700)),
              ),
            ]),
          ),
          if (entry.onFav != null)
            PositionedDirectional(
              end: 6,
              top: 4,
              child: IconButton(
                onPressed: entry.onFav,
                icon: Icon(entry.fav == true ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 32, color: entry.fav == true ? C.red : Colors.white),
              ),
            ),
          PositionedDirectional(
            start: 18,
            end: 8,
            bottom: 12,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    if (playing) const Padding(padding: EdgeInsetsDirectional.only(end: 8), child: EqBars(size: 18)),
                    Expanded(
                      child: Text(entry.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, shadows: [Shadow(color: Colors.black54, blurRadius: 10)])),
                    ),
                  ]),
                  if (entry.subtitle.isNotEmpty)
                    Text(entry.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, color: Color(0xFFE3E7F2))),
                ]),
              ),
              if (entry.menu != null) SizedBox(width: 34, height: 40, child: entry.menu!),
            ]),
          ),
        ] else
          PositionedDirectional(
            start: 12,
            bottom: 12,
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: .35),
                border: Border.all(color: Colors.white.withValues(alpha: .8), width: 1.6),
              ),
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 30),
            ),
          ),
      ]),
    );
  }
}

/// Favorites · Downloads · Playlists · Albums · Artists (· Folders)
class LibraryCards extends StatelessWidget {
  const LibraryCards({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    final cards = [
      LibCard(icon: Icons.favorite_rounded, iconColor: const Color(0xFFFF4D6A), label: t('favorites'), count: tf('n_items', [app.favorites.length]), tint: cardTints[0], onTap: () => push(const FavoritesPage())),
      LibCard(icon: Icons.download_rounded, iconColor: const Color(0xFF4FC3FF), label: t('downloads'), count: tf('n_items', [app.downloadItems.length]), tint: cardTints[1], onTap: () => push(const DownloadsPage())),
      LibCard(icon: Icons.library_music_rounded, iconColor: const Color(0xFFC4A1FF), label: t('playlists'), count: tf('n_playlists', [app.playlists.length]), tint: cardTints[2], onTap: () => push(const PlaylistsPage())),
      LibCard(icon: Icons.album_rounded, iconColor: const Color(0xFFFFC233), label: t('albums'), count: tf('n_albums', [app.albums.length]), tint: cardTints[3], onTap: () => push(const AlbumsPage())),
      LibCard(icon: Icons.person_outline_rounded, iconColor: const Color(0xFF34E0C8), label: t('artists'), count: tf('n_artists', [app.artists.length]), tint: cardTints[4], onTap: () => push(const ArtistsPage())),
      if (!compact)
        LibCard(icon: Icons.folder_rounded, iconColor: const Color(0xFF67E8F9), label: t('folders'), count: tf('n_folders', [app.folderGroups.length]), tint: cardTints[5], onTap: () => push(const FoldersPage())),
    ];
    final wide = isWide(context);
    if (compact || wide) {
      return SizedBox(
        height: wide ? 130 : 112,
        child: Row(children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) SizedBox(width: wide ? 14 : 8),
            Expanded(child: cards[i]),
          ],
        ]),
      );
    }
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.05,
      children: cards,
    );
  }
}
