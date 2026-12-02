import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../repository.dart';
import '../theme.dart';
import '../widgets/song_tile.dart';
import 'song_list_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onSearch});

  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final repo = SongRepository.instance;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightStatusBar,
      child: ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          return RefreshIndicator(
            onRefresh: () => repo.sync(),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _Header(onSearch: onSearch)),
                if (repo.loading || (repo.bundle == null && repo.error != null))
                  SliverFillRemaining(hasScrollBody: false, child: _FirstDownload(repo: repo))
                else ...[
                  SliverToBoxAdapter(child: _QuickFilters(repo: repo)),
                  _section(context, 'Latest Added', '${repo.latest.length} new songs', () {
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => SongListScreen.latest(title: 'Latest Added Songs')));
                  }),
                  SliverList.separated(
                    itemCount: math.min(repo.latest.length, 6),
                    separatorBuilder: (_, __) => const ListDivider(),
                    itemBuilder: (context, i) {
                      final (song, date) = repo.latest[i];
                      return _card(SongTile(song: song, trailingText: date), i, math.min(repo.latest.length, 6));
                    },
                  ),
                  if (repo.christmas.isNotEmpty) ...[
                    _section(context, 'Christmas Songs', '${repo.christmas.length} songs', () {
                      Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => SongListScreen(title: 'Christmas Songs', songs: repo.christmas)));
                    }),
                    SliverList.separated(
                      itemCount: math.min(repo.christmas.length, 4),
                      separatorBuilder: (_, __) => const ListDivider(),
                      itemBuilder: (context, i) =>
                          _card(SongTile(song: repo.christmas[i]), i, math.min(repo.christmas.length, 4)),
                    ),
                  ],
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  /// white rounded card look for a group of rows
  Widget _card(Widget child, int i, int n) {
    final top = i == 0, bottom = i == n - 1;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
            top: top ? const Radius.circular(18) : Radius.zero, bottom: bottom ? const Radius.circular(18) : Radius.zero),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  Widget _section(BuildContext context, String title, String sub, VoidCallback onAll) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 12, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: NcColors.ink)),
                  Text(sub, style: const TextStyle(fontSize: 12.5, color: NcColors.muted)),
                ],
              ),
            ),
            TextButton(onPressed: onAll, child: const Text('See all')),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onSearch});
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final repo = SongRepository.instance;
    final b = repo.bundle;
    return Container(
      decoration: const BoxDecoration(
        gradient: headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 16, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: .25)),
                ),
                child: const Icon(Icons.menu_book_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Nepali Christian Songs',
                        style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                    Text(
                      b == null ? 'नेपाली ख्रीष्टीय गीतहरू' : 'नेपाली ख्रीष्टीय गीतहरू · ${b.songs.length} songs · ${b.mp3Count} with mp3',
                      style: const TextStyle(color: NcColors.lavender, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              if (repo.syncing)
                const SizedBox(
                    width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: NcColors.lavender)),
            ],
          ),
          const SizedBox(height: 18),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onSearch,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(Icons.search, color: NcColors.violet),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text('Search songs, B011, C001, singer…',
                          style: TextStyle(color: NcColors.muted, fontSize: 15)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickFilters extends StatelessWidget {
  const _QuickFilters({required this.repo});
  final SongRepository repo;

  @override
  Widget build(BuildContext context) {
    void open(String title, String letter, {bool mp3 = false}) {
      final list = repo.songs.where((s) => mp3 ? s.mp3 : (letter.isEmpty || s.kindLetter == letter)).toList();
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => SongListScreen(title: title, songs: list)));
    }

    Widget tile(String label, String sub, IconData icon, VoidCallback onTap) => Expanded(
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                child: Column(
                  children: [
                    Icon(icon, color: NcColors.violet),
                    const SizedBox(height: 6),
                    Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: NcColors.ink)),
                    Text(sub, style: const TextStyle(fontSize: 11, color: NcColors.muted)),
                  ],
                ),
              ),
            ),
          ),
        );

    int count(String l) => repo.songs.where((s) => s.kindLetter == l).length;
    final mp3 = repo.songs.where((s) => s.mp3).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
      child: Column(
        children: [
          Row(children: [
            tile('Bhajan', '${count('B')} · B', Icons.menu_book_outlined, () => open('Bhajan', 'B')),
            const SizedBox(width: 8),
            tile('Chorus', '${count('C')} · C', Icons.library_music_outlined, () => open('Chorus', 'C')),
            const SizedBox(width: 8),
            tile('Kids', '${count('K')} · K', Icons.child_care_outlined, () => open("Kids' songs", 'K')),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            tile('With mp3', '$mp3 songs', Icons.music_note_outlined, () => open('Songs with mp3', '', mp3: true)),
            const SizedBox(width: 8),
            tile('All songs', '${repo.songs.length}', Icons.list_alt_rounded, () => open('All songs', '')),
          ]),
        ],
      ),
    );
  }
}

class _FirstDownload extends StatelessWidget {
  const _FirstDownload({required this.repo});
  final SongRepository repo;

  @override
  Widget build(BuildContext context) {
    final failed = repo.error != null && !repo.syncing;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(failed ? Icons.wifi_off_rounded : Icons.cloud_download_outlined, size: 48, color: NcColors.violet),
          const SizedBox(height: 14),
          Text(failed ? 'Could not download the songs' : 'Getting the songs ready…',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: NcColors.ink)),
          const SizedBox(height: 6),
          Text(
            failed
                ? '${repo.error}\nThe first time, the app needs internet once to save all lyrics on your phone (about 1 MB).'
                : 'All lyrics are saved on your phone once (about 1 MB), so you can read them without internet.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: NcColors.muted, height: 1.4),
          ),
          const SizedBox(height: 18),
          if (failed)
            FilledButton.icon(onPressed: () => repo.sync(), icon: const Icon(Icons.refresh), label: const Text('Try again'))
          else
            const CircularProgressIndicator(),
        ],
      ),
    );
  }
}
