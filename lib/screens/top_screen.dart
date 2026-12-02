import 'package:flutter/material.dart';

import '../repository.dart';
import '../theme.dart';
import '../widgets/song_tile.dart';

/// Most viewed songs (same numbers as the website). Needs internet.
class TopScreen extends StatefulWidget {
  const TopScreen({super.key});

  @override
  State<TopScreen> createState() => _TopScreenState();
}

class _TopScreenState extends State<TopScreen> {
  @override
  Widget build(BuildContext context) {
    final repo = SongRepository.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Top Views'),
        actions: [IconButton(onPressed: () => repo.loadTop(force: true), icon: const Icon(Icons.refresh))],
      ),
      body: ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          if (repo.top == null && !repo.topLoading && repo.topError == null && repo.bundle != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) => repo.loadTop());
          }
          if (repo.top == null) {
            if (repo.topError != null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.wifi_off_rounded, size: 44, color: NcColors.violet),
                    const SizedBox(height: 10),
                    Text(repo.topError!, textAlign: TextAlign.center, style: const TextStyle(color: NcColors.muted)),
                    const SizedBox(height: 14),
                    FilledButton(onPressed: () => repo.loadTop(force: true), child: const Text('Try again')),
                  ]),
                ),
              );
            }
            return const Center(child: CircularProgressIndicator());
          }
          final list = repo.top!;
          return RefreshIndicator(
            onRefresh: () => repo.loadTop(force: true),
            child: ListView.separated(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: list.length,
              separatorBuilder: (_, __) => const ListDivider(),
              itemBuilder: (context, i) {
                final s = repo.song(list[i].id);
                if (s == null) return const SizedBox.shrink();
                return Container(
                  color: Colors.white,
                  child: SongTile(song: s, rank: i + 1, trailingText: '${_fmt(list[i].views)} views'),
                );
              },
            ),
          );
        },
      ),
    );
  }

  String _fmt(int n) {
    final s = n.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }
}
