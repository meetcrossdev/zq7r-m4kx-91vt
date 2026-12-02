import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';
import '../widgets/song_tile.dart';

/// Search song names or inside the lyrics - all on the phone, works offline.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  bool _inLyrics = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = SongRepository.instance;
    final q = _ctrl.text;
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          final titles = _inLyrics ? const <Song>[] : repo.searchTitles(q);
          final hits = _inLyrics ? repo.searchLyrics(q) : const <LyricsHit>[];
          final count = _inLyrics ? hits.length : titles.length;
          return Column(
            children: [
              Container(
                color: NcColors.indigo,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                child: Column(
                  children: [
                    TextField(
                      controller: _ctrl,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: _inLyrics ? 'Words from the song… (prem garchu / प्रेम)' : 'Title, B011, C001, singer, mp3…',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: q.isEmpty
                            ? null
                            : IconButton(icon: const Icon(Icons.close), onPressed: () => setState(_ctrl.clear)),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Song names'), icon: Icon(Icons.title)),
                        ButtonSegment(value: true, label: Text('Inside lyrics'), icon: Icon(Icons.lyrics_outlined)),
                      ],
                      selected: {_inLyrics},
                      onSelectionChanged: (v) => setState(() => _inLyrics = v.first),
                      style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.resolveWith(
                            (s) => s.contains(WidgetState.selected) ? Colors.white : Colors.white.withValues(alpha: .12)),
                        foregroundColor: WidgetStateProperty.resolveWith(
                            (s) => s.contains(WidgetState.selected) ? NcColors.violet : Colors.white),
                        side: WidgetStatePropertyAll(BorderSide(color: Colors.white.withValues(alpha: .3))),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: q.trim().isEmpty
                    ? const _Tips()
                    : count == 0
                        ? const Center(child: Text('No songs found.', style: TextStyle(color: NcColors.muted)))
                        : ListView.separated(
                            padding: const EdgeInsets.only(bottom: 24),
                            itemCount: count,
                            separatorBuilder: (_, __) => const ListDivider(),
                            itemBuilder: (context, i) => Container(
                              color: Colors.white,
                              child: _inLyrics
                                  ? SongTile(song: hits[i].song, extra: hits[i].snippet)
                                  : SongTile(song: titles[i]),
                            ),
                          ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Tips extends StatelessWidget {
  const _Tips();

  @override
  Widget build(BuildContext context) {
    const tips = [
      ('B011', 'Bhajan 11 (Khristiya Bhajan)'),
      ('C001', 'Chorus 1'),
      ('K011', "Kids' song 11"),
      ('mp3', 'only songs with music'),
      ('dewan', 'songs by a singer, e.g. Adrian Dewan'),
    ];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Search tips', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: NcColors.ink)),
        const SizedBox(height: 10),
        for (final t in tips)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: NcColors.violetSoft, borderRadius: BorderRadius.circular(7)),
                child: Text(t.$1, style: const TextStyle(fontWeight: FontWeight.w800, color: NcColors.violet)),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(t.$2, style: const TextStyle(color: NcColors.muted))),
            ]),
          ),
        const SizedBox(height: 14),
        const Text('"Inside lyrics" searches the words of every song - in Nepali script or romanised - even without internet.',
            style: TextStyle(color: NcColors.muted, height: 1.4)),
      ],
    );
  }
}
