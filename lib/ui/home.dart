import 'dart:io';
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
  HeroEntry({required this.id, required this.title, required this.subtitle, required this.art, required this.onPlay, this.fav, this.onFav, this.menu});
  final String id, title, subtitle;
  final Widget art;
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
        final heroH = (contentW * (wide ? .3 : .5)).clamp(170.0, 330.0);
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
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Column(children: [
                        if (!wide) const HomeHeader(),
                        const SizedBox(height: 14),
                        SegTabs(items: catTabs(), selected: app.cat.index, onSelect: (i) => app.setCat(Cat.values[i])),
                        const SizedBox(height: 18),
                        HeroArea(height: heroH),
                        const SizedBox(height: 10),
                        const SeekBar(),
                        const SizedBox(height: 2),
                        const TransportControls(),
                        const SizedBox(height: 26),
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
    final cardW = ((w - 32 - 24) / (isWide(context) ? 4.4 : 2.75)).clamp(118.0, 260.0);
    return [
      SectionHeader(
        useHistory ? t('continue_watching') : t('recently_added'),
        icon: Icons.play_arrow_rounded,
        iconBg: true,
        onAll: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => useHistory ? const HistoryPage() : const AllMediaPage())),
      ),
      SizedBox(
        height: cardW / 1.7 + 60,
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
        onPressed: () => Scaffold.of(context).openDrawer(),
        icon: const Icon(Icons.menu_rounded, size: 28, color: C.icon),
        tooltip: t('menu'),
      ),
      const Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: FittedBox(fit: BoxFit.scaleDown, child: BrandHeader()))),
      const HeaderActions(),
    ]);
  }
}

class HeaderActions extends StatelessWidget {
  const HeaderActions({super.key, this.avatar = 40});
  final double avatar;
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(onPressed: () => openSearch(context), icon: const Icon(Icons.search_rounded, size: 26, color: C.icon), tooltip: t('search_media')),
      IconButton(onPressed: () => castSheet(context), icon: const Icon(Icons.cast_rounded, size: 24, color: C.icon), tooltip: t('cast')),
      IconButton(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsPage())),
        tooltip: t('notifications'),
        icon: Stack(clipBehavior: Clip.none, children: [
          const Icon(Icons.notifications_none_rounded, size: 26, color: C.icon),
          if (app.unread > 0)
            PositionedDirectional(
              end: 1,
              top: 0,
              child: Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: C.green, border: Border.all(color: Colors.white, width: 1.5))),
            ),
        ]),
      ),
      const SizedBox(width: 2),
      Avatar(size: avatar),
    ]);
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, this.size = 40, this.onTap});
  final double size;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final photo = app.avatarPath;
    final name = app.userName;
    Widget inner;
    if (photo != null && File(photo).existsSync()) {
      inner = ClipOval(child: Image.file(File(photo), width: size, height: size, fit: BoxFit.cover, cacheWidth: (size * 3).round()));
    } else if (name.isNotEmpty) {
      inner = Center(child: Text(name.characters.first.toUpperCase(), style: brand(size * .42, color: Colors.white)));
    } else {
      inner = Icon(Icons.person_rounded, color: Colors.white, size: size * .66);
    }
    return GestureDetector(
      onTap: onTap ?? () => profileSheet(context),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, gradient: gGreen, border: Border.all(color: Colors.white, width: 2), boxShadow: greenGlow(.25)),
        child: inner,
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
  int focus = 0;

  @override
  void initState() {
    super.initState();
    if (app.cat == Cat.radio) OnlineCache.countryStations();
    if (app.cat == Cat.podcasts) OnlineCache.topPodcasts();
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
          subtitle: list[i].isVideo ? list[i].folder : (list[i].artist.isNotEmpty ? list[i].artist : list[i].folder),
          art: MediaArt(list[i], iconScale: .3, cache: 700),
          fav: app.favorites.contains(list[i].path),
          onFav: () => app.toggleFav(list[i].path),
          menu: ItemMenu(item: list[i], light: true),
          onPlay: () {
            if (app.current?.path == list[i].path) {
              openPlayer(context);
            } else if (list[i].isVideo) {
              playFrom(context, list, i);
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
              color: Colors.white,
              padding: const EdgeInsets.all(18),
              child: NetArt(url: list[i].favicon, seed: list[i].url, icon: Icons.radio_rounded, iconScale: .3, fit: BoxFit.contain),
            ),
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
            art: NetArt(url: list[i].art, seed: list[i].url, icon: Icons.mic_rounded, iconScale: .3, cache: 700),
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
            art: NetArt(url: p.art, seed: p.id, icon: Icons.mic_rounded, iconScale: .3, cache: 700),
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
            if (!s.hasData) return SizedBox(height: widget.height + 46, child: const Loading());
            return _flow(context, _stations(context, s.data!.take(20).toList()), emptyIcon: Icons.radio_rounded);
          },
        );
      case Cat.podcasts:
        if (app.latestEpisodes.isNotEmpty) return _flow(context, _episodes(context, app.latestEpisodes.take(20).toList()), emptyIcon: Icons.podcasts_rounded);
        return FutureBuilder<List<Podcast>>(
          future: OnlineCache.topPodcasts(),
          builder: (context, s) {
            if (s.hasError) return _empty(Icons.wifi_off_rounded, t('offline'));
            if (!s.hasData) return SizedBox(height: widget.height + 46, child: const Loading());
            return _flow(context, _podcasts(context, s.data!.take(20).toList()), emptyIcon: Icons.podcasts_rounded);
          },
        );
    }
  }

  Widget _empty(IconData icon, String text) => SizedBox(
        height: widget.height + 46,
        child: Column(children: [
          SizedBox(
            height: widget.height,
            child: Center(
              child: GlowBorder(
                radius: 26,
                child: SizedBox(width: widget.height * 1.15, height: widget.height - 6, child: GradientArt(seed: text, icon: icon, iconScale: .3)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: C.text)),
        ]),
      );

  Widget _flow(BuildContext context, List<HeroEntry> entries, {required IconData emptyIcon}) {
    if (entries.isEmpty) return GestureDetector(onTap: app.pickAndPlay, child: _empty(emptyIcon, t('pick_something')));
    final cur = app.current?.path;
    final start = math.max(0, entries.indexWhere((e) => e.id == cur));
    final f = focus.clamp(0, entries.length - 1);
    return Column(children: [
      CoverFlow(
        key: ValueKey('${app.cat}-${entries.length}-${entries.first.id}'),
        height: widget.height,
        count: entries.length,
        initial: start,
        onChanged: (i) {
          if (i != focus && mounted) setState(() => focus = i);
        },
        onTapCenter: (i) => entries[i].onPlay(),
        builder: (context, i, center) => HeroCard(entry: entries[i], center: center, playing: entries[i].id == cur && app.playing),
      ),
      const SizedBox(height: 12),
      Text(entries[f].title, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: C.text)),
      Text(entries[f].subtitle, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: tsMuted.copyWith(fontSize: 13.5)),
    ]);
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
      radius: 26,
      width: center ? 4 : 3,
      glow: center,
      child: Stack(fit: StackFit.expand, children: [
        entry.art,
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x22000000), Colors.transparent, Color(0x55000000)], stops: [0, .5, 1]),
          ),
        ),
        if (center && entry.onFav != null)
          PositionedDirectional(
            end: 6,
            top: 4,
            child: IconButton(
              onPressed: entry.onFav,
              icon: Icon(entry.fav == true ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 32, color: entry.fav == true ? C.greenLight : Colors.white),
            ),
          ),
        PositionedDirectional(
          start: 12,
          bottom: 12,
          child: Container(
            width: center ? 50 : 42,
            height: center ? 50 : 42,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withValues(alpha: .25), border: Border.all(color: Colors.white, width: 2)),
            child: playing && center ? const Center(child: EqBars(size: 20, color: Colors.white)) : Icon(Icons.play_arrow_rounded, color: Colors.white, size: center ? 32 : 26),
          ),
        ),
        if (center && entry.menu != null) PositionedDirectional(end: 4, bottom: 6, child: SizedBox(width: 36, height: 44, child: entry.menu!)),
      ]),
    );
  }
}

/// Favorites · Downloads · Playlists · Albums · Artists (· Sheikhs · Folders)
class LibraryCards extends StatelessWidget {
  const LibraryCards({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    final cards = [
      LibCard(icon: Icons.favorite_rounded, filled: true, label: t('favorites'), count: tf('n_items', [app.favorites.length]), onTap: () => push(const FavoritesPage())),
      LibCard(icon: Icons.download_outlined, label: t('downloads'), count: tf('n_items', [app.downloadItems.length]), onTap: () => push(const DownloadsPage())),
      LibCard(icon: Icons.playlist_play_rounded, label: t('playlists'), count: tf('n_playlists', [app.playlists.length]), onTap: () => push(const PlaylistsPage())),
      LibCard(icon: Icons.album_outlined, label: t('albums'), count: tf('n_albums', [app.albums.length]), onTap: () => push(const AlbumsPage())),
      LibCard(icon: Icons.person_outline_rounded, label: t('artists'), count: tf('n_artists', [app.artists.length]), onTap: () => push(const ArtistsPage())),
      if (!compact) ...[
        LibCard(icon: Icons.menu_book_rounded, label: t('sheikhs'), count: tf('n_artists', [app.sheikhs.length]), onTap: () => push(const SheikhsPage())),
        LibCard(icon: Icons.folder_outlined, label: t('folders'), count: tf('n_folders', [app.folderRoots.length]), onTap: () => push(const FoldersPage())),
      ],
    ];
    final wide = isWide(context);
    if (compact) {
      return SizedBox(
        height: wide ? 124 : 108,
        child: Row(children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) SizedBox(width: wide ? 14 : 8),
            Expanded(child: cards[i]),
          ],
        ]),
      );
    }
    return GridView.count(
      crossAxisCount: wide ? 7 : 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: wide ? 1.05 : .82,
      children: cards,
    );
  }
}
