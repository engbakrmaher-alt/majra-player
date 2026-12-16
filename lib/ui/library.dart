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
            Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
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
            if (list.isNotEmpty) RoundIcon(icon: Icons.shuffle_rounded, tooltip: t('shuffle'), onTap: () {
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
  int seg = 0; // 0 all, 1 music, 2 video

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final kind = seg == 1 ? Kind.audio : (seg == 2 ? Kind.video : null);
        final list = app.search(app.query, kind: kind);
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
              const SizedBox(height: 18),
              SegTabs(
                height: 50,
                items: [
                  (Icons.apps_rounded, '${t('all')} (${app.library.length})'),
                  (Icons.music_note_rounded, '${t('music')} (${app.audios.length})'),
                  (Icons.movie_outlined, '${t('video')} (${app.videos.length})'),
                ],
                selected: seg,
                onSelect: (i) => setState(() => seg = i),
              ),
              if (app.scanning) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator(minHeight: 2)),
              const SizedBox(height: 10),
            ]),
          ),
          if (list.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: app.query.isNotEmpty ? Icons.search_off_rounded : Icons.video_library_rounded,
                title: app.query.isNotEmpty ? t('no_results') : t('empty_library'),
                subtitle: app.query.isNotEmpty ? null : t('empty_library_sub'),
                actions: app.query.isNotEmpty ? [] : [GreenButton(label: t('add_folder'), icon: Icons.create_new_folder_rounded, onTap: app.addFolder)],
              ),
            )
          else if (wide)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 30),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 250, mainAxisSpacing: 18, crossAxisSpacing: 16, childAspectRatio: .95),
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
        RoundIcon(icon: Icons.delete_sweep_rounded, tooltip: t('clear_history'), onTap: () {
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
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 220, mainAxisSpacing: 16, crossAxisSpacing: 14, childAspectRatio: .82),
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
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(shape: BoxShape.circle, gradient: gGreen),
                  child: ClipOval(child: art),
                )
              : GlowBorder(radius: 18, width: 1.2, glow: false, child: art),
        ),
        const SizedBox(height: 8),
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: round ? TextAlign.center : TextAlign.start, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        Text(subtitle, maxLines: 1, style: tsMuted.copyWith(fontSize: 12.5)),
      ]),
    );
  }
}

// =================================================================== albums / artists / folders
class _GroupGrid extends StatelessWidget {
  const _GroupGrid({required this.title, required this.groups, required this.countKey, required this.icon, required this.empty, this.round = false});
  final String title;
  final Map<String, List<MediaItem>> Function() groups;
  final String countKey;
  final IconData icon;
  final Widget empty;
  final bool round;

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
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisSpacing: 16, crossAxisSpacing: 14, childAspectRatio: .8),
                  itemCount: keys.length,
                  itemBuilder: (context, i) {
                    final k = keys[i];
                    final items = g[k]!;
                    final label = baseName(k);
                    return CollectionCard(
                      title: label,
                      subtitle: tf('n_tracks', [items.length]),
                      round: round,
                      art: items.any((m) => m.meta?.cover != null)
                          ? MediaArt(items.firstWhere((m) => m.meta?.cover != null))
                          : (items.first.isVideo ? MediaArt(items.first) : GradientArt(seed: k, icon: icon)),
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

class _PeopleGrid extends StatelessWidget {
  const _PeopleGrid({required this.title, required this.groups, required this.icon, required this.empty});
  final String title;
  final Map<String, List<MediaItem>> Function() groups;
  final IconData icon;
  final Widget empty;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final g = groups();
        final keys = g.keys.toList()..sort((a, b) => g[b]!.length.compareTo(g[a]!.length));
        return SubPage(
          title: title,
          subtitle: tf('n_artists', [keys.length]),
          child: keys.isEmpty
              ? empty
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 160, mainAxisSpacing: 18, crossAxisSpacing: 12, childAspectRatio: .74),
                  itemCount: keys.length,
                  itemBuilder: (context, i) {
                    final k = keys[i];
                    return InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PersonPage(name: k, icon: icon, items: () => groups()[k] ?? []))),
                      child: LayoutBuilder(
                        builder: (context, c) => Column(children: [
                          PersonAvatar(name: k, size: c.maxWidth, icon: icon),
                          const SizedBox(height: 8),
                          Text(k, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: C.text)),
                          Text(tf('n_tracks', [g[k]!.length]), style: tsMuted.copyWith(fontSize: 12.5)),
                        ]),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

/// A singer / sheikh page: big photo header + their tracks.
class PersonPage extends StatelessWidget {
  const PersonPage({super.key, required this.name, required this.items, required this.icon});
  final String name;
  final IconData icon;
  final List<MediaItem> Function() items;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final list = items();
        return SubPage(
          title: name,
          subtitle: tf('n_tracks', [list.length]),
          actions: [
            if (list.isNotEmpty) RoundIcon(icon: Icons.shuffle_rounded, tooltip: t('shuffle'), onTap: () => playFrom(context, [...list]..shuffle(), 0)),
            if (list.isNotEmpty) RoundIcon(icon: Icons.play_arrow_rounded, active: true, tooltip: t('play_all'), onTap: () => playFrom(context, list, 0)),
          ],
          child: ListView(padding: const EdgeInsets.fromLTRB(12, 6, 12, 40), children: [
            Center(child: PersonAvatar(name: name, size: 150, icon: icon)),
            const SizedBox(height: 16),
            for (var i = 0; i < list.length; i++)
              MediaTile(item: list[i], current: app.current?.path == list[i].path, onTap: () => playFrom(context, list, i)),
          ]),
        );
      },
    );
  }
}

class ArtistsPage extends StatelessWidget {
  const ArtistsPage({super.key});
  @override
  Widget build(BuildContext context) => _PeopleGrid(
        title: t('artists'),
        groups: () => app.artists,
        icon: Icons.mic_external_on_rounded,
        empty: EmptyState(icon: Icons.person_rounded, title: t('no_artists'), subtitle: t('no_albums_sub')),
      );
}

class SheikhsPage extends StatelessWidget {
  const SheikhsPage({super.key});
  @override
  Widget build(BuildContext context) => _PeopleGrid(
        title: t('sheikhs'),
        groups: () => app.sheikhs,
        icon: Icons.menu_book_rounded,
        empty: EmptyState(icon: Icons.menu_book_rounded, title: t('no_sheikhs'), subtitle: t('no_sheikhs_sub')),
      );
}

// =================================================================== folders
class FoldersPage extends StatelessWidget {
  const FoldersPage({super.key, this.dir});
  final String? dir;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final List<(String, int)> subs;
        final List<MediaItem> files;
        if (dir == null) {
          subs = [for (final r in app.folderRoots) (r, app.allUnder(r).length)];
          files = const [];
        } else {
          final c = app.folderContents(dir!);
          subs = c.$1;
          files = c.$2;
        }
        final all = dir == null ? app.sorted : app.allUnder(dir!);
        return SubPage(
          title: dir == null ? t('folders') : baseName(dir!),
          subtitle: dir == null ? tf('n_folders', [subs.length]) : '${tf('n_folders', [subs.length])}  •  ${tf('n_tracks', [files.length])}',
          actions: [
            if (dir == null) RoundIcon(icon: Icons.create_new_folder_rounded, tooltip: t('add_folder'), onTap: app.addFolder),
            if (all.isNotEmpty) RoundIcon(icon: Icons.play_arrow_rounded, active: true, tooltip: t('play_folder'), onTap: () => playFrom(context, all, 0)),
          ],
          child: subs.isEmpty && files.isEmpty
              ? EmptyState(icon: Icons.folder_off_rounded, title: t('empty_library'), actions: [GreenButton(label: t('add_folder'), icon: Icons.create_new_folder_rounded, onTap: app.addFolder)])
              : ListView(padding: const EdgeInsets.fromLTRB(12, 4, 12, 40), children: [
                  if (dir != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                      child: Text(dir!, textDirection: TextDirection.ltr, maxLines: 2, overflow: TextOverflow.ellipsis, style: tsMuted.copyWith(fontSize: 12)),
                    ),
                  for (final (d, n) in subs)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Material(
                        color: C.surface,
                        borderRadius: BorderRadius.circular(16),
                        child: ListTile(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          leading: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(color: C.mint, borderRadius: BorderRadius.circular(14)),
                            child: const Icon(Icons.folder_rounded, color: C.green, size: 28),
                          ),
                          title: Text(baseName(d), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: C.text)),
                          subtitle: Text(tf('n_tracks', [n]), style: tsMuted),
                          trailing: const Icon(Icons.chevron_right_rounded, color: C.muted),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FoldersPage(dir: d))),
                        ),
                      ),
                    ),
                  if (files.isNotEmpty && subs.isNotEmpty) const SizedBox(height: 10),
                  for (var i = 0; i < files.length; i++)
                    MediaTile(item: files[i], current: app.current?.path == files[i].path, onTap: () => playFrom(context, files, i)),
                ]),
        );
      },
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
                          itemBuilder: (context, i) => MediaTile(item: list[i], current: app.current?.path == list[i].path, onTap: () => playFrom(context, list, i)),
                        ),
            ),
          ]),
        );
      },
    );
  }
}
