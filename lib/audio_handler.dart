/// Connects the music player to Android: the media notification with
/// play/pause and stop, the lock-screen controls, headphone buttons and the
/// player card in the quick-settings panel (audio_service).
library;

import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'diagnostics.dart';

class NcsAudioHandler extends BaseAudioHandler with SeekHandler {
  NcsAudioHandler(this.player) {
    player.playbackEventStream.listen((_) => _broadcast(), onError: (Object _, StackTrace __) {});
    player.playerStateStream.listen((_) => _broadcast(), onError: (Object _, StackTrace __) {});
    player.durationStream.listen((d) {
      final item = mediaItem.value;
      if (item != null && d != null && item.duration != d) mediaItem.add(item.copyWith(duration: d));
    }, onError: (Object _, StackTrace __) {});
  }

  final AudioPlayer player;

  /// Called when the music is stopped from the notification.
  VoidCallback? onStopped;

  static const _states = {
    ProcessingState.idle: AudioProcessingState.idle,
    ProcessingState.loading: AudioProcessingState.loading,
    ProcessingState.buffering: AudioProcessingState.buffering,
    ProcessingState.ready: AudioProcessingState.ready,
    ProcessingState.completed: AudioProcessingState.completed,
  };

  void _broadcast() {
    final playing = player.playing;
    final state = _states[player.processingState]!;
    Diagnostics.notificationState = '${state.name}${playing ? ', playing' : ''}';
    playbackState.add(playbackState.value.copyWith(
      controls: [
        MediaControl.rewind,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.stop,
      ],
      systemActions: const {MediaAction.seek, MediaAction.seekForward, MediaAction.seekBackward},
      androidCompactActionIndices: const [0, 1, 2],
      processingState: state,
      playing: playing,
      updatePosition: player.position,
      bufferedPosition: player.bufferedPosition,
      speed: player.speed,
    ));
  }

  /// Show this song in the notification / on the lock screen.
  void showSong(MediaItem item) => mediaItem.add(item);

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> stop() async {
    await player.stop();
    onStopped?.call();
    await super.stop();
  }
}
