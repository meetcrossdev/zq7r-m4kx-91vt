/// Music player: one song at a time, keeps playing in the background with
/// lock-screen / notification controls. The mp3 is kept on the phone the first
/// time it is played, so the next time it plays without internet.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'audio_handler.dart';
import 'config.dart';
import 'diagnostics.dart';
import 'models.dart';
import 'notifications.dart';

class PlayerService extends ChangeNotifier {
  PlayerService._();
  static final PlayerService instance = PlayerService._();

  final AudioPlayer player = AudioPlayer();

  /// Notification / lock-screen side (null if Android did not set it up).
  NcsAudioHandler? handler;

  void attachHandler(NcsAudioHandler h) {
    handler = h;
    h.onStopped = _clear;
  }

  SongDetail? current;
  String? currentLang;
  String? error;
  bool loadingSong = false;

  /// true when the current song's mp3 is kept on the phone
  bool currentSaved = false;

  /// Notifications allowed, so music may keep playing in the background.
  bool backgroundAllowed = true;

  /// true once Android's "Allow notifications?" popup was shown
  bool askedForNotifications = false;

  /// Called right after someone taps "Don't allow" (shows a message).
  VoidCallback? onBackgroundDenied;

  Directory? _dir;
  File? _stateFile;
  StreamSubscription<double>? _dlSub;

  /// Background play is off and the person has already been asked.
  bool get backgroundOff => !backgroundAllowed && askedForNotifications;

  Future<void> init(Directory base) async {
    final d = Directory('${base.path}/mp3');
    await d.create(recursive: true);
    _dir = d;
    _stateFile = File('${base.path}/player.json');
    try {
      final j = jsonDecode(await _stateFile!.readAsString()) as Map<String, dynamic>;
      askedForNotifications = j['askedForNotifications'] == true;
    } catch (_) {}
    backgroundAllowed = await Notifications.enabled();
    player.playerStateStream.listen((_) => notifyListeners());
    player.playbackEventStream.listen((_) {}, onError: (Object e, StackTrace _) {
      Diagnostics.playbackError = '$e';
      error = 'The music stopped. Please check your internet.';
      notifyListeners();
    });
  }

  /// Check again (e.g. after coming back from the phone's settings).
  Future<void> refreshBackground() async {
    final allowed = await Notifications.enabled();
    if (allowed != backgroundAllowed) {
      backgroundAllowed = allowed;
      notifyListeners();
    }
  }

  /// Ask once with Android's popup; after that, open the settings page.
  Future<void> allowBackground() async {
    if (!askedForNotifications) {
      await _askOnce();
    } else {
      await Notifications.openSettings();
    }
  }

  Future<void> _askOnce() async {
    askedForNotifications = true;
    try {
      await _stateFile?.writeAsString(jsonEncode({'askedForNotifications': true}));
    } catch (_) {}
    backgroundAllowed = await Notifications.request();
    notifyListeners();
    if (!backgroundAllowed) onBackgroundDenied?.call();
  }

  /// The app was sent to the background or the screen was locked.
  void appHidden() {
    if (!backgroundAllowed && player.playing) player.pause();
  }

  bool isCurrent(String lang, String id) => current?.song.id == id && currentLang == lang;

  File? cacheFile(String lang, String id) {
    final dir = _dir;
    if (dir == null) return null;
    return File('${dir.path}/${_fileName(lang, id)}');
  }

  bool isSaved(String lang, String id) => cacheFile(lang, id)?.existsSync() ?? false;

  /// Load [d] (if it is not already loaded) and start playing.
  Future<void> play(SongDetail d, String lang) async {
    if (isCurrent(lang, d.song.id) && !loadingSong && error == null) {
      if (player.processingState == ProcessingState.completed) await player.seek(Duration.zero);
      unawaited(_start());
      return;
    }
    final path = d.mp3Path;
    if (path == null || path.isEmpty) return;

    // first song ever: ask for notifications (music controls + background play)
    backgroundAllowed = await Notifications.enabled();
    if (!backgroundAllowed && !askedForNotifications) await _askOnce();

    await _dlSub?.cancel();
    _dlSub = null;
    current = d;
    currentLang = lang;
    error = null;
    loadingSong = true;
    final file = cacheFile(lang, d.song.id);
    currentSaved = file?.existsSync() ?? false;
    notifyListeners();

    handler?.showSong(MediaItem(
      id: '$lang/${d.song.id}',
      title: d.song.title,
      artist: d.song.credits.isNotEmpty ? d.song.credits : 'Nepali Christian Songs',
      album: d.song.code.isNotEmpty ? '${d.song.kind} ${d.song.number}' : 'Nepali Christian Songs',
    ));
    try {
      final AudioSource source;
      if (currentSaved) {
        source = AudioSource.file(file!.path);
      } else {
        final url = Uri.parse('$kSiteBase$path');
        if (file != null) {
          final caching = LockCachingAudioSource(url, cacheFile: file);
          _dlSub = caching.downloadProgressStream.listen((p) {
            if (p >= 1.0 && !currentSaved && isCurrent(lang, d.song.id)) {
              currentSaved = true;
              notifyListeners();
            }
          }, onError: (Object _) {});
          source = caching;
        } else {
          source = AudioSource.uri(url);
        }
      }
      try {
        await player.setAudioSource(source);
      } catch (e) {
        if (source is! LockCachingAudioSource) rethrow;
        Diagnostics.saveWhilePlaying = '$e';
        // saving while playing did not work on this phone: just play it online
        await _dlSub?.cancel();
        _dlSub = null;
        await player.setAudioSource(AudioSource.uri(Uri.parse('$kSiteBase$path')));
      }
      loadingSong = false;
      notifyListeners();
      unawaited(_start());
    } catch (e) {
      Diagnostics.playbackError = '$e';
      loadingSong = false;
      error = currentSaved
          ? 'Could not play this song.'
          : 'No internet. This song\'s music plays without internet after you play it once online.';
      notifyListeners();
    }
  }

  /// Start playing (through the notification side when it is there).
  Future<void> _start() => handler != null ? handler!.play() : player.play();

  void pause() => handler != null ? handler!.pause() : player.pause();

  Future<void> seekSeconds(double s) => player.seek(Duration(milliseconds: (s * 1000).round()));

  /// Stop and hide the mini player.
  Future<void> stop() async {
    if (handler != null) {
      await handler!.stop(); // also hides the notification, then calls _clear
    } else {
      await player.stop();
      _clear();
    }
  }

  void _clear() {
    _dlSub?.cancel();
    _dlSub = null;
    current = null;
    currentLang = null;
    error = null;
    loadingSong = false;
    notifyListeners();
  }

  // ------------------------------------------------------------ saved music

  /// Remove saved music of songs that are gone from the website (or not mp3 any more).
  Future<void> cleanup(String lang, Iterable<Song> songs) async {
    final dir = _dir;
    if (dir == null) return;
    final keep = {for (final s in songs) if (s.mp3) _fileName(lang, s.id)};
    if (isCurrent(lang, current?.song.id ?? '')) keep.add(_fileName(lang, current!.song.id));
    try {
      await for (final e in dir.list()) {
        if (e is! File) continue;
        final name = e.uri.pathSegments.last;
        if (!name.startsWith('${lang}_')) continue;
        final base = name.replaceFirst(RegExp(r'\.(part|mime)$'), '');
        if (!keep.contains(base)) await e.delete();
      }
    } catch (_) {}
  }

  /// (number of songs, bytes) of music kept on the phone
  Future<(int, int)> savedInfo() async {
    final dir = _dir;
    if (dir == null) return (0, 0);
    var n = 0, bytes = 0;
    try {
      await for (final e in dir.list()) {
        if (e is File && e.path.endsWith('.mp3')) {
          n++;
          bytes += await e.length();
        }
      }
    } catch (_) {}
    return (n, bytes);
  }

  /// Delete all saved music (except the song playing now).
  Future<void> clearSaved() async {
    final dir = _dir;
    if (dir == null) return;
    final playing = current == null ? null : _fileName(currentLang!, current!.song.id);
    try {
      await for (final e in dir.list()) {
        if (e is! File) continue;
        final name = e.uri.pathSegments.last;
        if (playing != null && name.startsWith(playing)) continue;
        await e.delete();
      }
    } catch (_) {}
    notifyListeners();
  }

  static String _fileName(String lang, String id) {
    var safe = id.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    if (safe.length > 60) safe = safe.substring(0, 60);
    return '${lang}_${safe}_${_fnv(id)}.mp3';
  }

  /// stable short hash so two song names never share a file
  static String _fnv(String s) {
    var h = 0x811c9dc5;
    for (final c in s.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h.toRadixString(16);
  }
}

String formatTime(Duration d) {
  final m = d.inMinutes;
  final s = d.inSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}
