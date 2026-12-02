import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';
import '../widgets/song_tile.dart';

/// A full list of songs (All, Bhajan, Christmas, Latest Added...) with a filter box.
class SongListScreen extends StatefulWidget {
  const SongListScreen({super.key, required this.title, required List<Song> this.songs}) : latestMode = false;

  /// Latest Added: shows the date of each song.
  const SongListScreen.latest({super.key, required this.title})
      : songs = null,
        latestMode = true;

  final String title;
  final List<Song>? songs;
  final bool latestMode;

  @override
  State<SongListScreen> createState() => _SongListScreenState();
}

class _SongListScreenState extends State<SongListScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final repo = SongRepository.instance;
    final rows = <(Song, String?)>[
      if (widget.latestMode) ...repo.latest.map((e) => (e.$1, e.$2)) else ...widget.songs!.map((s) => (s, null)),
    ];
    final q = _q.trim().toLowerCase();
    final code = normaliseCode(q);
    final words = q.isEmpty ? const <String>[] : q.split(RegExp(r'\s+'));
    final shown = q.isEmpty
        ? rows
        : rows.where((r) => (code != null && r.$1.code.toLowerCase() == code) || words.every(r.$1.searchText.contains)).toList();

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: 'Filter ${rows.length} songs…',
                prefixIcon: const Icon(Icons.filter_list),
                filled: true,
                fillColor: Colors.white,
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? const Center(child: Text('No songs found.', style: TextStyle(color: NcColors.muted)))
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: shown.length,
                    separatorBuilder: (_, __) => const ListDivider(),
                    itemBuilder: (context, i) => Container(
                      color: Colors.white,
                      child: SongTile(song: shown[i].$1, trailingText: shown[i].$2),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
