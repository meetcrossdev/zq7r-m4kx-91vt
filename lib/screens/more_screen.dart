import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config.dart';
import '../diagnostics.dart';
import '../notifications.dart';
import '../player.dart';
import '../repository.dart';
import '../theme.dart';

/// Language, songs on this phone, text size, about.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = SongRepository.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          final b = repo.bundle;
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              _Card(
                title: 'Language',
                child: RadioGroup<String>(
                  groupValue: repo.lang,
                  onChanged: (v) {
                    if (v != null) repo.setLanguage(v);
                  },
                  child: Column(
                    children: [
                      for (final l in kLanguages)
                        RadioListTile<String>(
                          value: l,
                          title: Text(kLanguageNames[l] ?? l),
                          dense: true,
                        ),
                    ],
                  ),
                ),
              ),
              _Card(
                title: 'Songs',
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b == null ? 'Not downloaded yet.' : '${b.songs.length} songs with lyrics · ${b.mp3Count} have mp3',
                        style: const TextStyle(fontWeight: FontWeight.w600, color: NcColors.ink),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        repo.syncing
                            ? 'Checking the website for new songs…'
                            : repo.lastSync == null
                                ? 'Never updated.'
                                : 'Last checked: ${_when(repo.lastSync!)}',
                        style: const TextStyle(color: NcColors.muted),
                      ),
                      if (repo.error != null && !repo.syncing)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(repo.error!, style: const TextStyle(color: Colors.redAccent)),
                        ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: repo.syncing ? null : () => repo.sync(),
                        icon: const Icon(Icons.sync),
                        label: const Text('Check for new songs'),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'New, changed and removed songs on the website are updated here automatically whenever you are online.',
                        style: TextStyle(color: NcColors.muted, fontSize: 12.5, height: 1.35),
                      ),
                    ],
                  ),
                ),
              ),
              const _Card(title: 'Background music', child: _BackgroundMusic()),
              const _Card(title: 'Music without internet', child: _SavedMusic()),
              _Card(
                title: 'Lyrics shown',
                child: RadioGroup<String>(
                  groupValue: repo.lyricsMode,
                  onChanged: (v) {
                    if (v != null) repo.setLyricsMode(v);
                  },
                  child: Column(
                    children: [
                      for (final e in kLyricsModes.entries)
                        RadioListTile<String>(value: e.key, title: Text(e.value), dense: true),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Text(
                          'English = Nepali words in English letters. You can also change this with the अ / A button on a song.',
                          style: TextStyle(color: NcColors.muted, fontSize: 12.5, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _Card(
                title: 'Lyrics text size',
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.text_fields, size: 18, color: NcColors.muted),
                      Expanded(
                        child: Slider(
                          value: repo.textScale,
                          min: .7,
                          max: 1.8,
                          divisions: 11,
                          label: '${(repo.textScale * 100).round()}%',
                          onChanged: repo.setTextScale,
                        ),
                      ),
                      const Icon(Icons.text_fields, size: 28, color: NcColors.muted),
                    ],
                  ),
                ),
              ),
              _Card(
                title: 'About',
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Nepali Christian Songs - lyrics in Nepali and romanised Nepali, with mp3 and slides that follow the music. '
                        'The songs come from nepalichristiansongs.net, started by Tee Joo Tatt (Prakash) to bless the Nepali Christian community.',
                        style: TextStyle(color: NcColors.ink, height: 1.45),
                      ),
                      const SizedBox(height: 10),
                      Text('Test build #$kBuild', style: const TextStyle(color: NcColors.muted, fontSize: 12.5)),
                      const SizedBox(height: 8),
                      ListenableBuilder(
                        listenable: PlayerService.instance,
                        builder: (context, _) => SelectableText(
                        'Background player: ${Diagnostics.backgroundPlayer}'
                        '\nNotifications allowed: ${PlayerService.instance.backgroundAllowed ? 'yes' : 'no'}'
                        '\nNotification: ${Diagnostics.notificationState}'
                        '${Diagnostics.saveWhilePlaying == null ? '' : '\nSave while playing: ${Diagnostics.saveWhilePlaying}'}'
                        '${Diagnostics.playbackError == null ? '' : '\nPlayer error: ${Diagnostics.playbackError}'}',
                        style: const TextStyle(color: NcColors.muted, fontSize: 12, height: 1.4),
                      ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.bug_report_outlined),
                        label: const Text('Copy diagnostics'),
                        onPressed: () async {
                          final android = await Notifications.diagnostics();
                          final text = 'Test build #$kBuild\n'
                              'Background player: ${Diagnostics.backgroundPlayer}\n'
                              'Notification: ${Diagnostics.notificationState}\n'
                              'Player error: ${Diagnostics.playbackError ?? '-'}\n'
                              '$android';
                          await Clipboard.setData(ClipboardData(text: text));
                          if (!context.mounted) return;
                          await showDialog<void>(
                            context: context,
                            builder: (c) => AlertDialog(
                              title: const Text('Copied'),
                              content: SingleChildScrollView(
                                child: SelectableText(text, style: const TextStyle(fontSize: 11)),
                              ),
                              actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _when(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    return '${t.day}/${t.month}/${t.year}';
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: NcColors.ink)),
          ),
          child,
        ],
      ),
    );
  }
}

class _SavedMusic extends StatelessWidget {
  const _SavedMusic();

  @override
  Widget build(BuildContext context) {
    final ps = PlayerService.instance;
    return ListenableBuilder(
      listenable: ps,
      builder: (context, _) => FutureBuilder<(int, int)>(
        future: ps.savedInfo(),
        builder: (context, snap) {
          final (n, bytes) = snap.data ?? (0, 0);
          final mb = (bytes / (1024 * 1024)).toStringAsFixed(1);
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(n == 0 ? 'No songs yet.' : '$n songs · $mb MB',
                    style: const TextStyle(fontWeight: FontWeight.w600, color: NcColors.ink)),
                const SizedBox(height: 4),
                const Text(
                  'A song plays without internet after you play it once.',
                  style: TextStyle(color: NcColors.muted, fontSize: 12.5, height: 1.35),
                ),
                if (n > 0) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: const Text('Free up space?'),
                          content: Text('This removes the music of $n songs ($mb MB). '
                              'They will play again when you are online.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Remove')),
                          ],
                        ),
                      );
                      if (ok == true) await ps.clearSaved();
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Free up space'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BackgroundMusic extends StatelessWidget {
  const _BackgroundMusic();

  @override
  Widget build(BuildContext context) {
    final ps = PlayerService.instance;
    return ListenableBuilder(
      listenable: ps,
      builder: (context, _) {
        final on = ps.backgroundAllowed;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: Row(
            children: [
              Icon(on ? Icons.check_circle_rounded : Icons.notifications_off_outlined,
                  color: on ? const Color(0xFF2E9E5B) : NcColors.muted),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(on ? 'On' : 'Off', style: const TextStyle(fontWeight: FontWeight.w600, color: NcColors.ink)),
                    Text(
                      on
                          ? 'Music keeps playing when the phone is locked, with controls on the lock screen.'
                          : "Music won't play in the background unless you allow notifications.",
                      style: const TextStyle(color: NcColors.muted, fontSize: 12.5, height: 1.35),
                    ),
                  ],
                ),
              ),
              if (!on) ...[
                const SizedBox(width: 8),
                FilledButton(onPressed: ps.allowBackground, child: const Text('Allow')),
              ],
            ],
          ),
        );
      },
    );
  }
}
