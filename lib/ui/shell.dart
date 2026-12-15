import 'dart:io';

import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../i18n.dart';
import '../state.dart';
import '../theme.dart';
import 'discover.dart';
import 'equalizer.dart';
import 'home.dart';
import 'library.dart';
import 'player.dart';
import 'settings.dart';
import 'widgets.dart';

void openPlayer(BuildContext context) {
  Navigator.of(context).push(PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 380),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, a, __) => const PlayerScreen(),
    transitionsBuilder: (_, a, __, child) => FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, .08), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
        child: child,
      ),
    ),
  ));
}

void openEqualizer(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EqualizerScreen()));
void openSearch(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchPage()));
void openQueue(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const QueuePage()));

/// Play a list starting at [i]; videos (and everything on phones) open the player screen.
void playFrom(BuildContext context, List<MediaItem> list, int i) {
  if (list.isEmpty) return;
  app.playItems(list, i);
  if (list[i].isVideo || !isWide(context)) openPlayer(context);
}

class Shell extends StatelessWidget {
  const Shell({super.key});

  Widget _page(int tab) {
    switch (tab) {
      case 1:
        return const LibraryPage();
      case 2:
        return const DiscoverPage();
      case 3:
        return const SettingsPage();
      default:
        return const HomePage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return ValueListenableBuilder<int>(
      valueListenable: nav,
      builder: (context, tab, _) {
        final page = AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: KeyedSubtree(key: ValueKey(tab), child: _page(tab)),
        );
        if (wide) {
          return Scaffold(
            backgroundColor: C.bg,
            body: PageBackground(
              child: Column(children: [
                const DesktopTopBar(),
                Expanded(child: Row(children: [Sidebar(tab: tab), Expanded(child: page)])),
                const DesktopNowBar(),
              ]),
            ),
          );
        }
        return Scaffold(
          backgroundColor: C.bg,
          extendBody: true,
          body: tab == 0 ? page : PageBackground(child: SafeArea(bottom: false, child: page)),
          bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
            if (tab != 0) const MiniPlayer(),
            NovaNavBar(tab: tab),
          ]),
        );
      },
    );
  }
}

// =================================================================== mobile nav
class NovaNavBar extends StatelessWidget {
  const NovaNavBar({super.key, required this.tab});
  final int tab;

  @override
  Widget build(BuildContext context) {
    Widget item(int id, IconData icon, IconData iconSel, String label) {
      final sel = id == tab;
      return Expanded(
        flex: sel ? 13 : 10,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => nav.value = id,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
            decoration: sel
                ? BoxDecoration(
                    gradient: gOrange,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [BoxShadow(color: C.orange.withValues(alpha: .55), blurRadius: 18)],
                  )
                : const BoxDecoration(),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(sel ? iconSel : icon, size: 26, color: Colors.white),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, style: TextStyle(fontSize: 13, fontWeight: sel ? FontWeight.w700 : FontWeight.w500, color: Colors.white)),
              ),
            ]),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: SizedBox(
          height: 86,
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
            Container(
              height: 74,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF111A30).withValues(alpha: .94),
                borderRadius: BorderRadius.circular(40),
                border: Border.all(color: C.cyan.withValues(alpha: .25)),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: .5), blurRadius: 24, offset: const Offset(0, 8)),
                  BoxShadow(color: C.blue.withValues(alpha: .18), blurRadius: 20),
                ],
              ),
              child: Row(children: [
                item(0, Icons.home_outlined, Icons.home_rounded, t('home')),
                item(1, Icons.video_library_outlined, Icons.video_library_rounded, t('library')),
                const SizedBox(width: 86),
                item(2, Icons.explore_outlined, Icons.explore_rounded, t('discover')),
                item(3, Icons.settings_outlined, Icons.settings_rounded, t('settings')),
              ]),
            ),
            Positioned(
              top: 0,
              child: ListenableBuilder(
                listenable: app,
                builder: (context, _) => PlayRing(
                  playing: false,
                  filled: true,
                  size: 78,
                  onTap: () {
                    if (app.current == null) {
                      app.resumeOrPlay();
                    }
                    openPlayer(context);
                  },
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final it = app.current;
        if (it == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
          child: GestureDetector(
            onTap: () => openPlayer(context),
            child: Container(
              decoration: BoxDecoration(
                color: C.surface2.withValues(alpha: .97),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: C.orange.withValues(alpha: .35)),
                boxShadow: [BoxShadow(color: C.orange.withValues(alpha: .2), blurRadius: 20)],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 4, 6),
                  child: Row(children: [
                    MediaThumb(it, width: it.isVideo ? 70 : 46, height: 46, radius: 12),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                        Text(it.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: tsMuted.copyWith(fontSize: 12)),
                      ]),
                    ),
                    IconButton(onPressed: app.playPause, icon: Icon(app.playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 30)),
                    IconButton(onPressed: app.next, icon: const Icon(Icons.skip_next_rounded, size: 26)),
                  ]),
                ),
                const SizedBox(height: 4, child: SeekBar(showTimes: false, height: 4)),
              ]),
            ),
          ),
        );
      },
    );
  }
}

// =================================================================== desktop chrome
class DesktopTopBar extends StatelessWidget {
  const DesktopTopBar({super.key, this.onBack, this.title});
  final VoidCallback? onBack;
  final String? title;

  Widget _drag(Widget child) => Platform.isWindows ? DragToMoveArea(child: child) : child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => SizedBox(
        height: 66,
        child: Row(children: [
          const SizedBox(width: 14),
          if (onBack != null) IconButton(onPressed: onBack, icon: const BackButtonIcon()),
          if (title == null)
            SizedBox(
              width: 236,
              child: _drag(const SizedBox.expand(
                child: Align(alignment: AlignmentDirectional.centerStart, child: FittedBox(fit: BoxFit.scaleDown, child: BrandHeader(compact: true))),
              )),
            )
          else
            Expanded(
              child: _drag(SizedBox.expand(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(title!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                ),
              )),
            ),
          if (onBack == null) ...[
            Flexible(
              child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: GestureDetector(
                onTap: () => openSearch(context),
                child: AbsorbPointer(child: SearchField(hint: t('search_media'), onChanged: (_) {})),
              ),
            )),
            const SizedBox(width: 8),
            const HeaderActions(),
          ],
          Expanded(child: _drag(const SizedBox.expand())),
          if (Platform.isWindows) const Directionality(textDirection: TextDirection.ltr, child: WindowButtons()),
        ]),
      ),
    );
  }
}

class WindowButtons extends StatelessWidget {
  const WindowButtons({super.key});
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      _WinBtn(icon: Icons.remove_rounded, onTap: () => windowManager.minimize()),
      _WinBtn(
        icon: Icons.crop_square_rounded,
        onTap: () async {
          (await windowManager.isMaximized()) ? windowManager.unmaximize() : windowManager.maximize();
        },
      ),
      _WinBtn(icon: Icons.close_rounded, onTap: () => windowManager.close(), close: true),
    ]);
  }
}

class _WinBtn extends StatefulWidget {
  const _WinBtn({required this.icon, required this.onTap, this.close = false});
  final IconData icon;
  final VoidCallback onTap;
  final bool close;
  @override
  State<_WinBtn> createState() => _WinBtnState();
}

class _WinBtnState extends State<_WinBtn> {
  bool hover = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
        onEnter: (_) => setState(() => hover = true),
        onExit: (_) => setState(() => hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            width: 50,
            height: 66,
            color: hover ? (widget.close ? const Color(0xFFE11D48) : Colors.white10) : Colors.transparent,
            child: Icon(widget.icon, size: 18, color: C.text),
          ),
        ),
      );
}

class Sidebar extends StatelessWidget {
  const Sidebar({super.key, required this.tab});
  final int tab;

  @override
  Widget build(BuildContext context) {
    final items = [
      (0, Icons.home_rounded, t('home')),
      (1, Icons.video_library_rounded, t('library')),
      (2, Icons.explore_rounded, t('discover')),
      (3, Icons.settings_rounded, t('settings')),
    ];
    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    final extra = [
      (Icons.favorite_rounded, t('favorites'), () => push(const FavoritesPage())),
      (Icons.library_music_rounded, t('playlists'), () => push(const PlaylistsPage())),
      (Icons.history_rounded, t('history'), () => push(const HistoryPage())),
      (Icons.equalizer_rounded, t('equalizer'), () => openEqualizer(context)),
    ];
    return Container(
      width: 250,
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
      child: Column(children: [
        for (final (id, icon, label) in items) _NavItem(icon: icon, label: label, selected: id == tab, onTap: () => nav.value = id),
        const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider()),
        for (final (icon, label, onTap) in extra) _NavItem(icon: icon, label: label, selected: false, onTap: onTap),
        const Spacer(),
        Glass(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('add_folder'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: OrangeButton(label: t('add_folder'), icon: Icons.create_new_folder_rounded, small: true, onTap: app.addFolder)),
              const SizedBox(width: 8),
              IconButton.filledTonal(onPressed: app.pickAndPlay, icon: const Icon(Icons.file_open_rounded), tooltip: t('open_files')),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          gradient: selected ? gOrange : null,
          borderRadius: BorderRadius.circular(16),
          boxShadow: selected ? [BoxShadow(color: C.orange.withValues(alpha: .45), blurRadius: 18)] : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Icon(icon, size: 22, color: selected ? Colors.white : C.muted),
                const SizedBox(width: 14),
                Expanded(child: Text(label, style: TextStyle(fontSize: 15, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? Colors.white : C.text))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class DesktopNowBar extends StatelessWidget {
  const DesktopNowBar({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final it = app.current;
        return Container(
          height: 96,
          decoration: BoxDecoration(
            color: const Color(0xFF0F1729).withValues(alpha: .96),
            border: Border(top: BorderSide(color: C.orange.withValues(alpha: .25))),
          ),
          child: Column(children: [
            if (it != null) const SizedBox(height: 10, child: SeekBar(showTimes: false, height: 10)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(children: [
                  Expanded(
                    child: it == null
                        ? Text(t('nothing_playing'), style: tsMuted)
                        : InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => openPlayer(context),
                            child: Row(children: [
                              MediaThumb(it, width: it.isVideo ? 88 : 58, height: 58, radius: 12),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                  const SizedBox(height: 3),
                                  StreamBuilder<Duration>(
                                    stream: app.player.stream.position,
                                    builder: (_, s) => Text(
                                      it.isLive ? t('live') : '${fmtDur(s.data ?? Duration.zero)} / ${fmtDur(app.player.state.duration)}',
                                      style: tsTime.copyWith(color: C.muted),
                                    ),
                                  ),
                                ]),
                              ),
                            ]),
                          ),
                  ),
                  const SizedBox(width: 380, child: TransportControls(ring: 58)),
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        IconButton(onPressed: app.toggleMute, icon: Icon(app.volume == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded)),
                        SizedBox(width: 130, child: Slider(value: app.volume.clamp(0, 100).toDouble(), max: 100, onChanged: app.setVolume)),
                        IconButton(onPressed: () => openEqualizer(context), icon: const Icon(Icons.tune_rounded), tooltip: t('equalizer')),
                        IconButton(onPressed: () => openQueue(context), icon: const Icon(Icons.playlist_play_rounded), tooltip: t('queue')),
                        IconButton(onPressed: it == null ? null : () => openPlayer(context), icon: const Icon(Icons.open_in_full_rounded)),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        );
      },
    );
  }
}

// =================================================================== queue
class QueueList extends StatelessWidget {
  const QueueList({super.key, this.padding = const EdgeInsets.only(bottom: 24)});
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
            title: t('queue_empty'),
            actions: [OrangeButton(label: t('open_files'), icon: Icons.file_open_rounded, onTap: app.pickAndPlay)],
          );
        }
        return ReorderableListView.builder(
          padding: padding,
          buildDefaultDragHandles: false,
          itemCount: q.length,
          onReorder: (a, b) => app.player.move(a, b),
          itemBuilder: (context, i) {
            final it = q[i];
            return Dismissible(
              key: ValueKey('q$i${it.path}'),
              direction: DismissDirection.horizontal,
              onDismissed: (_) => app.player.remove(i),
              background: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(color: C.red.withValues(alpha: .25), borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.delete_rounded, color: C.red),
              ),
              child: MediaTile(
                item: it,
                current: i == app.index,
                onTap: () => app.player.jump(i),
                trailing: ReorderableDragStartListener(
                  index: i,
                  child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_indicator_rounded, color: C.muted)),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class QueuePage extends StatelessWidget {
  const QueuePage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => SubPage(
        title: t('queue'),
        subtitle: tf('n_items', [app.queue.length]),
        actions: [
          RoundIcon(icon: Icons.shuffle_rounded, active: app.shuffle, onTap: app.toggleShuffle, tooltip: t('shuffle')),
          if (app.queue.isNotEmpty) RoundIcon(icon: Icons.delete_sweep_rounded, onTap: app.clearQueue, tooltip: t('clear_queue')),
        ],
        child: const QueueList(padding: EdgeInsets.fromLTRB(10, 4, 10, 30)),
      ),
    );
  }
}
