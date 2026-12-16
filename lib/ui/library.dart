import 'package:flutter/material.dart';

import '../i18n.dart';
import '../state.dart';
import '../theme.dart';
import 'home.dart' show LibraryCards;
import 'shell.dart';
import 'widgets.dart';

EdgeInsets pagePad(BuildContext context) => isWide(context) ? const EdgeInsets.fromLTRB(24, 8, 24, 24) : const EdgeInsets.fromLTRB(16, 6, 16, 120);

class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.actions = const [], this.subtitle});
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 14),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: C.text)),
            if (subtitle != null) Text(subtitle!, style: tsMuted),
          ]),
        ),
        ...actions,
      ]),
    );
  }
}

/// A plain list of media inside a SubPage, with "play all".
class MediaListPage extends StatelessWidget {
  const MediaListPage({super.key, required this.title, required this.items, this.empty, this.playlist, this.actions = const [], this.progress});
  final String title;
  final List<MediaItem> Function() items;
  final Widget? empty;
  final String? playlist;
  final List<Widget> actions;
  final double? Function(int i)? progress;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final list = items();
        return SubPage(
          title: title,
          subtitle: tf('n_items', [list.length]),
          actions: [
            ...actions,
            if (list.isNotEmpty)
              RoundIcon(
                  icon: Icons.shuffle_rounded,
                  tooltip: t('shuffle'),
                  onTap: () {
                    final l = [...list]..shuffle();
                    playFrom(context, l, 0);
                  }),
            if (list.isNotEmpty) RoundIcon(icon: Icons.play_arrow_rounded, active: true, tooltip: t('play_all'), onTap: () => playFrom(context, list, 0)),
          ],
          child: list.isEmpty
              ? (empty ?? EmptyState(icon: Icons.inbox_rounded, title: t('no_results')))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 40),
                  itemCount: list.length,
                  itemBuilder: (context, i) => MediaTile(
                    item: list[i],
                    playlist: playlist,
                    progress: progress?.call(i),
                    current: app.current?.path == list[i].path,
                    onTap: () => playFrom(context, list, i),
                  ),
                ),
        );
      },
    );
  }
}

// =================================================================== library tab
class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  int seg = 0; // 0 all, 1 songs, 2 quran, 3 video

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final kind = seg == 1 || seg == 2 ? Kind.audio : (seg == 3 ? Kind.video : null);
        var list = app.search(app.query, kind: kind);
        if (seg == 1) list = list.where((m) => !app.isQuran(m)).toList();
        if (seg == 2) {
          final q = app.quran;
          final hit = list.toSet();
          list = app.query.trim().isEmpty ? q : q.where(hit.contains).toList();
        }
        return CustomScrollView(slivers: [
          SliverPadding(
            padding: pagePad(context).copyWith(bottom: 0),
            sliver: SliverList.list(children: [
              PageTitle(t('library'), subtitle: tf('n_items', [app.library.length]), actions: [
                RoundIcon(icon: Icons.refresh_rounded, onTap: app.scan, tooltip: t('rescan')),
                RoundIcon(icon: Icons.create_new_folder_rounded, onTap: app.addFolder, tooltip: t('add_folder')),
                RoundIcon(icon: Icons.add_rounded, active: true, onTap: app.pickAndPlay, tooltip: t('open_files')),
              ]),
              SearchField(hint: t('search_media'), initial: app.query, onChanged: app.setQuery),
              const SizedBox(height: 16),
              const LibraryCards(),
              if (!wide) ...[const SizedBox(height: 12), const QuranBanner()],
              const SizedBox(height: 18),
              SegTabs(
                height: 50,
                items: [
                  (Icons.apps_rounded, '${t('all')} (${app.library.length})'),
                  (Icons.music_note_rounded, '${t('songs')} (${app.songs.length})'),
                  (Icons.menu_book_rounded, '${t('quran')} (${app.quran.length})'),
                  (Icons.movie_outlined, '${t('video')} (${app.videos.length})'),
                ],
                selected: seg,
                onSelect: (i) => setState(() => seg = i),
              ),
              if (app.scanning) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator(minHeight: 2)),
              const SizedBox(height: 10),
            ]),
          ),
          if (seg == 2 && list.isNotEmpty)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(wide ? 24 : 8, 0, wide ? 24 : 8, 130),
              sliver: SliverList.builder(
                itemCount: list.length,
                itemBuilder: (context, i) {
                  final m = list[i];
                  final r = app.reciterOf(m);
                  final head = i == 0 || artistKey(app.reciterOf(list[i - 1])) != artistKey(r);
                  final tile = QuranTile(item: m, onTap: () => playFrom(context, list, i));
                  if (!head) return tile;
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    ReciterHeader(name: r, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReciterPage(name: r)))),
                    tile,
                  ]);
                },
              ),
            )
          else if (list.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: app.query.isNotEmpty ? Icons.search_off_rounded : (seg == 2 ? Icons.menu_book_rounded : Icons.video_library_rounded),
                title: app.query.isNotEmpty ? t('no_results') : (seg == 2 ? t('no_quran') : t('empty_library')),
                subtitle: app.query.isNotEmpty ? null : (seg == 2 ? t('no_quran_sub') : t('empty_library_sub')),
                actions: app.query.isNotEmpty ? [] : [GreenButton(label: t('add_folder'), icon: Icons.create_new_folder_rounded, onTap: app.addFolder)],
              ),
            )
          else if (wide)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 30),
              sliver: SliverGrid.builder(
                gridDelegate:
                    const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 250, mainAxisSpacing: 18, crossAxisSpacing: 16, childAspectRatio: .95),
                itemCount: list.length,
                itemBuilder: (context, i) => ContinueCard(item: list[i], width: 250, onTap: () => playFrom(context, list, i)),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 130),
              sliver: SliverList.builder(
                itemCount: list.length,
                itemBuilder: (context, i) => MediaTile(item: list[i], current: app.current?.path == list[i].path, onTap: () => playFrom(context, list, i)),
              ),
            ),
        ]);
      },
    );
  }
}

class AllMediaPage extends StatelessWidget {
  const AllMediaPage({super.key});
  @override
  Widget build(BuildContext context) => MediaListPage(title: t('recently_added'), items: () => app.sorted);
}

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});
  @override
  Widget build(BuildContext context) => MediaListPage(
        title: t('favorites'),
        items: () => app.favoriteItems,
        empty: EmptyState(icon: Icons.favorite_rounded, title: t('no_favorites'), subtitle: t('no_favorites_sub')),
      );
}

class DownloadsPage extends StatelessWidget {
  const DownloadsPage({super.key});
  @override
  Widget build(BuildContext context) => MediaListPage(
        title: t('downloads'),
        items: () => app.downloadItems,
        empty: EmptyState(icon: Icons.download_rounded, title: t('no_downloads'), subtitle: t('no_downloads_sub')),
      );
}

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});
  @override
  Widget build(BuildContext context) {
    return MediaListPage(
      title: t('history'),
      items: () => app.validHistory.map((e) => app.itemFor(e.path)).toList(),
      progress: (i) {
        final h = app.validHistory;
        return i < h.length ? h[i].progress : null;
      },
      actions: [
        RoundIcon(
            icon: Icons.delete_sweep_rounded,
            tooltip: t('clear_history'),
            onTap: () {
              app.clearHistory();
              toast(context, t('history_cleared'));
            }),
      ],
    );
  }
}

// =================================================================== playlists
class PlaylistsPage extends StatelessWidget {
  const PlaylistsPage({super.key});

  Future<void> _create(BuildContext context) async {
    final n = await inputDialog(context, title: t('new_playlist'), hint: t('playlist_name'), ok: t('create'));
    if (n != null) app.createPlaylist(n);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final names = app.playlists.keys.toList();
        return SubPage(
          title: t('playlists'),
          subtitle: tf('n_playlists', [names.length]),
          actions: [RoundIcon(icon: Icons.add_rounded, active: true, tooltip: t('new_playlist'), onTap: () => _create(context))],
          child: names.isEmpty
              ? EmptyState(
                  icon: Icons.library_music_rounded,
                  title: t('no_playlists'),
                  subtitle: t('empty_playlist_sub'),
                  actions: [GreenButton(label: t('new_playlist'), icon: Icons.add_rounded, onTap: () => _create(context))],
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 220, mainAxisSpacing: 16, crossAxisSpacing: 14, childAspectRatio: .82),
                  itemCount: names.length,
                  itemBuilder: (context, i) {
                    final n = names[i];
                    final items = app.playlistItems(n);
                    return CollectionCard(
                      title: n,
                      subtitle: tf('n_items', [items.length]),
                      art: items.isEmpty ? GradientArt(seed: n, icon: Icons.queue_music_rounded) : MediaArt(items.first),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlaylistPage(name: n))),
                    );
                  },
                ),
        );
      },
    );
  }
}

class PlaylistPage extends StatelessWidget {
  const PlaylistPage({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return MediaListPage(
      title: name,
      playlist: name,
      items: () => app.playlistItems(name),
      empty: EmptyState(icon: Icons.queue_music_rounded, title: t('empty_playlist'), subtitle: t('empty_playlist_sub')),
      actions: [
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (v) async {
            if (v == 'rename') {
              final n = await inputDialog(context, title: t('rename'), initial: name);
              if (n != null && n.trim().isNotEmpty) {
                app.renamePlaylist(name, n);
                if (context.mounted) Navigator.pop(context);
              }
            } else if (v == 'delete') {
              app.deletePlaylist(name);
              if (context.mounted) Navigator.pop(context);
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 'rename', child: Text(t('rename'))),
            PopupMenuItem(value: 'delete', child: Text(t('delete'), style: const TextStyle(color: C.red))),
          ],
        ),
      ],
    );
  }
}

class CollectionCard extends StatelessWidget {
  const CollectionCard({super.key, required this.title, required this.subtitle, required this.art, required this.onTap, this.round = false});
  final String title, subtitle;
  final Widget art;
  final VoidCallback onTap;
  final bool round;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Column(crossAxisAlignment: round ? CrossAxisAlignment.center : CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 1,
          child: round
              ? Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white, boxShadow: softShadow),
                  child: ClipOval(child: art),
                )
              : GlowBorder(radius: 18, width: 3, glow: false, child: ClipRRect(borderRadius: BorderRadius.circular(15), child: art)),
        ),
        const SizedBox(height: 8),
        Text(title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: round ? TextAlign.center : TextAlign.start,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: C.text)),
        Text(subtitle, maxLines: 1, style: tsMuted.copyWith(fontSize: 12.5)),
      ]),
    );
  }
}

// =================================================================== albums / artists / folders
class _GroupGrid extends StatelessWidget {
  const _GroupGrid({required this.title, required this.groups, required this.countKey, required this.icon, required this.empty});
  final String title;
  final Map<String, List<MediaItem>> Function() groups;
  final String countKey;
  final IconData icon;
  final Widget empty;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final g = groups();
        final keys = g.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
        return SubPage(
          title: title,
          subtitle: tf(countKey, [keys.length]),
          child: keys.isEmpty
              ? empty
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisSpacing: 16, crossAxisSpacing: 14, childAspectRatio: .8),
                  itemCount: keys.length,
                  itemBuilder: (context, i) {
                    final k = keys[i];
                    final items = g[k]!;
                    final label = baseName(k);
                    final withCover = items.where((m) => m.meta?.cover != null).firstOrNull;
                    return CollectionCard(
                      title: label,
                      subtitle: tf('n_tracks', [items.length]),
                      art: withCover != null
                          ? MediaArt(withCover, decode: 360)
                          : (items.first.isVideo ? MediaArt(items.first, decode: 360) : GradientArt(seed: k, icon: icon)),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => MediaListPage(title: label, items: () => groups()[k] ?? []),
                      )),
                    );
                  },
                ),
        );
      },
    );
  }
}

class AlbumsPage extends StatelessWidget {
  const AlbumsPage({super.key});
  @override
  Widget build(BuildContext context) => _GroupGrid(
        title: t('albums'),
        groups: () => app.albums,
        countKey: 'n_albums',
        icon: Icons.album_rounded,
        empty: EmptyState(icon: Icons.album_rounded, title: t('no_albums'), subtitle: t('no_albums_sub')),
      );
}

/// Singers and reciters, each with a round photo.
class ArtistsPage extends StatelessWidget {
  const ArtistsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final g = app.artists;
        final names = g.keys.toList();
        return SubPage(
          title: t('artists'),
          subtitle: tf('n_artists', [names.length]),
          child: names.isEmpty
              ? EmptyState(icon: Icons.mic_none_rounded, title: t('no_artists'), subtitle: t('no_artists_sub'))
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 170, mainAxisSpacing: 18, crossAxisSpacing: 14, childAspectRatio: .74),
                  itemCount: names.length,
                  itemBuilder: (context, i) {
                    final n = names[i];
                    final items = g[n]!;
                    final cover = items.map((m) => m.meta?.cover).whereType<String>().firstOrNull;
                    return CollectionCard(
                      round: true,
                      title: n,
                      subtitle: tf('n_tracks', [items.length]),
                      art: LayoutBuilder(builder: (context, c) => ArtistArt(name: n, size: c.maxWidth, fallbackCover: cover)),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ArtistPage(name: n))),
                    );
                  },
                ),
        );
      },
    );
  }
}

/// One singer / reciter: photo on top, their tracks below.
class ArtistPage extends StatelessWidget {
  const ArtistPage({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final list = app.artists[name] ?? const <MediaItem>[];
        final cover = list.map((m) => m.meta?.cover).whereType<String>().firstOrNull;
        return SubPage(
          title: name,
          subtitle: tf('n_tracks', [list.length]),
          actions: [
            if (list.isNotEmpty) RoundIcon(icon: Icons.shuffle_rounded, tooltip: t('shuffle'), onTap: () => playFrom(context, [...list]..shuffle(), 0)),
            if (list.isNotEmpty) RoundIcon(icon: Icons.play_arrow_rounded, active: true, tooltip: t('play_all'), onTap: () => playFrom(context, list, 0)),
          ],
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 40),
            itemCount: list.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 14),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white, boxShadow: softShadow),
                      child: ArtistArt(name: name, size: 150, fallbackCover: cover),
                    ),
                  ),
                );
              }
              final m = list[i - 1];
              return MediaTile(item: m, current: app.current?.path == m.path, onTap: () => playFrom(context, list, i - 1));
            },
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------------ Quran
/// Wide card that opens the Quran page (reciters with their photos).
class QuranBanner extends StatelessWidget {
  const QuranBanner({super.key});
  @override
  Widget build(BuildContext context) {
    final r = app.reciters;
    final names = r.keys.take(4).toList();
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const QuranPage())),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: C.line), boxShadow: softShadow),
          child: Row(children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(gradient: gGreen, borderRadius: BorderRadius.circular(16)),
              child: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('quran'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: C.text)),
                const SizedBox(height: 2),
                Text('${tf('n_reciters', [r.length])}  •  ${tf('n_surahs', [app.quran.length])}', style: tsMuted.copyWith(fontSize: 12.5)),
              ]),
            ),
            for (var i = 0; i < names.length; i++)
              Align(
                widthFactor: .7,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                  child: ArtistArt(name: names[i], size: 34),
                ),
              ),
            const SizedBox(width: 6),
            Icon(Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: C.muted),
          ]),
        ),
      ),
    );
  }
}

/// Reciter name row above their surahs.
class ReciterHeader extends StatelessWidget {
  const ReciterHeader({super.key, required this.name, required this.onTap});
  final String name;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final n = app.reciters[name]?.length ?? 0;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white, boxShadow: softShadow),
            child: ArtistArt(name: name, size: 44),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: C.text)),
              Text(tf('n_surahs', [n]), style: tsMuted.copyWith(fontSize: 12)),
            ]),
          ),
          Icon(Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: C.muted),
        ]),
      ),
    );
  }
}

/// One recitation: surah number in a green circle, surah name, reciter.
class QuranTile extends StatelessWidget {
  const QuranTile({super.key, required this.item, required this.onTap});
  final MediaItem item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final cur = app.current?.path == item.path;
    final n = surahOf(item.title);
    final d = item.duration;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: cur ? C.mint : Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: C.line)),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: cur ? C.green : C.mint),
                child: n > 0
                    ? Text('$n', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: cur ? Colors.white : C.greenDeep))
                    : Icon(Icons.menu_book_rounded, size: 20, color: cur ? Colors.white : C.green),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(app.quranTitle(item),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: cur ? C.greenDeep : C.text)),
                  const SizedBox(height: 2),
                  Text([app.reciterOf(item), if (d != null) fmtDur(d)].join('  •  '),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: tsMuted.copyWith(fontSize: 12.5)),
                ]),
              ),
              if (cur) Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: EqBars(active: app.playing)),
              ItemMenu(item: item),
            ]),
          ),
        ),
      ),
    );
  }
}

/// All reciters, each with a round photo.
class QuranPage extends StatelessWidget {
  const QuranPage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final g = app.reciters;
        final names = g.keys.toList();
        return SubPage(
          title: t('quran'),
          subtitle: '${tf('n_reciters', [names.length])}  •  ${tf('n_surahs', [app.quran.length])}',
          actions: [
            if (app.quran.isNotEmpty)
              RoundIcon(icon: Icons.play_arrow_rounded, active: true, tooltip: t('play_all'), onTap: () => playFrom(context, app.quran, 0)),
          ],
          child: names.isEmpty
              ? EmptyState(icon: Icons.menu_book_rounded, title: t('no_quran'), subtitle: t('no_quran_sub'))
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 170, mainAxisSpacing: 18, crossAxisSpacing: 14, childAspectRatio: .74),
                  itemCount: names.length,
                  itemBuilder: (context, i) {
                    final n = names[i];
                    return CollectionCard(
                      round: true,
                      title: n,
                      subtitle: tf('n_surahs', [g[n]!.length]),
                      art: LayoutBuilder(builder: (context, c) => ArtistArt(name: n, size: c.maxWidth)),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReciterPage(name: n))),
                    );
                  },
                ),
        );
      },
    );
  }
}

/// One reciter: photo, then the surahs in Mushaf order.
class ReciterPage extends StatelessWidget {
  const ReciterPage({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final list = app.reciters[name] ?? const <MediaItem>[];
        return SubPage(
          title: name,
          subtitle: tf('n_surahs', [list.length]),
          actions: [
            if (list.isNotEmpty) RoundIcon(icon: Icons.play_arrow_rounded, active: true, tooltip: t('play_all'), onTap: () => playFrom(context, list, 0)),
          ],
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 40),
            itemCount: list.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 14),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white, boxShadow: softShadow),
                      child: ArtistArt(name: name, size: 150),
                    ),
                  ),
                );
              }
              return QuranTile(item: list[i - 1], onTap: () => playFrom(context, list, i - 1));
            },
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------------ folders
String _folderName(String path) {
  final n = baseName(path);
  if (n == '0' || n == 'emulated') return t('phone_storage');
  return n;
}

IconData _folderIcon(String name) {
  final n = name.toLowerCase();
  if (n.contains('music') || n.contains('audio') || n.contains('اغان') || n.contains('أغان') || n.contains('موسيق')) return Icons.library_music_rounded;
  if (n.contains('movie') ||
      n.contains('video') ||
      n.contains('dcim') ||
      n.contains('camera') ||
      n.contains('فيديو') ||
      n.contains('افلام') ||
      n.contains('أفلام')) {
    return Icons.video_library_rounded;
  }
  if (n.contains('download') || n.contains('تحميل')) return Icons.download_rounded;
  if (n.contains('telegram') || n.contains('whatsapp')) return Icons.forum_rounded;
  if (n.contains('quran') || n.contains('قرآن') || n.contains('قران') || n.contains('شيخ')) return Icons.menu_book_rounded;
  if (n.contains('podcast')) return Icons.podcasts_rounded;
  return Icons.folder_rounded;
}

/// Top level of the folder browser.
class FoldersPage extends StatelessWidget {
  const FoldersPage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final roots = app.folderRoots;
        return SubPage(
          title: t('folders'),
          subtitle: tf('n_folders', [roots.length]),
          actions: [
            RoundIcon(icon: Icons.refresh_rounded, onTap: app.scan, tooltip: t('rescan')),
            RoundIcon(icon: Icons.create_new_folder_rounded, active: true, onTap: app.addFolder, tooltip: t('add_folder')),
          ],
          child: roots.isEmpty
              ? EmptyState(
                  icon: Icons.folder_rounded,
                  title: app.scanning ? t('scanning') : t('empty_library'),
                  subtitle: app.scanning ? null : t('empty_library_sub'),
                  actions: [GreenButton(label: t('add_folder'), icon: Icons.create_new_folder_rounded, onTap: app.addFolder)],
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 40),
                  itemCount: roots.length,
                  itemBuilder: (context, i) {
                    final r = roots[i];
                    return FolderRow(
                      name: _folderName(r),
                      count: app.countUnder(r),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FolderPage(path: r))),
                    );
                  },
                ),
        );
      },
    );
  }
}

/// One folder: its sub-folders first, then its files.
class FolderPage extends StatelessWidget {
  const FolderPage({super.key, required this.path});
  final String path;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final subs = app.subfolders(path);
        final files = app.filesIn(path);
        return SubPage(
          title: _folderName(path),
          subtitle: [
            if (subs.isNotEmpty) tf('n_folders', [subs.length]),
            if (files.isNotEmpty) tf('n_items', [files.length])
          ].join(' • '),
          actions: [
            if (files.isNotEmpty) RoundIcon(icon: Icons.shuffle_rounded, tooltip: t('shuffle'), onTap: () => playFrom(context, [...files]..shuffle(), 0)),
            if (files.isNotEmpty) RoundIcon(icon: Icons.play_arrow_rounded, active: true, tooltip: t('play_all'), onTap: () => playFrom(context, files, 0)),
          ],
          child: subs.isEmpty && files.isEmpty
              ? EmptyState(icon: Icons.folder_off_rounded, title: t('no_results'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 40),
                  itemCount: subs.length + files.length,
                  itemBuilder: (context, i) {
                    if (i < subs.length) {
                      final s = subs[i];
                      return FolderRow(
                        name: s.name,
                        count: app.countUnder(s.path),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FolderPage(path: s.path))),
                      );
                    }
                    final j = i - subs.length;
                    final m = files[j];
                    return MediaTile(item: m, current: app.current?.path == m.path, onTap: () => playFrom(context, files, j));
                  },
                ),
        );
      },
    );
  }
}

class FolderRow extends StatelessWidget {
  const FolderRow({super.key, required this.name, required this.count, required this.onTap});
  final String name;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
            child: Row(children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: C.mint, borderRadius: BorderRadius.circular(14)),
                child: Icon(_folderIcon(name), color: C.green, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: C.text)),
                  const SizedBox(height: 2),
                  Text(tf('n_items', [count]), style: tsMuted.copyWith(fontSize: 12.5)),
                ]),
              ),
              Icon(Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: C.muted),
            ]),
          ),
        ),
      ),
    );
  }
}

// =================================================================== search
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final list = q.trim().isEmpty ? <MediaItem>[] : app.search(q);
        return SubPage(
          title: t('search_media').replaceAll('...', ''),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: SearchField(hint: t('search_media'), autofocus: true, onChanged: (v) => setState(() => q = v)),
            ),
            Expanded(
              child: q.trim().isEmpty
                  ? const SizedBox()
                  : list.isEmpty
                      ? EmptyState(icon: Icons.search_off_rounded, title: t('no_results'))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(10, 0, 10, 40),
                          itemCount: list.length,
                          itemBuilder: (context, i) =>
                              MediaTile(item: list[i], current: app.current?.path == list[i].path, onTap: () => playFrom(context, list, i)),
                        ),
            ),
          ]),
        );
      },
    );
  }
}
