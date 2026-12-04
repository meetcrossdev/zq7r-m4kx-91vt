/// Keeps every song and its lyrics on the phone and updates them from the website.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'api.dart';
import 'config.dart';
import 'models.dart';
import 'player.dart';

/// runs in a background isolate (the song book is a few MB of JSON)
Bundle _parseBundle(String text) => Bundle.fromJsonString(text);

class SongRepository extends ChangeNotifier {
  SongRepository._();
  static final SongRepository instance = SongRepository._();

  String lang = 'nepali';
  double textScale = 1.0;

  /// Which lyrics lines to show: 'both', 'np' (नेपाली only) or 'ro' (English letters only).
  String lyricsMode = 'both';

  /// Lyrics screen view last used: 'slides' or 'all'.
  String lyricsView = 'slides';

  Bundle? bundle;
  bool loading = true; // nothing to show yet
  bool syncing = false;
  String? error; // shown only when there are no songs on the phone yet
  DateTime? lastSync;
  String? _etag;

  List<TopItem>? top;
  String? topError;
  bool topLoading = false;

  late Directory _dir;
  File get _settingsFile => File('${_dir.path}/settings.json');
  File get _bundleFile => File('${_dir.path}/bundle_$lang.json');
  File get _metaFile => File('${_dir.path}/bundle_$lang.meta.json');

  Future<void> init() async {
    _dir = await getApplicationSupportDirectory();
    await PlayerService.instance.init(_dir);
    await _loadSettings();
    await _loadLocal();
    sync();
  }

  // ---------------------------------------------------------------- settings
  Future<void> _loadSettings() async {
    try {
      final j = jsonDecode(await _settingsFile.readAsString()) as Map<String, dynamic>;
      final l = j['lang']?.toString();
      if (l != null && kLanguages.contains(l)) lang = l;
      final t = j['textScale'];
      if (t is num) textScale = t.clamp(0.7, 1.8).toDouble();
      final m = j['lyricsMode']?.toString();
      if (m != null && kLyricsModes.containsKey(m)) lyricsMode = m;
      if (j['lyricsView'] == 'all') lyricsView = 'all';
    } catch (_) {}
  }

  Future<void> _saveSettings() async {
    try {
      await _settingsFile.writeAsString(jsonEncode(
          {'lang': lang, 'textScale': textScale, 'lyricsMode': lyricsMode, 'lyricsView': lyricsView}));
    } catch (_) {}
  }

  Future<void> setTextScale(double v) async {
    textScale = v.clamp(0.7, 1.8).toDouble();
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setLyricsMode(String m) async {
    if (!kLyricsModes.containsKey(m) || m == lyricsMode) return;
    lyricsMode = m;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setLyricsView(String v) async {
    lyricsView = v == 'all' ? 'all' : 'slides';
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setLanguage(String l) async {
    if (l == lang || !kLanguages.contains(l)) return;
    lang = l;
    bundle = null;
    top = null;
    topError = null;
    error = null;
    loading = true;
    notifyListeners();
    await _saveSettings();
    await _loadLocal();
    sync();
  }

  // ---------------------------------------------------------------- songs on the phone
  Future<void> _loadLocal() async {
    _etag = null;
    lastSync = null;
    try {
      final meta = jsonDecode(await _metaFile.readAsString()) as Map<String, dynamic>;
      _etag = meta['etag']?.toString();
      final t = meta['lastSync']?.toString();
      if (t != null) lastSync = DateTime.tryParse(t);
    } catch (_) {}
    try {
      if (await _bundleFile.exists()) {
        final text = await _bundleFile.readAsString();
        bundle = await compute(_parseBundle, text);
      }
    } catch (_) {
      bundle = null; // damaged file: download again
      _etag = null;
    }
    loading = bundle == null;
    notifyListeners();
  }

  /// Check the website for changes and download them. New, edited and deleted
  /// songs are all handled by replacing the stored song book.
  Future<void> sync({bool force = false}) async {
    if (syncing) return;
    syncing = true;
    notifyListeners();
    final forLang = lang;
    try {
      final versions = await Api.instance.versions();
      final remote = versions[forLang];
      if (bundle == null || force || remote == null || remote != bundle!.version) {
        final dl = await Api.instance.bundle(forLang, etag: (bundle == null || force) ? null : _etag);
        if (dl != null && forLang == lang) {
          final parsed = await compute(_parseBundle, dl.text);
          final tmp = File('${_bundleFile.path}.tmp');
          await tmp.writeAsString(dl.text, flush: true);
          await tmp.rename(_bundleFile.path);
          bundle = parsed;
          _etag = dl.etag;
          // music of songs removed from the website is removed from the phone too
          await PlayerService.instance.cleanup(forLang, parsed.songs);
        }
      }
      if (forLang == lang) {
        lastSync = DateTime.now();
        error = null;
        await _metaFile.writeAsString(jsonEncode({'etag': _etag, 'lastSync': lastSync!.toIso8601String()}));
      }
    } on ApiException catch (e) {
      if (forLang == lang) error = e.message;
    } catch (e) {
      if (forLang == lang) error = 'Could not update the songs ($e).';
    } finally {
      syncing = false;
      if (forLang == lang) loading = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------- lookups
  List<Song> get songs => bundle?.songs ?? const [];
  SongDetail? detail(String id) => bundle?.details[id];
  Song? song(String id) => bundle?.details[id]?.song;

  List<(Song, String)> get latest =>
      (bundle?.latest ?? const []).map((l) => (bundle!.details[l.id]!.song, l.date)).toList(growable: false);

  List<Song> get christmas => (bundle?.christmas ?? const []).map((id) => bundle!.details[id]!.song).toList(growable: false);

  /// Search song names: words in any order, "b11" finds B011, "mp3" only songs with music.
  List<Song> searchTitles(String query, {int max = 200}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final code = normaliseCode(q);
    final words = q.split(RegExp(r'\s+'));
    final exact = <Song>[];
    final out = <Song>[];
    for (final s in songs) {
      if (code != null && s.code.toLowerCase() == code) {
        exact.add(s);
      } else if (words.every(s.searchText.contains)) {
        out.add(s);
      }
      if (exact.length + out.length >= max) break;
    }
    return [...exact, ...out];
  }

  /// Search inside the lyrics on the phone (works offline).
  List<LyricsHit> searchLyrics(String query, {int max = 150}) {
    final q = query.trim().toLowerCase();
    if (q.length < 2 || bundle == null) return const [];
    final out = <LyricsHit>[];
    for (final s in songs) {
      final d = bundle!.details[s.id]!;
      final text = d.lyricsText;
      final at = text.indexOf(q);
      if (at < 0) continue;
      final lineStart = text.lastIndexOf('\n', at) + 1;
      var lineEnd = text.indexOf('\n', at);
      if (lineEnd < 0) lineEnd = text.length;
      out.add(LyricsHit(s, text.substring(lineStart, lineEnd).trim()));
      if (out.length >= max) break;
    }
    return out;
  }

  // ---------------------------------------------------------------- top views (needs internet)
  Future<void> loadTop({bool force = false}) async {
    if (topLoading || (top != null && !force)) return;
    topLoading = true;
    topError = null;
    notifyListeners();
    try {
      final rows = await Api.instance.top(lang, limit: 50);
      top = rows.where((r) => bundle?.details.containsKey(r.$1) ?? false).map((r) => TopItem(r.$1, r.$2)).toList();
    } on ApiException catch (e) {
      topError = e.message;
    } finally {
      topLoading = false;
      notifyListeners();
    }
  }

  /// Count a view when a song is opened.
  void countView(String id) => Api.instance.view(lang, id);
}
