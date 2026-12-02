import 'package:flutter/material.dart';

import '../config.dart';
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
                title: 'Songs on this phone',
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
