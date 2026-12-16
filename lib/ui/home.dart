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
  HeroEntry(
      {required this.id,
      required this.title,
      required this.subtitle,
      required this.art,
      required this.badge,
      required this.onPlay,
      this.fav,
      this.onFav,
      this.menu,
      this.icon = Icons.graphic_eq_rounded});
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
      (Icons.smart_display_outlined, t('video')),
      (Icons.mic_none_rounded, t('podcasts')),
      (Icons.sensors_rounded, t('radio')),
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
                        const SizedBox(height: 14),
                        SegTabs(items: catTabs(), selected: app.cat.index, onSelect: (i) => app.setCat(Cat.values[i])),
                        const SizedBox(height: 22),
                        HeroArea(height: heroH),
                        const SizedBox(height: 14),
                        const NowTitle(),
                        const SizedBox(height: 6),
                        const SeekBar(),
                        const SizedBox(height: 2),
                        const TransportControls(),
                        SizedBox(height: wide ? 20 : 6),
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
                    SectionHeader(t('my_library'), icon: Icons.folder_outlined, onAll: () => nav.value = 1),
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
                              GreenButton(label: t('add_folder'), icon: Icons.create_new_folder_rounded, onTap: app.addFolder),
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
        height: cardW / 1.7 + 62,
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
      IconButton(
        onPressed: () => Scaffold.maybeOf(context)?.openDrawer(),
        icon: const Icon(Icons.menu_rounded, size: 28, color: C.text),
        tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
      ),
      const Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: FittedBox(fit: BoxFit.scaleDown, child: BrandHeader()))),
      const HeaderActions(),
    ]);
  }
}

class HeaderActions extends StatelessWidget {
  const HeaderActions({super.key});
  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 380;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(
          onPressed: () => openSearch(context),
          icon: const Icon(Icons.search_rounded, size: 26, color: C.text),
          tooltip: t('search_media'),
          visualDensity: VisualDensity.compact),
      if (!narrow)
        IconButton(
            onPressed: () => castSheet(context),
            icon: const Icon(Icons.cast_rounded, size: 24, color: C.text),
            tooltip: t('cast'),
            visualDensity: VisualDensity.compact),
      IconButton(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsPage())),
        tooltip: t('notifications'),
        visualDensity: VisualDensity.compact,
        icon: Stack(clipBehavior: Clip.none, children: [
          const Icon(Icons.notifications_none_rounded, size: 26, color: C.text),
          if (app.unread > 0)
            PositionedDirectional(
              end: 1,
              top: 0,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(shape: BoxShape.circle, color: C.green, border: Border.all(color: Colors.white, width: 1.5)),
              ),
            ),
        ]),
      ),
      const SizedBox(width: 4),
      const Avatar(size: 40),
    ]);
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) {
    final name = app.userName;
    return GestureDetector(
      onTap: () => profileSheet(context),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: C.mint, border: Border.all(color: C.green.withValues(alpha: .35))),
        child: name.isEmpty
            ? Icon(Icons.person_rounded, color: C.green, size: size * .62)
            : Center(child: Text(name.characters.first.toUpperCase(), style: brand(size * .42, color: C.greenDeep))),
      ),
    );
  }
}

/// Title + artist of what's playing, under the carousel.
class NowTitle extends StatelessWidget {
  const NowTitle({super.key});
  @override
  Widget build(BuildContext context) {
    final it = app.current;
    if (it == null) return const SizedBox(height: 4);
    return GestureDetector(
      onTap: () => openPlayer(context),
      child: Column(children: [
        Text(it.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: C.text)),
        if (it.subtitle.isNotEmpty)
          Text(it.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: tsMuted.copyWith(fontSize: 13.5)),
      ]),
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
              // a video needs its screen, otherwise only the cover shows while it plays
              if (list[i].isVideo) openPlayer(context);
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
              color: Colors.white,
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
                if (list[i].video) openPlayer(context);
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
        return _flow(context, _local(context, app.songs.isNotEmpty ? app.songs : app.audios), emptyIcon: Icons.library_music_rounded);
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
                  child: Text(text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15, color: Colors.white, shadows: [Shadow(color: Colors.black54, blurRadius: 8)])),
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
    final found = entries.indexWhere((e) => e.id == cur);
    // nothing playing: start on the second card so there are cards on both sides, like the design
    final start = found >= 0 ? found : (entries.length >= 3 ? 1 : 0);
    return CoverFlow(
      key: ValueKey('${app.cat}-${entries.length}-${entries.first.id}'),
      height: widget.height,
      count: entries.length,
      initial: start,
      onTapCenter: (i) => entries[i].onPlay(),
      builder: (context, i, center) => HeroCard(entry: entries[i], center: center, current: entries[i].id == cur, playing: entries[i].id == cur && app.playing),
    );
  }
}

class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.entry, required this.center, this.playing = false, this.current = false});
  final HeroEntry entry;
  final bool center;
  final bool playing;

  /// This card is what the player has loaded: its round button pauses / resumes.
  final bool current;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: center ? const [BoxShadow(color: Color(0x330E3B22), blurRadius: 18, offset: Offset(0, 8))] : null,
      ),
      padding: const EdgeInsets.all(3),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: Stack(fit: StackFit.expand, children: [
          entry.art,
          if (center) ...[
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x22000000), Colors.transparent, Color(0x55000000)],
                  stops: [0, .5, 1],
                ),
              ),
            ),
            if (entry.onFav != null)
              PositionedDirectional(
                end: 4,
                top: 4,
                child: IconButton(
                  onPressed: entry.onFav,
                  icon: Icon(entry.fav == true ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      size: 28, color: entry.fav == true ? C.red : Colors.white),
                ),
              ),
            if (playing) const PositionedDirectional(start: 16, top: 16, child: EqBars(size: 18, color: Colors.white)),
            PositionedDirectional(
              start: 12,
              bottom: 12,
              child: GestureDetector(
                onTap: current ? app.playPause : entry.onPlay,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withValues(alpha: .25),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 26),
                ),
              ),
            ),
            if (entry.menu != null) PositionedDirectional(end: 2, bottom: 6, child: SizedBox(width: 36, height: 40, child: entry.menu!)),
          ],
        ]),
      ),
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
      LibCard(icon: Icons.favorite_rounded, label: t('favorites'), count: tf('n_items', [app.favorites.length]), onTap: () => push(const FavoritesPage())),
      LibCard(icon: Icons.download_outlined, label: t('downloads'), count: tf('n_items', [app.downloadItems.length]), onTap: () => push(const DownloadsPage())),
      LibCard(
          icon: Icons.queue_music_rounded, label: t('playlists'), count: tf('n_playlists', [app.playlists.length]), onTap: () => push(const PlaylistsPage())),
      LibCard(icon: Icons.album_outlined, label: t('albums'), count: tf('n_albums', [app.albums.length]), onTap: () => push(const AlbumsPage())),
      LibCard(icon: Icons.person_outline_rounded, label: t('artists'), count: tf('n_artists', [app.artists.length]), onTap: () => push(const ArtistsPage())),
      if (!compact)
        LibCard(icon: Icons.folder_outlined, label: t('folders'), count: tf('n_folders', [app.folderRoots.length]), onTap: () => push(const FoldersPage())),
    ];
    if (isWide(context) && !compact) {
      cards.insert(5, LibCard(icon: Icons.menu_book_rounded, label: t('quran'), count: tf('n_reciters', [app.reciters.length]), onTap: () => push(const QuranPage())));
    }
    final wide = isWide(context);
    if (compact || wide) {
      return SizedBox(
        height: wide ? 124 : 106,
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
