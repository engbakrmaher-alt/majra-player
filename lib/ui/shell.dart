import 'dart:io';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart' show PlaylistMode;
import 'package:window_manager/window_manager.dart';

import '../state.dart';
import '../theme.dart';
import 'equalizer.dart';
import 'pages.dart';
import 'player.dart';
import 'widgets.dart';

void openPlayer(BuildContext context) {
  Navigator.of(context).push(PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 380),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, a, __) => const PlayerScreen(),
    transitionsBuilder: (_, a, __, child) => FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, .06), end: Offset.zero)
            .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
        child: child,
      ),
    ),
  ));
}

void openEqualizer(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EqualizerScreen()));
}

/// Play a list starting at [i]; videos (and audio on phones) open the player screen.
void playFrom(BuildContext context, List<MediaItem> list, int i) {
  app.playItems(list, i);
  if (list[i].isVideo || !isWide(context)) openPlayer(context);
}

class Shell extends StatelessWidget {
  const Shell({super.key});

  Widget _page(int tab, bool wide) {
    switch (tab) {
      case 1:
        return const LibraryPage();
      case 2:
        return const QueuePage();
      case 3:
        return const FavoritesPage();
      case 4:
        return const HistoryPage();
      case 5:
        return const SettingsPage();
      case 6:
        return wide ? const SettingsPage() : const MorePage();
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
          duration: const Duration(milliseconds: 250),
          child: KeyedSubtree(key: ValueKey(tab), child: _page(tab, wide)),
        );
        if (wide) {
          return Scaffold(
            backgroundColor: C.bg,
            body: SpaceBackground(
              child: Column(
                children: [
                  const TitleBar(),
                  Expanded(
                    child: Row(
                      children: [
                        Sidebar(tab: tab),
                        Expanded(child: page),
                      ],
                    ),
                  ),
                  const DesktopNowBar(),
                ],
              ),
            ),
          );
        }
        return Scaffold(
          backgroundColor: C.bg,
          body: SpaceBackground(child: SafeArea(bottom: false, child: page)),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [const MiniPlayer(), BottomNav(tab: tab)],
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------------ desktop chrome
class TitleBar extends StatelessWidget {
  const TitleBar({super.key, this.search = true, this.onBack, this.title});
  final bool search;
  final VoidCallback? onBack;
  final String? title;

  Widget _drag(Widget child) => Platform.isWindows ? DragToMoveArea(child: child) : child;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        height: 58,
        child: Row(
          children: [
            const SizedBox(width: 12),
            if (onBack != null)
              IconButton(onPressed: onBack, icon: const Icon(Icons.arrow_back_rounded), tooltip: 'رجوع')
            else
              const SizedBox(width: 4),
            Expanded(
              flex: 3,
              child: _drag(SizedBox.expand(
                child: Row(children: [
                  if (title == null) const BrandTitle(size: 17),
                  if (title != null)
                    Flexible(
                      child: Directionality(
                        textDirection: TextDirection.rtl,
                        child: Text(title!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                    ),
                ]),
              )),
            ),
            if (search) const SizedBox(width: 360, child: SearchBox()),
            Expanded(flex: 2, child: _drag(const SizedBox.expand())),
            if (Platform.isWindows) const WindowButtons(),
          ],
        ),
      ),
    );
  }
}

class WindowButtons extends StatelessWidget {
  const WindowButtons({super.key});

  Widget _b(IconData i, VoidCallback f, {bool close = false}) => _WinBtn(icon: i, onTap: f, close: close);

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      _b(Icons.remove_rounded, () => windowManager.minimize()),
      _b(Icons.crop_square_rounded, () async {
        (await windowManager.isMaximized()) ? windowManager.unmaximize() : windowManager.maximize();
      }),
      _b(Icons.close_rounded, () => windowManager.close(), close: true),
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
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: 50,
          height: 58,
          color: hover ? (widget.close ? const Color(0xFFE11D48) : Colors.white10) : Colors.transparent,
          child: Icon(widget.icon, size: 18, color: C.text),
        ),
      ),
    );
  }
}

class SearchBox extends StatefulWidget {
  const SearchBox({super.key, this.autofocus = false});
  final bool autofocus;
  @override
  State<SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<SearchBox> {
  late final TextEditingController c = TextEditingController(text: app.query);

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: TextField(
        controller: c,
        autofocus: widget.autofocus,
        onChanged: (v) {
          app.setQuery(v);
          if (nav.value != 1) nav.value = 1;
        },
        style: const TextStyle(fontSize: 15),
        decoration: InputDecoration(
          isDense: true,
          hintText: 'ابحث في الميديا...',
          hintStyle: const TextStyle(color: C.muted),
          prefixIcon: const Icon(Icons.search_rounded, color: C.muted, size: 20),
          suffixIcon: c.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18, color: C.muted),
                  onPressed: () {
                    c.clear();
                    app.setQuery('');
                    setState(() {});
                  },
                ),
          filled: true,
          fillColor: C.surface.withValues(alpha: .75),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: C.line)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: C.line)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: C.violet, width: 1.4)),
        ),
      ),
    );
  }
}

class Sidebar extends StatelessWidget {
  const Sidebar({super.key, required this.tab});
  final int tab;

  @override
  Widget build(BuildContext context) {
    final items = [
      (0, Icons.home_rounded, 'الرئيسية'),
      (1, Icons.video_library_rounded, 'المكتبة'),
      (2, Icons.queue_music_rounded, 'قائمة التشغيل'),
      (3, Icons.favorite_rounded, 'المفضلة'),
      (4, Icons.history_rounded, 'السجل'),
      (-1, Icons.equalizer_rounded, 'الإكوالايزر'),
      (5, Icons.settings_rounded, 'الإعدادات'),
    ];
    return Container(
      width: 232,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
      child: Column(
        children: [
          for (final (id, icon, label) in items)
            _NavItem(
              icon: icon,
              label: label,
              selected: id == tab,
              onTap: () {
                if (id < 0) {
                  openEqualizer(context);
                } else {
                  nav.value = id;
                }
              },
            ),
          const Spacer(),
          Glass(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ضيف ميديا', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 4),
                const Text('فولدر أو ملفات من جهازك', style: tsMuted),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: GradientButton(label: 'فولدر', icon: Icons.create_new_folder_rounded, small: true, onTap: app.addFolder)),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(onPressed: app.pickAndPlay, icon: const Icon(Icons.file_open_rounded), tooltip: 'افتح ملفات'),
                ]),
              ],
            ),
          ),
        ],
      ),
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
          gradient: selected ? const LinearGradient(colors: [C.blue, C.violet]) : null,
          borderRadius: BorderRadius.circular(14),
          boxShadow: selected ? [BoxShadow(color: C.blue.withValues(alpha: .45), blurRadius: 18)] : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Icon(icon, size: 22, color: selected ? Colors.white : C.muted),
                const SizedBox(width: 14),
                Text(label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? Colors.white : C.text,
                    )),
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
          height: 92,
          decoration: BoxDecoration(
            color: C.surface.withValues(alpha: .85),
            border: const Border(top: BorderSide(color: C.line)),
          ),
          child: Column(
            children: [
              if (it != null) const SizedBox(height: 10, child: SeekBar(showTimes: false, height: 10)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    children: [
                      Expanded(
                        child: it == null
                            ? const Text('مفيش حاجة شغالة — اختار ملف من المكتبة', style: tsMuted)
                            : InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => openPlayer(context),
                                child: Row(children: [
                                  MediaThumb(it, width: it.isVideo ? 84 : 56, height: 56, radius: 12),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                        const SizedBox(height: 3),
                                        StreamBuilder<Duration>(
                                          stream: app.player.stream.position,
                                          builder: (_, s) => Text(
                                            '${fmtDur(s.data ?? Duration.zero)} / ${fmtDur(app.player.state.duration)}',
                                            style: tsTime,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ]),
                              ),
                      ),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(children: [
                          IconButton(
                            onPressed: app.toggleShuffle,
                            icon: Icon(Icons.shuffle_rounded, color: app.shuffle ? C.glow : C.text),
                            tooltip: 'عشوائي',
                          ),
                          IconButton(onPressed: app.previous, icon: const Icon(Icons.skip_previous_rounded, size: 30)),
                          const SizedBox(width: 6),
                          RingPlayButton(playing: app.playing, onTap: app.playPause, size: 54),
                          const SizedBox(width: 6),
                          IconButton(onPressed: app.next, icon: const Icon(Icons.skip_next_rounded, size: 30)),
                          IconButton(
                            onPressed: app.cycleMode,
                            icon: Icon(app.mode == PlaylistMode.single ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                                color: app.mode == PlaylistMode.none ? C.text : C.glow),
                            tooltip: 'تكرار',
                          ),
                        ]),
                      ),
                      Expanded(
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                onPressed: app.toggleMute,
                                icon: Icon(app.volume == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded),
                              ),
                              SizedBox(
                                width: 130,
                                child: Slider(value: app.volume.clamp(0, 100).toDouble(), max: 100, onChanged: app.setVolume),
                              ),
                              IconButton(onPressed: () => openEqualizer(context), icon: const Icon(Icons.equalizer_rounded), tooltip: 'الإكوالايزر'),
                              IconButton(
                                onPressed: it == null ? null : () => openPlayer(context),
                                icon: const Icon(Icons.open_in_full_rounded),
                                tooltip: 'شاشة التشغيل',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------------ mobile chrome
class BottomNav extends StatelessWidget {
  const BottomNav({super.key, required this.tab});
  final int tab;

  @override
  Widget build(BuildContext context) {
    final items = [
      (0, Icons.home_rounded, 'الرئيسية'),
      (1, Icons.video_library_rounded, 'المكتبة'),
      (2, Icons.queue_music_rounded, 'القائمة'),
      (6, Icons.more_horiz_rounded, 'المزيد'),
    ];
    final sel = tab >= 3 ? 6 : tab;
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0B0C26).withValues(alpha: .97),
        border: const Border(top: BorderSide(color: C.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              for (final (id, icon, label) in items)
                Expanded(
                  child: InkWell(
                    onTap: () => nav.value = id,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        id == sel
                            ? ShaderMask(
                                blendMode: BlendMode.srcIn,
                                shaderCallback: (r) => const LinearGradient(colors: [C.glow, C.blue, C.violet]).createShader(r),
                                child: Icon(icon, size: 27),
                              )
                            : Icon(icon, size: 25, color: C.muted),
                        const SizedBox(height: 4),
                        Text(label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: id == sel ? FontWeight.w700 : FontWeight.w500,
                              color: id == sel ? C.text : C.muted,
                            )),
                      ],
                    ),
                  ),
                ),
            ],
          ),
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
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
          child: GestureDetector(
            onTap: () => openPlayer(context),
            onVerticalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0) < -200) openPlayer(context);
            },
            child: Container(
              decoration: BoxDecoration(
                color: C.surface2.withValues(alpha: .96),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: C.line),
                boxShadow: [BoxShadow(color: C.violet.withValues(alpha: .25), blurRadius: 24)],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 4, 6),
                    child: Row(children: [
                      MediaThumb(it, width: it.isVideo ? 70 : 46, height: 46, radius: 10),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                            const SizedBox(height: 2),
                            Text(it.isVideo ? 'فيديو • ${it.ext}' : 'صوت • ${it.ext}', style: tsMuted.copyWith(fontSize: 12)),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: app.playPause,
                        icon: Icon(app.playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 30),
                      ),
                      IconButton(onPressed: app.next, icon: const Icon(Icons.skip_next_rounded, size: 26)),
                    ]),
                  ),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: StreamBuilder<Duration>(
                      stream: app.player.stream.position,
                      builder: (_, s) {
                        final d = app.player.state.duration.inMilliseconds;
                        final v = d > 0 ? ((s.data?.inMilliseconds ?? 0) / d).clamp(0.0, 1.0) : 0.0;
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: v.toDouble(),
                            child: Container(height: 3, decoration: const BoxDecoration(gradient: gNeon)),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
