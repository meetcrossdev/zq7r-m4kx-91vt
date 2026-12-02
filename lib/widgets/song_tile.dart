import 'package:flutter/material.dart';

import '../models.dart';
import '../screens/song_screen.dart';
import '../theme.dart';

/// One song in a list: code badge, title, singer / kind, ♫ when it has an mp3.
class SongTile extends StatelessWidget {
  const SongTile({super.key, required this.song, this.trailingText, this.extra, this.rank});

  final Song song;
  final String? trailingText; // e.g. date or views
  final String? extra; // e.g. a lyrics snippet
  final int? rank;

  @override
  Widget build(BuildContext context) {
    final subtitle = song.subtitle;
    return InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SongScreen(songId: song.id))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (rank != null)
              SizedBox(
                width: 34,
                child: Text('#$rank',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: NcColors.violet, fontSize: 14)),
              ),
            _Badge(song: song),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(song.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: NcColors.ink)),
                  if (subtitle.isNotEmpty || trailingText != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        [if (subtitle.isNotEmpty) subtitle, if (trailingText != null) trailingText!].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: NcColors.muted),
                      ),
                    ),
                  if (extra != null && extra!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(extra!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13.5, color: NcColors.ink, height: 1.35)),
                    ),
                ],
              ),
            ),
            if (song.mp3)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(Icons.music_note_rounded, size: 20, color: NcColors.mp3),
              ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.song});
  final Song song;

  @override
  Widget build(BuildContext context) {
    final hasCode = song.code.isNotEmpty;
    return Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: hasCode ? NcColors.ink : NcColors.violetSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: hasCode
          ? Text(song.code,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11.5, letterSpacing: .2))
          : const Icon(Icons.queue_music_rounded, color: NcColors.violet, size: 22),
    );
  }
}

/// Grey line between list rows.
class ListDivider extends StatelessWidget {
  const ListDivider({super.key});
  @override
  Widget build(BuildContext context) => const Divider(height: 1, indent: 74, color: NcColors.line);
}
