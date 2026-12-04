import 'package:flutter_test/flutter_test.dart';
import 'package:nepalichristiansongs/models.dart';

const _bundle = '''
{"version":"v1","songs":[
 {"id":"aadimaa thiye parmeshwor - b011 -mp3","title":"Aadimaa Thiye Parmeshwor","credits":"","code":"B011","kind":"Bhajan","number":"11","mp3":true,"rev":"1",
  "mp3_path":"mp3/nepali/x.mp3","timings":[[0,1],[21.8,2],[36.3,3],[55.7,2],[70,0]],"order":[1,2,3,2],
  "sections":[
   {"name":"Verse1","label":"Verse 1","type":"lyrics","lines":[{"t":"np","text":"आदिमा थिए परमेश्‍वर,"},{"t":"ro","text":"aadi-maa thiye parameshwor,"}]},
   {"name":"Chorus","label":"Chorus","type":"lyrics","lines":[{"t":"np","text":"हल्लेलूयाह"}]},
   {"name":"Verse2","label":"Verse 2","type":"lyrics","lines":[{"t":"np","text":"बुधवार वनस्पति"}]},
   {"name":"Verse6","label":"Verse 6","type":"lyrics","lines":[{"t":"np","text":"आदि-अन्त"}]},
   {"name":"Info","label":"Info","type":"info","text":"A note","html":"A note"},
   {"name":"End","type":"end"}]}],
 "latest":[{"id":"aadimaa thiye parmeshwor - b011 -mp3","date":"27 Nov 2026"},{"id":"gone","date":"1 Jan 2020"}],
 "christmas":[]}
''';

void main() {
  test('bundle parses songs, latest and parts in sung order', () {
    final b = Bundle.fromJsonString(_bundle);
    expect(b.songs.length, 1);
    expect(b.latest.length, 1, reason: 'entries for songs that are not in the bundle are dropped');
    final d = b.details.values.first;
    expect(d.parts.map((p) => p.label).toList(), ['Verse 1', 'Chorus', 'Verse 2', 'Chorus', 'Verse 6', 'Info']);
    expect(d.parts[1].time, 21.8);
    expect(d.parts.last.info, isTrue);
    expect(d.lyricsText.contains('हल्लेलूयाह'), isTrue);
  });

  test('song numbers are normalised', () {
    expect(normaliseCode('b11'), 'b011');
    expect(normaliseCode('C 5a'), 'c005a');
    expect(normaliseCode('hello'), isNull);
  });

  test('lyrics display choice keeps the right lines, never empty', () {
    final sec = SongSection(name: 'V1', label: 'Verse 1', type: 'lyrics', text: '', lines: const [
      SongLine('np', 'नेपाली'),
      SongLine('ro', 'nepali'),
    ]);
    expect(visibleLines(sec, 'np').map((l) => l.type), ['np']);
    expect(visibleLines(sec, 'ro').map((l) => l.type), ['ro']);
    expect(visibleLines(sec, 'both').length, 2);
    final onlyNp = SongSection(name: 'C', label: 'Chorus', type: 'lyrics', text: '', lines: const [SongLine('np', 'हल्लेलूयाह')]);
    expect(visibleLines(onlyNp, 'ro').length, 1, reason: 'falls back to what the song has');
  });
}
