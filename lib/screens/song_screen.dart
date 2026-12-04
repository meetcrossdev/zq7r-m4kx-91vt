import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState;

import '../config.dart';
import '../models.dart';
import '../player.dart';
import '../repository.dart';
import '../theme.dart';

/// Lyrics of one song with the music player. Two views:
///  - Slides: one verse / chorus at a time, swipe between them
///  - All lyrics: the whole song on one scrolling page, the part being sung
///    is highlighted and kept in view
/// Both follow the music; tapping a part makes the music jump there.
class SongScreen extends StatefulWidget {
  const SongScreen({super.key, required this.songId});
  final String songId;

  @override
  State<SongScreen> createState() => _SongScreenState();
}

class _SongScreenState extends State<SongScreen> {
  PageController _pages = PageController();
  final _chipScroll = ScrollController();
  final _allScroll = ScrollController();
  final _chipKeys = <int, GlobalKey>{};
  final _partKeys = <int, GlobalKey>{};
  int _part = 0;
  bool _moving = false; // page change made by the app (music or a button), not a swipe
  double? _drag; // slider position while the finger is on it
  DateTime _manualScrollUntil = DateTime(0); // All lyrics: no auto-scroll while the person scrolls
  StreamSubscription<Duration>? _posSub;

  final _ps = PlayerService.instance;
  final _repo = SongRepository.instance;

  bool get _all => _repo.lyricsView == 'all';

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
    _allScroll.dispose();
    super.dispose();
  }

  bool get _isCurrent => _ps.isCurrent(_repo.lang, widget.songId);

  /// The lyrics follow the music, like on the website.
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
    if (at < 0 || at == _part) return;
    if (_all) {
      setState(() => _part = at);
      _scrollToPart(at);
    } else if (_pages.hasClients) {
      _move(at, seek: false);
    }
  }

  /// Go to a part (button, chip or tap) in either view; [seek] moves the music too.
  void _goPart(int i, {required bool seek}) {
    if (_all) {
      setState(() => _part = i);
      _scrollToPart(i, force: true);
      if (seek) _seekToPart(i);
    } else {
      _move(i, seek: seek);
    }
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

  void _scrollToPart(int i, {bool force = false}) {
    if (!force && DateTime.now().isBefore(_manualScrollUntil)) return;
    final ctx = _partKeys[i]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx, alignment: .12, duration: const Duration(milliseconds: 450), curve: Curves.easeInOut);
    }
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

  /// Switch between Slides and All lyrics (the music keeps playing).
  Future<void> _toggleView() async {
    final toAll = !_all;
    if (!toAll) {
      _pages.dispose();
      _pages = PageController(initialPage: _part);
    }
    await _repo.setLyricsView(toAll ? 'all' : 'slides');
    if (!mounted) return;
    setState(() {});
    if (toAll) WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToPart(_part, force: true));
  }

  Future<void> _menu(String v) async {
    if (v == 'bigger') {
      await _repo.setTextScale(_repo.textScale + .1);
    } else if (v == 'smaller') {
      await _repo.setTextScale(_repo.textScale - .1);
    } else {
      await _repo.setLyricsMode(v);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final repo = _repo;
    final d = repo.detail(widget.songId);
    if (d == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('This song is no longer available.')));
    }
    final parts = d.parts;
    if (_part >= parts.length) _part = 0;
    final song = d.song;
    final hasMusic = song.mp3 && (d.mp3Path ?? '').isNotEmpty;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightStatusBar,
      child: Scaffold(
        backgroundColor: NcColors.lyricsBg,
        appBar: AppBar(
          backgroundColor: NcColors.lyricsTop,
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              if (song.subtitle.isNotEmpty)
                Text(song.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: NcColors.sky, fontWeight: FontWeight.w500)),
            ],
          ),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Lyrics and text size',
              onSelected: _menu,
              itemBuilder: (context) => [
                for (final e in kLyricsModes.entries)
                  CheckedPopupMenuItem<String>(value: e.key, checked: repo.lyricsMode == e.key, child: Text(e.value)),
                const PopupMenuDivider(),
                const PopupMenuItem<String>(
                    value: 'bigger', child: ListTile(leading: Icon(Icons.text_increase), title: Text('Bigger text'))),
                const PopupMenuItem<String>(
                    value: 'smaller', child: ListTile(leading: Icon(Icons.text_decrease), title: Text('Smaller text'))),
              ],
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Center(
                  child: Text('अ / A', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ),
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(gradient: lyricsGradient),
          child: Column(
            children: [
              _viewSwitch(),
              if (!_all)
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
                        onTap: () => _goPart(i, seek: true),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: on ? NcColors.blue : Colors.white.withValues(alpha: p.info ? .04 : .09),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: p.info ? NcColors.gold.withValues(alpha: .5) : Colors.transparent),
                          ),
                          child: Text(p.label,
                              style: TextStyle(
                                  color: on ? Colors.white : (p.info ? NcColors.gold : NcColors.sky),
                                  fontWeight: FontWeight.w600)),
                        ),
                      );
                    },
                  ),
                ),
              if (_all && hasMusic)
                Container(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: .25)),
                  child: _playerBar(d, parts),
                ),
              Expanded(
                child: parts.isEmpty
                    ? const Center(child: Text('No lyrics.', style: TextStyle(color: Colors.white70)))
                    : _all
                        ? _allLyrics(d, parts)
                        : PageView.builder(
                            controller: _pages,
                            itemCount: parts.length,
                            onPageChanged: _onPage,
                            itemBuilder: (context, i) =>
                                _PartView(detail: d, part: parts[i], scale: repo.textScale, mode: repo.lyricsMode),
                          ),
              ),
              if (!_all)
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

  /// [ Slides | All lyrics ] switch under the top bar; the current view is filled in.
  Widget _viewSwitch() {
    Widget tab(String label, IconData icon, bool selected) => Expanded(
          child: Material(
            color: selected ? NcColors.blue : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            child: InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: selected ? null : _toggleView,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 18, color: selected ? Colors.white : NcColors.sky),
                    const SizedBox(width: 6),
                    Text(label,
                        style: TextStyle(
                            color: selected ? Colors.white : NcColors.sky,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
                  ],
                ),
              ),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            tab('Slides', Icons.view_carousel_outlined, !_all),
            tab('All lyrics', Icons.subject_rounded, _all),
          ],
        ),
      ),
    );
  }

  /// The whole song on one page; the part being sung is highlighted.
  Widget _allLyrics(SongDetail d, List<SongPart> parts) {
    final highlight = _isCurrent && parts.any((p) => p.time != null);
    return NotificationListener<UserScrollNotification>(
      onNotification: (_) {
        _manualScrollUntil = DateTime.now().add(const Duration(seconds: 5));
        return false;
      },
      child: SingleChildScrollView(
        controller: _allScroll,
        padding: EdgeInsets.fromLTRB(14, 12, 14, 32 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          children: [
            for (var i = 0; i < parts.length; i++)
              _AllPart(
                key: _partKeys.putIfAbsent(i, GlobalKey.new),
                detail: d,
                part: parts[i],
                mode: _repo.lyricsMode,
                scale: _repo.textScale,
                state: !highlight
                    ? _PartState.normal
                    : i == _part
                        ? _PartState.current
                        : _PartState.dim,
                onTap: () => _goPart(i, seek: true),
              ),
          ],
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
              onPressed: _part > 0 ? () => _goPart(_part - 1, seek: true) : null,
              icon: const Icon(Icons.chevron_left)),
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _partLabel(parts),
              const SizedBox(height: 2),
              const Text('Lyrics only · swipe to change part', style: TextStyle(color: NcColors.sky, fontSize: 12)),
            ]),
          ),
          IconButton(
              color: Colors.white,
              onPressed: _part < parts.length - 1 ? () => _goPart(_part + 1, seek: true) : null,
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
                            textAlign: TextAlign.center, style: const TextStyle(color: NcColors.sky, fontSize: 12))),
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
                          value: value,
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
                            textAlign: TextAlign.center, style: const TextStyle(color: NcColors.sky, fontSize: 12))),
                  ],
                );
              },
            ),
            Row(
              children: [
                IconButton(
                    color: Colors.white,
                    onPressed: _part > 0 ? () => _goPart(_part - 1, seek: true) : null,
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
                          style: const TextStyle(color: NcColors.sky, fontSize: 11.5)),
                  ]),
                ),
                IconButton(
                    color: Colors.white,
                    onPressed: _part < parts.length - 1 ? () => _goPart(_part + 1, seek: true) : null,
                    icon: const Icon(Icons.skip_next_rounded)),
                const SizedBox(width: 4),
                SizedBox(
                  width: 56,
                  height: 56,
                  child: loading
                      ? const Padding(
                          padding: EdgeInsets.all(14), child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white))
                      : IconButton.filled(
                          style: IconButton.styleFrom(backgroundColor: NcColors.blue, foregroundColor: Colors.white),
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

/// Lines of one part as text widgets, for the chosen display (नेपाली / both / English).
List<Widget> _lyricLines(SongSection sec, String mode, double base) {
  final lines = visibleLines(sec, mode);
  final showDivider = lines.any((l) => l.type == 'np') && lines.any((l) => l.type == 'ro');
  final out = <Widget>[];
  var sawRoman = false;
  for (final l in lines) {
    if (showDivider && l.type == 'ro' && !sawRoman && out.isNotEmpty) {
      sawRoman = true;
      out.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(width: 60, height: 1, color: Colors.white24),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('✝', style: TextStyle(color: NcColors.gold))),
          Container(width: 60, height: 1, color: Colors.white24),
        ]),
      ));
    }
    out.add(Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Text(l.text, textAlign: TextAlign.center, style: _lineStyle(l.type, base)),
    ));
  }
  return out;
}

TextStyle _lineStyle(String type, double base) {
  switch (type) {
    case 'np':
      return TextStyle(color: Colors.white, fontSize: base, fontWeight: FontWeight.w700, height: 1.35);
    case 'ro':
      return TextStyle(color: NcColors.sky, fontSize: base * .66, fontStyle: FontStyle.italic, height: 1.45);
    case 'en':
      return TextStyle(color: const Color(0xFFFFE2B8), fontSize: base * .72, height: 1.4);
    default:
      return TextStyle(color: Colors.white, fontSize: base * .85, fontWeight: FontWeight.w600, height: 1.4);
  }
}

/// One slide (Slides view).
class _PartView extends StatelessWidget {
  const _PartView({required this.detail, required this.part, required this.scale, required this.mode});
  final SongDetail detail;
  final SongPart part;
  final double scale;
  final String mode;

  @override
  Widget build(BuildContext context) {
    final sec = detail.sections[part.section];
    final base = 25.0 * scale;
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
            if (part.info)
              Text(sec.text, style: TextStyle(color: Colors.white, fontSize: 16 * scale, height: 1.5))
            else
              ..._lyricLines(sec, mode, base),
          ],
        ),
      ),
    );
  }
}

enum _PartState { normal, current, dim }

/// One part in the All lyrics view.
class _AllPart extends StatelessWidget {
  const _AllPart({
    super.key,
    required this.detail,
    required this.part,
    required this.mode,
    required this.scale,
    required this.state,
    required this.onTap,
  });

  final SongDetail detail;
  final SongPart part;
  final String mode;
  final double scale;
  final _PartState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sec = detail.sections[part.section];
    final current = state == _PartState.current;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: state == _PartState.dim ? .45 : 1,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: part.time != null ? onTap : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              decoration: BoxDecoration(
                color: current ? Colors.white.withValues(alpha: .09) : Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: current ? NcColors.gold.withValues(alpha: .8) : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: part.info ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                children: [
                  Text(part.label.toUpperCase(),
                      style: const TextStyle(color: NcColors.gold, letterSpacing: 2, fontWeight: FontWeight.w700, fontSize: 12)),
                  const SizedBox(height: 8),
                  if (part.info)
                    Text(sec.text, style: TextStyle(color: Colors.white, fontSize: 15 * scale, height: 1.5))
                  else
                    ..._lyricLines(sec, mode, 21.0 * scale),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
