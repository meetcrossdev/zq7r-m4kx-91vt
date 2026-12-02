import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState;

import '../models.dart';
import '../player.dart';
import '../repository.dart';
import '../theme.dart';

/// Lyrics of one song: buttons for each part (verse / chorus / info), swipe
/// between parts, and the music player. The slides follow the music.
class SongScreen extends StatefulWidget {
  const SongScreen({super.key, required this.songId});
  final String songId;

  @override
  State<SongScreen> createState() => _SongScreenState();
}

class _SongScreenState extends State<SongScreen> {
  final _pages = PageController();
  final _chipScroll = ScrollController();
  final _chipKeys = <int, GlobalKey>{};
  int _part = 0;
  bool _moving = false; // page change made by the app (music or a button), not a swipe
  double? _drag; // slider position while the finger is on it
  StreamSubscription<Duration>? _posSub;

  final _ps = PlayerService.instance;
  final _repo = SongRepository.instance;

  @override
  void initState() {
    super.initState();
    _repo.countView(widget.songId);
    _posSub = _ps.player.positionStream.listen(_follow);
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _pages.dispose();
    _chipScroll.dispose();
    super.dispose();
  }

  bool get _isCurrent => _ps.isCurrent(_repo.lang, widget.songId);

  /// The slides follow the music, like on the website.
  void _follow(Duration pos) {
    if (!_isCurrent || _moving || !mounted) return;
    final d = _repo.detail(widget.songId);
    if (d == null) return;
    final secs = pos.inMilliseconds / 1000 + .05;
    var at = -1;
    for (var i = 0; i < d.parts.length; i++) {
      final t = d.parts[i].time;
      if (t != null && t <= secs) at = i;
    }
    if (at >= 0 && at != _part && _pages.hasClients) _move(at, seek: false);
  }

  Future<void> _move(int i, {required bool seek}) async {
    if (!_pages.hasClients) return;
    _moving = true;
    try {
      if ((i - _part).abs() > 1) {
        _pages.jumpToPage(i);
      } else {
        await _pages.animateToPage(i, duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
      }
    } finally {
      _moving = false;
    }
    if (seek) _seekToPart(i);
  }

  void _seekToPart(int i) {
    final d = _repo.detail(widget.songId);
    final t = d == null || i >= d.parts.length ? null : d.parts[i].time;
    if (_isCurrent && t != null) _ps.seekSeconds(t);
  }

  void _onPage(int i) {
    setState(() => _part = i);
    final ctx = _chipKeys[i]?.currentContext;
    if (ctx != null) Scrollable.ensureVisible(ctx, alignment: .5, duration: const Duration(milliseconds: 250));
    if (!_moving) _seekToPart(i); // swiped by hand: the music jumps there too
  }

  @override
  Widget build(BuildContext context) {
    final repo = _repo;
    final d = repo.detail(widget.songId);
    if (d == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('This song is no longer available.')));
    }
    final parts = d.parts;
    final song = d.song;
    final hasMusic = song.mp3 && (d.mp3Path ?? '').isNotEmpty;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightStatusBar,
      child: Scaffold(
        backgroundColor: const Color(0xFF1D1650),
        appBar: AppBar(
          backgroundColor: const Color(0xFF2A2370),
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              if (song.subtitle.isNotEmpty)
                Text(song.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: NcColors.lavender, fontWeight: FontWeight.w500)),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Smaller text',
              icon: const Icon(Icons.text_decrease),
              onPressed: () => repo.setTextScale(repo.textScale - .1).then((_) => setState(() {})),
            ),
            IconButton(
              tooltip: 'Bigger text',
              icon: const Icon(Icons.text_increase),
              onPressed: () => repo.setTextScale(repo.textScale + .1).then((_) => setState(() {})),
            ),
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(gradient: lyricsGradient),
          child: Column(
            children: [
              // part buttons
              SizedBox(
                height: 54,
                child: ListView.separated(
                  controller: _chipScroll,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                  itemCount: parts.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final on = i == _part;
                    final p = parts[i];
                    return InkWell(
                      key: _chipKeys.putIfAbsent(i, GlobalKey.new),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _move(i, seek: true),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: on ? NcColors.violet : Colors.white.withValues(alpha: p.info ? .04 : .09),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.info ? NcColors.gold.withValues(alpha: .5) : Colors.transparent),
                        ),
                        child: Text(p.label,
                            style: TextStyle(
                                color: on ? Colors.white : (p.info ? NcColors.gold : NcColors.lavender),
                                fontWeight: FontWeight.w600)),
                      ),
                    );
                  },
                ),
              ),
              Expanded(
                child: parts.isEmpty
                    ? const Center(child: Text('No lyrics.', style: TextStyle(color: Colors.white70)))
                    : PageView.builder(
                        controller: _pages,
                        itemCount: parts.length,
                        onPageChanged: _onPage,
                        itemBuilder: (context, i) => _PartView(detail: d, part: parts[i], scale: repo.textScale),
                      ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: .25)),
                  child: hasMusic ? _playerBar(d, parts) : _lyricsBar(parts),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _partLabel(List<SongPart> parts) => Text(
        parts.isEmpty ? '' : '${parts[_part].label} · ${_part + 1} of ${parts.length}',
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      );

  Widget _lyricsBar(List<SongPart> parts) => Row(
        children: [
          IconButton(
              color: Colors.white,
              onPressed: _part > 0 ? () => _move(_part - 1, seek: true) : null,
              icon: const Icon(Icons.chevron_left)),
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _partLabel(parts),
              const SizedBox(height: 2),
              const Text('Lyrics only · swipe to change part', style: TextStyle(color: NcColors.lavender, fontSize: 12)),
            ]),
          ),
          IconButton(
              color: Colors.white,
              onPressed: _part < parts.length - 1 ? () => _move(_part + 1, seek: true) : null,
              icon: const Icon(Icons.chevron_right)),
        ],
      );

  Widget _playerBar(SongDetail d, List<SongPart> parts) {
    return ListenableBuilder(
      listenable: _ps,
      builder: (context, _) {
        final mine = _isCurrent;
        final player = _ps.player;
        final done = player.processingState == ProcessingState.completed;
        final playing = mine && player.playing && !done;
        final loading = mine &&
            (_ps.loadingSong ||
                (player.playing &&
                    (player.processingState == ProcessingState.loading ||
                        player.processingState == ProcessingState.buffering)));
        final saved = mine ? _ps.currentSaved : _ps.isSaved(_repo.lang, d.song.id);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StreamBuilder<Duration>(
              stream: player.positionStream,
              builder: (context, snap) {
                final total = mine ? (player.duration ?? Duration.zero) : Duration.zero;
                final pos = mine ? (snap.data ?? Duration.zero) : Duration.zero;
                final max = total.inMilliseconds / 1000;
                final value = (_drag ?? pos.inMilliseconds / 1000).clamp(0.0, max > 0 ? max : 0.0).toDouble();
                return Row(
                  children: [
                    SizedBox(
                        width: 44,
                        child: Text(formatTime(Duration(milliseconds: (value * 1000).round())),
                            textAlign: TextAlign.center, style: const TextStyle(color: NcColors.lavender, fontSize: 12))),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                          overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                          activeTrackColor: NcColors.gold,
                          inactiveTrackColor: Colors.white24,
                          thumbColor: Colors.white,
                        ),
                        child: Slider(
                          value: value.toDouble(),
                          max: max > 0 ? max : 1,
                          onChanged: max > 0 ? (v) => setState(() => _drag = v) : null,
                          onChangeEnd: max > 0
                              ? (v) {
                                  _ps.seekSeconds(v);
                                  setState(() => _drag = null);
                                }
                              : null,
                        ),
                      ),
                    ),
                    SizedBox(
                        width: 44,
                        child: Text(mine && max > 0 ? formatTime(total) : '--:--',
                            textAlign: TextAlign.center, style: const TextStyle(color: NcColors.lavender, fontSize: 12))),
                  ],
                );
              },
            ),
            Row(
              children: [
                IconButton(
                    color: Colors.white,
                    onPressed: _part > 0 ? () => _move(_part - 1, seek: true) : null,
                    icon: const Icon(Icons.skip_previous_rounded)),
                Expanded(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    _partLabel(parts),
                    const SizedBox(height: 2),
                    if (mine && _ps.error != null)
                      Text(_ps.error!,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: const TextStyle(color: Color(0xFFFFB4A8), fontSize: 11.5))
                    else if (_ps.backgroundOff)
                      InkWell(
                        onTap: _ps.allowBackground,
                        child: const Text('Background play is off · Allow notifications',
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: TextStyle(
                                color: NcColors.gold,
                                fontSize: 11.5,
                                decoration: TextDecoration.underline,
                                decorationColor: NcColors.gold)),
                      )
                    else
                      Text(saved ? '✓ Plays without internet' : 'Plays without internet after the first time',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: const TextStyle(color: NcColors.lavender, fontSize: 11.5)),
                  ]),
                ),
                IconButton(
                    color: Colors.white,
                    onPressed: _part < parts.length - 1 ? () => _move(_part + 1, seek: true) : null,
                    icon: const Icon(Icons.skip_next_rounded)),
                const SizedBox(width: 4),
                SizedBox(
                  width: 56,
                  height: 56,
                  child: loading
                      ? const Padding(
                          padding: EdgeInsets.all(14), child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white))
                      : IconButton.filled(
                          style: IconButton.styleFrom(backgroundColor: NcColors.violet, foregroundColor: Colors.white),
                          iconSize: 34,
                          icon: Icon(playing
                              ? Icons.pause_rounded
                              : done && mine
                                  ? Icons.replay_rounded
                                  : Icons.play_arrow_rounded),
                          onPressed: () => playing ? _ps.pause() : _ps.play(d, _repo.lang),
                        ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _PartView extends StatelessWidget {
  const _PartView({required this.detail, required this.part, required this.scale});
  final SongDetail detail;
  final SongPart part;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final sec = detail.sections[part.section];
    final base = 25.0 * scale;
    final children = <Widget>[];
    if (part.info) {
      children.add(Text(sec.text,
          style: TextStyle(color: Colors.white, fontSize: 16 * scale, height: 1.5), textAlign: TextAlign.left));
    } else {
      var sawRoman = false;
      for (final l in sec.lines) {
        if (l.type == 'ro' && !sawRoman && children.isNotEmpty) {
          sawRoman = true;
          children.add(Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(width: 60, height: 1, color: Colors.white24),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('✝', style: TextStyle(color: NcColors.gold))),
              Container(width: 60, height: 1, color: Colors.white24),
            ]),
          ));
        }
        children.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 1.5),
          child: Text(l.text, textAlign: TextAlign.center, style: _style(l.type, base)),
        ));
      }
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: MediaQuery.sizeOf(context).height * .55),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: part.info ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            Text(part.label.toUpperCase(),
                style: const TextStyle(color: NcColors.gold, letterSpacing: 2, fontWeight: FontWeight.w700, fontSize: 12.5)),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  TextStyle _style(String type, double base) {
    switch (type) {
      case 'np':
        return TextStyle(color: Colors.white, fontSize: base, fontWeight: FontWeight.w700, height: 1.35);
      case 'ro':
        return TextStyle(color: NcColors.lavender, fontSize: base * .66, fontStyle: FontStyle.italic, height: 1.45);
      case 'en':
        return TextStyle(color: const Color(0xFFFFE2B8), fontSize: base * .72, height: 1.4);
      default:
        return TextStyle(color: Colors.white, fontSize: base * .85, fontWeight: FontWeight.w600, height: 1.4);
    }
  }
}
