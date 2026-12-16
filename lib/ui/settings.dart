import 'package:flutter/material.dart';

import '../i18n.dart';
import '../state.dart';
import '../theme.dart';
import 'home.dart' show Avatar;
import 'library.dart' show pagePad, PageTitle, HistoryPage;
import 'shell.dart';
import 'widgets.dart';

void profileSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: SafeArea(
        child: ListenableBuilder(
          listenable: app,
          builder: (ctx, _) => Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Avatar(size: 84),
              const SizedBox(height: 12),
              Text(app.userName.isEmpty ? t('guest') : app.userName, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
              const SizedBox(height: 18),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _stat(app.library.length, t('library')),
                _stat(app.favorites.length, t('favorites')),
                _stat(app.playlists.length, t('playlists')),
                _stat(app.validHistory.length, t('history')),
              ]),
              const SizedBox(height: 18),
              Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
                GreenButton(label: t('change_photo'), icon: Icons.photo_camera_rounded, small: true, onTap: app.pickAvatar),
                if (app.avatarPath != null) GhostButton(label: t('remove_photo'), icon: Icons.delete_outline_rounded, onTap: app.removeAvatar),
                GreenButton(
                  label: t('your_name'),
                  icon: Icons.edit_rounded,
                  small: true,
                  onTap: () async {
                    final n = await inputDialog(ctx, title: t('your_name'), initial: app.userName);
                    if (n != null) app.setUserName(n);
                  },
                ),
                GhostButton(
                  label: t('settings'),
                  icon: Icons.settings_rounded,
                  onTap: () {
                    Navigator.pop(ctx);
                    nav.value = 3;
                  },
                ),
              ]),
            ]),
          ),
        ),
      ),
    ),
  );
}

Widget _stat(int n, String label) => Column(children: [
      Text('$n', style: brand(20)),
      const SizedBox(height: 2),
      Text(label, style: tsMuted.copyWith(fontSize: 12)),
    ]);

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => ListView(
        padding: pagePad(context),
        children: [
          PageTitle(t('settings')),
          Glass(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              const Avatar(size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(app.userName.isEmpty ? t('guest') : app.userName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  Text(t('profile'), style: tsMuted),
                ]),
              ),
              IconButton(onPressed: () => profileSheet(context), icon: const Icon(Icons.chevron_right_rounded)),
            ]),
          ),
          SectionHeader(t('language'), icon: Icons.translate_rounded),
          Row(children: [
            Expanded(child: _LangCard(label: 'العربية', sub: 'Arabic', selected: app.arabic, onTap: () => app.setArabic(true))),
            const SizedBox(width: 12),
            Expanded(child: _LangCard(label: 'English', sub: 'الإنجليزية', selected: !app.arabic, onTap: () => app.setArabic(false))),
          ]),
          SectionHeader(t('settings'), icon: Icons.tune_rounded),
          Glass(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [
              SwitchListTile(
                value: app.resume,
                onChanged: app.setResume,
                title: Text(t('resume'), style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(t('resume_sub'), style: tsMuted),
              ),
              const Divider(indent: 16, endIndent: 16),
              _tile(Icons.equalizer_rounded, t('equalizer'), () => openEqualizer(context), trailing: app.eqOn ? t('on') : t('off')),
              const Divider(indent: 16, endIndent: 16),
              _tile(Icons.notifications_rounded, t('notifications'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsPage())),
                  trailing: app.unread > 0 ? '${app.unread}' : null),
              const Divider(indent: 16, endIndent: 16),
              _tile(Icons.history_rounded, t('history'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HistoryPage()))),
              const Divider(indent: 16, endIndent: 16),
              _tile(Icons.link_rounded, t('open_url'), () => playLink(context)),
            ]),
          ),
          SectionHeader(t('library_folders'), icon: Icons.folder_rounded),
          Glass(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [
              for (final d in app.autoFolders)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.folder_special_rounded, color: C.muted),
                  title: Text(d, textDirection: TextDirection.ltr, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: Text(t('auto'), style: tsMuted),
                ),
              for (final d in app.folders)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.folder_rounded, color: C.green),
                  title: Text(d, textDirection: TextDirection.ltr, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: IconButton(icon: const Icon(Icons.close_rounded, size: 20), onPressed: () => app.removeFolder(d)),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(spacing: 10, runSpacing: 10, children: [
                  GreenButton(label: t('add_folder'), icon: Icons.create_new_folder_rounded, small: true, onTap: app.addFolder),
                  GhostButton(label: t('rescan'), icon: Icons.refresh_rounded, onTap: app.scan),
                ]),
              ),
            ]),
          ),
          SectionHeader(t('data'), icon: Icons.storage_rounded),
          Glass(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: ListTile(
              leading: const Icon(Icons.delete_sweep_rounded, color: C.red),
              title: Text(t('clear_history'), style: const TextStyle(fontWeight: FontWeight.w600)),
              onTap: () {
                app.clearHistory();
                toast(context, t('history_cleared'));
              },
            ),
          ),
          SectionHeader(t('about'), icon: Icons.info_outline_rounded),
          Glass(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Image.asset('assets/icon.png', width: 92, height: 92),
              const SizedBox(height: 10),
              Text('Majra Player', style: brand(22)),
              const SizedBox(height: 4),
              Text(t('tagline'), style: tsMuted),
              const SizedBox(height: 4),
              Text(tf('version', [appVersion]), style: tsMuted),
              const SizedBox(height: 10),
              Text(t('formats'), textAlign: TextAlign.center, style: tsMuted.copyWith(height: 1.6)),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _tile(IconData icon, String title, VoidCallback onTap, {String? trailing}) => ListTile(
        leading: Icon(icon, color: C.green),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (trailing != null) Text(trailing, style: const TextStyle(color: C.green, fontWeight: FontWeight.w700)),
          const Icon(Icons.chevron_right_rounded, color: C.muted),
        ]),
        onTap: onTap,
      );
}

class _LangCard extends StatelessWidget {
  const _LangCard({required this.label, required this.sub, required this.selected, required this.onTap});
  final String label, sub;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        gradient: selected ? gGreen : null,
        color: selected ? null : C.surface.withValues(alpha: .8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: selected ? Colors.transparent : C.line),
        boxShadow: selected ? [BoxShadow(color: C.green.withValues(alpha: .4), blurRadius: 16)] : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(children: [
              Text(label, style: TextStyle(fontFamily: 'Tajawal', fontSize: 18, fontWeight: FontWeight.w800, color: selected ? Colors.white : C.text)),
              Text(sub, style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: selected ? Colors.white70 : C.muted)),
            ]),
          ),
        ),
      ),
    );
  }
}

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  String _body(AppNote n) {
    switch (n.title) {
      case 'note_new_files':
        return tf('note_new_files_body', [n.body]);
      case 'note_new_episodes':
        return tf('note_new_episodes_body', [n.body]);
      default:
        return n.body;
    }
  }

  String _ago(int at) {
    final d = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(at));
    if (d.inMinutes < 60) return '${d.inMinutes.clamp(1, 59)}m';
    if (d.inHours < 24) return '${d.inHours}h';
    return '${d.inDays}d';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => SubPage(
        title: t('notifications'),
        actions: [if (app.unread > 0) RoundIcon(icon: Icons.done_all_rounded, tooltip: t('mark_read'), onTap: app.markNotesRead)],
        child: app.notes.isEmpty
            ? EmptyState(icon: Icons.notifications_none_rounded, title: t('no_notifications'))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 40),
                itemCount: app.notes.length,
                itemBuilder: (context, i) {
                  final n = app.notes[i];
                  final icon = switch (n.title) {
                    'note_new_files' => Icons.video_library_rounded,
                    'note_new_episodes' => Icons.podcasts_rounded,
                    'note_download_done' => Icons.download_done_rounded,
                    _ => Icons.notifications_rounded,
                  };
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Glass(
                      color: n.read ? null : C.surface2.withValues(alpha: .9),
                      border: n.read ? null : C.green.withValues(alpha: .4),
                      padding: const EdgeInsets.all(14),
                      child: Row(children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(shape: BoxShape.circle, gradient: n.read ? null : gGreen, color: n.read ? C.surface2 : null),
                          child: Icon(icon, color: n.read ? C.green : Colors.white, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(t(n.title), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                            const SizedBox(height: 2),
                            Text(_body(n), maxLines: 2, overflow: TextOverflow.ellipsis, style: tsMuted),
                          ]),
                        ),
                        Text(_ago(n.at), style: tsMuted.copyWith(fontSize: 12)),
                      ]),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
