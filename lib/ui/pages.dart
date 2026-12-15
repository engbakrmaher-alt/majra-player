import 'dart:async';

import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import 'shell.dart';
import 'widgets.dart';

EdgeInsets pagePad(BuildContext context) =>
    isWide(context) ? const EdgeInsets.fromLTRB(22, 4, 22, 24) : const EdgeInsets.fromLTRB(16, 6, 16, 24);

class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.actions = const [], this.subtitle});
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                if (subtitle != null) Text(subtitle!, style: tsMuted),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

class CircleAction extends StatelessWidget {
  const CircleAction({super.key, required this.icon, required this.onTap, this.tooltip, this.active = false});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 8),
      child: Material(
        color: active ? C.violet : C.surface.withValues(alpha: .8),
        shape: const CircleBorder(side: BorderSide(color: C.line)),
        child: IconButton(onPressed: onTap, icon: Icon(icon, size: 21), tooltip: tooltip),
      ),
    );
  }
}

// =================================================================== HOME
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final hist = app.validHistory;
        final recent = app.sorted.take(12).toList();
        final empty = app.library.isEmpty && hist.isEmpty;
        return ListView(
          padding: pagePad(context),
          children: [
            if (!wide)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  const BrandTitle(size: 19),
                  const Spacer(),
                  IconButton(onPressed: () => nav.value = 1, icon: const Icon(Icons.search_rounded, size: 26)),
                  IconButton(onPressed: () => nav.value = 5, icon: const Icon(Icons.settings_rounded, size: 25)),
                ]),
              ),
            HeroCarousel(history: hist, recent: recent),
            const SectionHeader('الأقسام'),
            const Categories(),
            if (hist.isNotEmpty) ...[
              SectionHeader('كمّل المشاهدة', onAll: () => nav.value = 4),
              SizedBox(
                height: wide ? 196 : 166,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: hist.length.clamp(0, 12),
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final e = hist[i];
                    final it = app.itemFor(e.path);
                    return ContinueCard(
                      item: it,
                      progress: e.progress,
                      width: wide ? 260 : 210,
                      onTap: () => playFrom(context, hist.map((h) => app.itemFor(h.path)).toList(), i),
                    );
                  },
                ),
              ),
            ],
            if (recent.isNotEmpty) ...[
              SectionHeader('أضيف حديثًا', onAll: () => nav.value = 1),
              SizedBox(
                height: wide ? 196 : 168,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: recent.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, i) => SquareCard(
                    item: recent[i],
                    size: wide ? 150 : 124,
                    onTap: () => playFrom(context, recent, i),
                  ),
                ),
              ),
            ],
            if (empty && !app.scanning)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Glass(
                  child: EmptyState(
                    icon: Icons.travel_explore_rounded,
                    title: 'مكتبتك لسه فاضية',
                    subtitle: 'ضيف فولدر فيه أفلام أو أغاني، أو افتح ملف مباشرة',
                    actions: [
                      GradientButton(label: 'ضيف فولدر', icon: Icons.create_new_folder_rounded, onTap: app.addFolder),
                      OutlinedButton.icon(
                        onPressed: app.pickAndPlay,
                        icon: const Icon(Icons.file_open_rounded),
                        label: const Text('افتح ملفات'),
                      ),
                    ],
                  ),
                ),
              ),
            if (app.scanning)
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  SizedBox(width: 10),
                  Text('بدوّر على الميديا في جهازك...', style: tsMuted),
                ]),
              ),
          ],
        );
      },
    );
  }
}

class HeroCarousel extends StatefulWidget {
  const HeroCarousel({super.key, required this.history, required this.recent});
  final List<HistoryEntry> history;
  final List<MediaItem> recent;
  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> {
  final pc = PageController();
  int page = 0;
  Timer? t;

  @override
  void initState() {
    super.initState();
    t = Timer.periodic(const Duration(seconds: 6), (_) {
      final n = _items().length;
      if (n > 1 && pc.hasClients) pc.animateToPage((page + 1) % n, duration: const Duration(milliseconds: 600), curve: Curves.easeOutCubic);
    });
  }

  @override
  void dispose() {
    t?.cancel();
    pc.dispose();
    super.dispose();
  }

  List<MediaItem> _items() {
    final out = <MediaItem>[];
    for (final e in widget.history) {
      if (out.length >= 4) break;
      out.add(app.itemFor(e.path));
    }
    for (final m in widget.recent.where((m) => m.isVideo)) {
      if (out.length >= 5) break;
      if (!out.any((o) => o.path == m.path)) out.add(m);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final items = _items();
    final h = wide ? 270.0 : 200.0;
    if (items.isEmpty) {
      return HeroCard(
        height: h,
        title: 'Majra Player',
        subtitle: 'شاهد • اسمع • عيش اللحظة',
        onPlay: app.pickAndPlay,
        playLabel: 'افتح ملف',
      );
    }
    return Column(
      children: [
        SizedBox(
          height: h,
          child: PageView.builder(
            controller: pc,
            itemCount: items.length,
            onPageChanged: (i) => setState(() => page = i),
            itemBuilder: (context, i) {
              final it = items[i];
              final dur = app.durations[it.path];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: HeroCard(
                  height: h,
                  item: it,
                  title: it.title,
                  subtitle: [
                    it.isVideo ? 'فيديو' : 'موسيقى',
                    it.ext,
                    if (dur != null) fmtDur(Duration(milliseconds: dur)),
                  ].join(' • '),
                  onPlay: () => playFrom(context, items, i),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < items.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == page ? 20 : 7,
                height: 7,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: i == page ? gPrimary : null,
                  color: i == page ? null : Colors.white24,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.height, required this.title, required this.subtitle, required this.onPlay, this.item, this.playLabel});
  final double height;
  final String title, subtitle;
  final VoidCallback onPlay;
  final MediaItem? item;
  final String? playLabel;

  @override
  Widget build(BuildContext context) {
    final it = item;
    final hasThumb = it != null && app.thumbs[it.path] != null;
    return GestureDetector(
      onTap: onPlay,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: C.line),
          boxShadow: [BoxShadow(color: C.violet.withValues(alpha: .25), blurRadius: 30, offset: const Offset(0, 10))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasThumb)
              MediaThumb(it!, radius: 0)
            else
              CustomPaint(painter: SpacePainter(planet: true, seed: it == null ? 3 : fnv(it.path) % 50)),
            if (!hasThumb)
              Align(
                alignment: const AlignmentDirectional(.75, -.25),
                child: Opacity(opacity: .9, child: Logo(size: height * .55)),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0x99070818), Color(0xF2070818)],
                  stops: [.25, .65, 1],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: height > 220 ? 30 : 23,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                              shadows: const [Shadow(color: Colors.black54, blurRadius: 12)],
                            )),
                        const SizedBox(height: 6),
                        Text(subtitle, style: const TextStyle(color: Color(0xFFD6D8F5), fontSize: 14)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (playLabel != null)
                    GradientButton(label: playLabel!, icon: Icons.play_arrow_rounded, onTap: onPlay)
                  else
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: .16),
                        border: Border.all(color: Colors.white38),
                      ),
                      child: const Icon(Icons.play_arrow_rounded, size: 36, color: Colors.white),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Categories extends StatelessWidget {
  const Categories({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final cats = [
      (Icons.movie_rounded, 'فيديوهات', '${app.videoCount}', () {
        app.filter = Kind.video;
        nav.value = 1;
      }),
      (Icons.music_note_rounded, 'موسيقى', '${app.audioCount}', () {
        app.filter = Kind.audio;
        nav.value = 1;
      }),
      (Icons.favorite_rounded, 'المفضلة', '${app.favorites.length}', () => nav.value = 3),
      (Icons.history_rounded, 'السجل', '${app.validHistory.length}', () => nav.value = 4),
      (Icons.folder_rounded, 'فولدرات', '${app.folders.length + app.autoFolders.length}', app.addFolder),
      (Icons.wifi_tethering_rounded, 'رابط مباشر', 'URL', () => openUrlDialog(context)),
    ];
    Widget tile(int i) {
      final (icon, label, count, onTap) = cats[i];
      final g = catGradients[i];
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: g),
          boxShadow: [BoxShadow(color: g.first.withValues(alpha: .45), blurRadius: 18, offset: const Offset(0, 6))],
          border: Border.all(color: Colors.white24),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: wide ? 40 : 32, color: Colors.white, shadows: const [Shadow(color: Colors.black26, blurRadius: 8)]),
                  const SizedBox(height: 8),
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Colors.white)),
                  Text(count, style: const TextStyle(fontSize: 12, color: Colors.white70)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (wide) {
      return SizedBox(
        height: 140,
        child: Row(children: [
          for (var i = 0; i < cats.length; i++) ...[
            if (i > 0) const SizedBox(width: 14),
            Expanded(child: tile(i)),
          ],
        ]),
      );
    }
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.05,
      children: [for (var i = 0; i < cats.length; i++) tile(i)],
    );
  }
}

class ContinueCard extends StatelessWidget {
  const ContinueCard({super.key, required this.item, required this.progress, required this.width, required this.onTap});
  final MediaItem item;
  final double progress;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MediaThumb(item, radius: 18, iconScale: .3),
                  Center(
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black38, border: Border.all(color: Colors.white54)),
                      child: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 8,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(value: progress, minHeight: 4, backgroundColor: Colors.white24, color: C.glow),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            Text('${(progress * 100).round()}% • ${item.ext}', style: tsMuted.copyWith(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class SquareCard extends StatelessWidget {
  const SquareCard({super.key, required this.item, required this.size, required this.onTap});
  final MediaItem item;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MediaThumb(item, width: size, height: size, radius: 18, iconScale: .32),
            const SizedBox(height: 8),
            Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
          ],
        ),
      ),
    );
  }
}

// =================================================================== LIBRARY
class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final list = app.filtered(kind: app.filter);
        return Padding(
          padding: pagePad(context).copyWith(bottom: 0),
          child: Column(
            children: [
              PageTitle('المكتبة', subtitle: '${app.library.length} ملف', actions: [
                CircleAction(icon: Icons.refresh_rounded, onTap: app.scan, tooltip: 'تحديث'),
                CircleAction(icon: Icons.create_new_folder_rounded, onTap: app.addFolder, tooltip: 'ضيف فولدر'),
                CircleAction(icon: Icons.add_rounded, onTap: app.pickAndPlay, tooltip: 'افتح ملفات'),
              ]),
              if (!wide) const Padding(padding: EdgeInsets.only(bottom: 12), child: SearchBox()),
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Pill(label: 'الكل (${app.library.length})', selected: app.filter == null, onTap: () => _setFilter(null)),
                    const SizedBox(width: 8),
                    Pill(label: 'فيديو (${app.videoCount})', selected: app.filter == Kind.video, onTap: () => _setFilter(Kind.video)),
                    const SizedBox(width: 8),
                    Pill(label: 'موسيقى (${app.audioCount})', selected: app.filter == Kind.audio, onTap: () => _setFilter(Kind.audio)),
                  ],
                ),
              ),
              if (app.scanning) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator(minHeight: 2)),
              const SizedBox(height: 8),
              Expanded(
                child: list.isEmpty
                    ? EmptyState(
                        icon: app.query.isNotEmpty ? Icons.search_off_rounded : Icons.video_library_rounded,
                        title: app.query.isNotEmpty ? 'مفيش نتايج لـ "${app.query}"' : 'مفيش ملفات هنا',
                        subtitle: app.query.isNotEmpty ? null : 'ضيف فولدر أو افتح ملفات من جهازك',
                        actions: app.query.isNotEmpty
                            ? []
                            : [GradientButton(label: 'ضيف فولدر', icon: Icons.create_new_folder_rounded, onTap: app.addFolder)],
                      )
                    : wide
                        ? GridView.builder(
                            padding: const EdgeInsets.only(bottom: 24, top: 4),
                            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 250,
                              mainAxisSpacing: 16,
                              crossAxisSpacing: 16,
                              childAspectRatio: 1.12,
                            ),
                            itemCount: list.length,
                            itemBuilder: (context, i) => GridCard(item: list[i], onTap: () => playFrom(context, list, i)),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.only(bottom: 24),
                            itemCount: list.length,
                            itemBuilder: (context, i) => MediaTile(
                              item: list[i],
                              current: app.current?.path == list[i].path,
                              onTap: () => playFrom(context, list, i),
                            ),
                          ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _setFilter(Kind? k) {
    app.filter = k;
    app.setQuery(app.query);
  }
}

class GridCard extends StatelessWidget {
  const GridCard({super.key, required this.item, required this.onTap});
  final MediaItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dur = app.durations[item.path];
    final cur = app.current?.path == item.path;
    return Material(
      color: cur ? C.surface2 : C.surface.withValues(alpha: .55),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MediaThumb(item, radius: 14, iconScale: .3),
                    if (dur != null)
                      PositionedDirectional(
                        end: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                          child: Text(fmtDur(Duration(milliseconds: dur)), style: tsTime.copyWith(color: Colors.white)),
                        ),
                      ),
                    if (cur) PositionedDirectional(start: 8, top: 8, child: EqBars(active: app.playing)),
                  ],
                ),
              ),
              Row(children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4, top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        Text('${item.ext} • ${item.folder}', maxLines: 1, overflow: TextOverflow.ellipsis, style: tsMuted.copyWith(fontSize: 12)),
                      ],
                    ),
                  ),
                ),
                ItemMenu(item: item),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

// =================================================================== QUEUE
class QueuePage extends StatefulWidget {
  const QueuePage({super.key});
  @override
  State<QueuePage> createState() => _QueuePageState();
}

class _QueuePageState extends State<QueuePage> {
  Kind? f;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final q = app.queue;
        final v = q.where((m) => m.isVideo).length;
        return Padding(
          padding: pagePad(context).copyWith(bottom: 0),
          child: Column(
            children: [
              PageTitle('قائمة التشغيل', subtitle: '${q.length} ملف', actions: [
                CircleAction(icon: Icons.shuffle_rounded, onTap: app.toggleShuffle, active: app.shuffle, tooltip: 'عشوائي'),
                CircleAction(icon: Icons.add_rounded, onTap: app.pickAndPlay, tooltip: 'ضيف ملفات'),
                if (q.isNotEmpty) CircleAction(icon: Icons.delete_sweep_rounded, onTap: app.clearQueue, tooltip: 'امسح القائمة'),
              ]),
              SizedBox(
                height: 42,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  Pill(label: 'الكل (${q.length})', selected: f == null, onTap: () => setState(() => f = null)),
                  const SizedBox(width: 8),
                  Pill(label: 'فيديو ($v)', selected: f == Kind.video, onTap: () => setState(() => f = Kind.video)),
                  const SizedBox(width: 8),
                  Pill(label: 'موسيقى (${q.length - v})', selected: f == Kind.audio, onTap: () => setState(() => f = Kind.audio)),
                ]),
              ),
              const SizedBox(height: 8),
              Expanded(child: QueueList(filter: f)),
            ],
          ),
        );
      },
    );
  }
}

class QueueList extends StatelessWidget {
  const QueueList({super.key, this.filter, this.padding = const EdgeInsets.only(bottom: 24)});
  final Kind? filter;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final q = app.queue;
        if (q.isEmpty) {
          return EmptyState(
            icon: Icons.queue_music_rounded,
            title: 'القائمة فاضية',
            subtitle: 'شغّل أي ملف من المكتبة وهيظهر هنا',
            actions: [GradientButton(label: 'افتح ملفات', icon: Icons.file_open_rounded, onTap: app.pickAndPlay)],
          );
        }
        final idx = [for (var i = 0; i < q.length; i++) if (filter == null || q[i].kind == filter) i];
        return ReorderableListView.builder(
          padding: padding,
          buildDefaultDragHandles: false,
          itemCount: idx.length,
          onReorder: (a, b) {
            if (filter != null) return;
            app.player.move(a, b);
          },
          itemBuilder: (context, i) {
            final qi = idx[i];
            final it = q[qi];
            return Dismissible(
              key: ValueKey('q$qi${it.path}'),
              direction: DismissDirection.horizontal,
              onDismissed: (_) => app.player.remove(qi),
              background: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(color: C.red.withValues(alpha: .25), borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.delete_rounded, color: C.red),
              ),
              child: MediaTile(
                item: it,
                current: qi == app.index,
                onTap: () => app.player.jump(qi),
                trailing: filter == null
                    ? ReorderableDragStartListener(
                        index: i,
                        child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_indicator_rounded, color: C.muted)),
                      )
                    : const SizedBox(width: 8),
              ),
            );
          },
        );
      },
    );
  }
}

// =================================================================== FAVORITES / HISTORY
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final list = app.favoriteItems;
        return Padding(
          padding: pagePad(context).copyWith(bottom: 0),
          child: Column(children: [
            PageTitle('المفضلة', subtitle: '${list.length} ملف', actions: [
              if (list.isNotEmpty) CircleAction(icon: Icons.play_arrow_rounded, onTap: () => playFrom(context, list, 0), tooltip: 'شغّل الكل'),
            ]),
            Expanded(
              child: list.isEmpty
                  ? const EmptyState(icon: Icons.favorite_rounded, title: 'مفيش مفضلة لسه', subtitle: 'دوس على القلب في شاشة التشغيل أو من قايمة الملف')
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: list.length,
                      itemBuilder: (context, i) => MediaTile(
                        item: list[i],
                        current: app.current?.path == list[i].path,
                        onTap: () => playFrom(context, list, i),
                      ),
                    ),
            ),
          ]),
        );
      },
    );
  }
}

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final h = app.validHistory;
        final items = h.map((e) => app.itemFor(e.path)).toList();
        return Padding(
          padding: pagePad(context).copyWith(bottom: 0),
          child: Column(children: [
            PageTitle('السجل', subtitle: 'آخر ${h.length} ملف اتشغّل', actions: [
              if (h.isNotEmpty) CircleAction(icon: Icons.delete_sweep_rounded, onTap: app.clearHistory, tooltip: 'امسح السجل'),
            ]),
            Expanded(
              child: h.isEmpty
                  ? const EmptyState(icon: Icons.history_rounded, title: 'السجل فاضي', subtitle: 'الملفات اللي هتشغلها هتظهر هنا، وتكمّل من مكان ما وقفت')
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: h.length,
                      itemBuilder: (context, i) => MediaTile(
                        item: items[i],
                        progress: h[i].progress,
                        current: app.current?.path == items[i].path,
                        onTap: () => playFrom(context, items, i),
                      ),
                    ),
            ),
          ]),
        );
      },
    );
  }
}

// =================================================================== SETTINGS / MORE
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        return ListView(
          padding: pagePad(context),
          children: [
            PageTitle('الإعدادات', actions: [if (!isWide(context)) CircleAction(icon: Icons.close_rounded, onTap: () => nav.value = 0)]),
            Glass(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(children: [
                SwitchListTile(
                  value: app.resume,
                  onChanged: app.setResume,
                  title: const Text('كمّل من آخر مكان وقفت عنده', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('لما تفتح فيلم اتفرجت على جزء منه', style: tsMuted),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.equalizer_rounded, color: C.glow),
                  title: const Text('الإكوالايزر والمؤثرات', style: TextStyle(fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () => openEqualizer(context),
                ),
              ]),
            ),
            const SectionHeader('فولدرات المكتبة'),
            Glass(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(children: [
                for (final d in app.autoFolders)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.folder_special_rounded, color: C.muted),
                    title: Text(d, textDirection: TextDirection.ltr, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: const Text('تلقائي', style: tsMuted),
                  ),
                for (final d in app.folders)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.folder_rounded, color: C.purple),
                    title: Text(d, textDirection: TextDirection.ltr, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: IconButton(icon: const Icon(Icons.close_rounded, size: 20), onPressed: () => app.removeFolder(d)),
                  ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    GradientButton(label: 'ضيف فولدر', icon: Icons.create_new_folder_rounded, small: true, onTap: app.addFolder),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(onPressed: app.scan, icon: const Icon(Icons.refresh_rounded), label: const Text('دوّر تاني')),
                  ]),
                ),
              ]),
            ),
            const SectionHeader('البيانات'),
            Glass(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: ListTile(
                leading: const Icon(Icons.delete_sweep_rounded, color: C.red),
                title: const Text('امسح سجل التشغيل', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  app.clearHistory();
                  toast(context, 'السجل اتمسح');
                },
              ),
            ),
            const SizedBox(height: 22),
            const AboutCard(),
          ],
        );
      },
    );
  }
}

class AboutCard extends StatelessWidget {
  const AboutCard({super.key});
  @override
  Widget build(BuildContext context) {
    return Glass(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        const Logo(size: 84),
        const SizedBox(height: 8),
        const BrandTitle(size: 20),
        const SizedBox(height: 6),
        const Text('الإصدار 1.1 • محرك mpv', style: tsMuted),
        const SizedBox(height: 10),
        Text(
          'بيشغّل MP4 • MKV • AVI • WMV • MOV • FLV • MP3 • FLAC • WAV • AAC • OGG وروابط البث',
          textAlign: TextAlign.center,
          style: tsMuted.copyWith(height: 1.6),
        ),
      ]),
    );
  }
}

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final entries = [
      (Icons.favorite_rounded, 'المفضلة', catGradients[2], () => nav.value = 3),
      (Icons.history_rounded, 'السجل', catGradients[3], () => nav.value = 4),
      (Icons.equalizer_rounded, 'الإكوالايزر', catGradients[1], () => openEqualizer(context)),
      (Icons.wifi_tethering_rounded, 'تشغيل رابط', catGradients[5], () => openUrlDialog(context)),
      (Icons.create_new_folder_rounded, 'ضيف فولدر', catGradients[4], app.addFolder),
      (Icons.settings_rounded, 'الإعدادات', catGradients[0], () => nav.value = 5),
    ];
    return ListView(
      padding: pagePad(context),
      children: [
        const PageTitle('المزيد'),
        Glass(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            for (final (icon, label, g, onTap) in entries)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), gradient: LinearGradient(colors: g)),
                  child: Icon(icon, color: Colors.white, size: 22),
                ),
                title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                trailing: const Icon(Icons.chevron_left_rounded, color: C.muted),
                onTap: onTap,
              ),
          ]),
        ),
        const SizedBox(height: 22),
        const AboutCard(),
      ],
    );
  }
}
