/// Song data from the website API (see docs/API.md).
library;

import 'dart:convert';

String _s(dynamic v) => v == null ? '' : v.toString();

class Song {
  Song({
    required this.id,
    required this.title,
    required this.credits,
    required this.code,
    required this.kind,
    required this.number,
    required this.mp3,
    required this.rev,
  }) : searchText = '${id.toLowerCase()} ${code.toLowerCase()}${mp3 ? ' mp3' : ''}';

  factory Song.fromJson(Map<String, dynamic> j) => Song(
        id: _s(j['id']),
        title: _s(j['title']),
        credits: _s(j['credits']),
        code: _s(j['code']),
        kind: _s(j['kind']),
        number: _s(j['number']),
        mp3: j['mp3'] == true,
        rev: _s(j['rev']),
      );

  final String id;
  final String title;
  final String credits;
  final String code;
  final String kind;
  final String number;
  final bool mp3;
  final String rev;
  final String searchText;

  /// "Bhajan 11", or the singer, for the second line in lists.
  String get subtitle {
    final parts = <String>[];
    if (code.isNotEmpty) parts.add('$kind $number');
    if (credits.isNotEmpty) parts.add(credits);
    return parts.join(' · ');
  }

  /// first letter of the code (B, C, K) or '' for other songs
  String get kindLetter => code.isEmpty ? '' : code[0];
}

class SongLine {
  const SongLine(this.type, this.text);

  /// np = Devanagari, ro = romanised, en = English translation, tx = other text
  final String type;
  final String text;
}

/// Lines of a section for the chosen display: 'np' (नेपाली), 'ro' (English letters,
/// with any English translation) or 'both'. Falls back to every line when the
/// section has nothing for that choice, so the screen is never empty.
List<SongLine> visibleLines(SongSection sec, String mode) {
  if (mode == 'both') return sec.lines;
  final keep = mode == 'np' ? const {'np', 'tx'} : const {'ro', 'en', 'tx'};
  final want = mode == 'np' ? 'np' : 'ro';
  final out = sec.lines.where((l) => keep.contains(l.type)).toList();
  final hasMain = out.any((l) => l.type == want || (mode == 'ro' && l.type == 'en'));
  return hasMain ? out : sec.lines;
}

class SongSection {
  SongSection({required this.name, required this.label, required this.type, required this.lines, required this.text});

  factory SongSection.fromJson(Map<String, dynamic> j) => SongSection(
        name: _s(j['name']),
        label: _s(j['label']).isEmpty ? _s(j['name']) : _s(j['label']),
        type: _s(j['type']),
        lines: (j['lines'] as List? ?? const [])
            .map((l) => SongLine(_s((l as Map)['t']), _s(l['text'])))
            .toList(growable: false),
        text: _s(j['text']),
      );

  final String name;
  final String label;
  final String type; // lyrics, info, chords, end
  final List<SongLine> lines;
  final String text;

  bool get isLyrics => type == 'lyrics';
  bool get isInfo => type == 'info';
}

/// One button / page in the lyrics screen.
class SongPart {
  const SongPart(this.section, this.label, {this.info = false, this.time});

  final int section; // index in SongDetail.sections
  final String label;
  final bool info;
  final double? time; // seconds into the mp3 (Phase 3)
}

class SongDetail {
  SongDetail({required this.song, required this.mp3Path, required this.timings, required this.order, required this.sections});

  factory SongDetail.fromJson(Map<String, dynamic> j) => SongDetail(
        song: Song.fromJson(j),
        mp3Path: j['mp3_path'] as String?,
        timings: (j['timings'] as List? ?? const [])
            .map((t) => [((t as List)[0] as num).toDouble(), (t[1] as num).toDouble()])
            .toList(growable: false),
        order: (j['order'] as List? ?? const []).map((o) => (o as num).toInt()).toList(growable: false),
        sections: (j['sections'] as List? ?? const [])
            .map((s) => SongSection.fromJson(s as Map<String, dynamic>))
            .toList(growable: false),
      );

  final Song song;
  final String? mp3Path;
  final List<List<double>> timings; // [seconds, section number (1-based), 0 = end]
  final List<int> order; // sung order of section numbers (1-based)
  final List<SongSection> sections;

  /// Parts in the order they are sung (like the website's section buttons), then any
  /// verses not in that order, then Info sections.
  late final List<SongPart> parts = _buildParts();

  List<SongPart> _buildParts() {
    final out = <SongPart>[];
    final used = <int>{};
    if (timings.isNotEmpty) {
      for (final t in timings) {
        final n = t[1].toInt();
        if (n == 0) break;
        final i = n - 1;
        if (i < 0 || i >= sections.length || !sections[i].isLyrics) continue;
        used.add(i);
        out.add(SongPart(i, sections[i].label, time: t[0]));
      }
    } else {
      for (final n in order) {
        final i = n - 1;
        if (i < 0 || i >= sections.length || !sections[i].isLyrics) continue;
        used.add(i);
        out.add(SongPart(i, sections[i].label));
      }
    }
    for (var i = 0; i < sections.length; i++) {
      if (sections[i].isLyrics && !used.contains(i)) out.add(SongPart(i, sections[i].label));
    }
    for (var i = 0; i < sections.length; i++) {
      if (sections[i].isInfo) out.add(SongPart(i, sections[i].label, info: true));
    }
    return out;
  }

  /// All lyric text in lower case, for searching inside the lyrics.
  late final String lyricsText = sections
      .where((s) => s.isLyrics)
      .expand((s) => s.lines)
      .map((l) => l.text)
      .join('\n')
      .toLowerCase();
}

class LatestItem {
  const LatestItem(this.id, this.date);
  final String id;
  final String date;
}

/// Every song with its lyrics (the "bundle" download), kept on the phone.
class Bundle {
  Bundle({required this.version, required this.songs, required this.details, required this.latest, required this.christmas});

  factory Bundle.fromJsonString(String text) {
    final j = jsonDecode(text) as Map<String, dynamic>;
    final details = <String, SongDetail>{};
    final songs = <Song>[];
    for (final s in (j['songs'] as List? ?? const [])) {
      final d = SongDetail.fromJson(s as Map<String, dynamic>);
      details[d.song.id] = d;
      songs.add(d.song);
    }
    return Bundle(
      version: _s(j['version']),
      songs: songs,
      details: details,
      latest: (j['latest'] as List? ?? const [])
          .map((l) => LatestItem(_s((l as Map)['id']), _s(l['date'])))
          .where((l) => details.containsKey(l.id))
          .toList(growable: false),
      christmas: (j['christmas'] as List? ?? const []).map(_s).where(details.containsKey).toList(growable: false),
    );
  }

  final String version;
  final List<Song> songs;
  final Map<String, SongDetail> details;
  final List<LatestItem> latest;
  final List<String> christmas;

  int get mp3Count => songs.where((s) => s.mp3).length;
}

class TopItem {
  const TopItem(this.id, this.views);
  final String id;
  final int views;
}

class LyricsHit {
  const LyricsHit(this.song, this.snippet);
  final Song song;
  final String snippet;
}

/// "b11" -> "b011", "c 5a" -> "c005a"; null when it is not a song number.
String? normaliseCode(String q) {
  final m = RegExp(r'^([bck])\s*0*(\d{1,3})([a-z]?)$').firstMatch(q.trim().toLowerCase());
  if (m == null) return null;
  return '${m.group(1)}${m.group(2)!.padLeft(3, '0')}${m.group(3)}';
}
