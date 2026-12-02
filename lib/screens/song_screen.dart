import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';

/// Lyrics of one song: buttons for each part (verse / chorus / info) and
/// swipe left / right between parts. Works offline.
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

  @override
  void initState() {
    super.initState();
    SongRepository.instance.countView(widget.songId);
  }

  @override
  void dispose() {
    _pages.dispose();
    _chipScroll.dispose();
    super.dispose();
  }

  void _goTo(int i) {
    _pages.animateToPage(i, duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
  }

  void _onPage(int i) {
    setState(() => _part = i);
    final ctx = _chipKeys[i]?.currentContext;
    if (ctx != null) Scrollable.ensureVisible(ctx, alignment: .5, duration: const Duration(milliseconds: 250));
  }

  @override
  Widget build(BuildContext context) {
    final repo = SongRepository.instance;
    final d = repo.detail(widget.songId);
    if (d == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('This song is no longer available.')));
    }
    final parts = d.parts;
    final song = d.song;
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
                      onTap: () => _goTo(i),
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
              // position + (Phase 3) player
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: .25)),
                  child: Row(
                    children: [
                      IconButton(
                        color: Colors.white,
                        onPressed: _part > 0 ? () => _goTo(_part - 1) : null,
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(parts.isEmpty ? '' : '${parts[_part].label} · ${_part + 1} of ${parts.length}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text(
                              song.mp3 ? '♫ Music player comes in the next test build' : 'Lyrics only · swipe to change part',
                              style: const TextStyle(color: NcColors.lavender, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        color: Colors.white,
                        onPressed: _part < parts.length - 1 ? () => _goTo(_part + 1) : null,
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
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
