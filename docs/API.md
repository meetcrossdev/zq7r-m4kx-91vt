# Website API (used by the app)

Base URL: `https://nepalichristiansongs.net/songs/api/` (test site: `https://new.nepalichristiansongs.net/songs/api/`)

All responses are JSON (UTF-8), gzip-compressed when asked for. Read-only except `view`.
`catalog`, `song`, `bundle`, `top` and `version` send an `ETag`; send it back as `If-None-Match` and the server answers **304** when nothing changed.

The API reads the same files the website uses, so anything done in the admin panel (add, edit, delete, restore) shows up here straight away.

`lang` is `nepali` (default), `english` or `hindi`. A song's `id` is its file name on the site, e.g. `aadimaa thiye parmeshwor - b011 -mp3`.

## GET `?r=version`
Cheap "is there anything new?" check.
```json
{"api":1,"langs":{"nepali":{"version":"0ac38e905bf971a0","count":1745,"mp3_count":899},"english":{...},"hindi":{...}}}
```
`version` changes whenever a song, the Latest Added list or the Christmas list changes.

## GET `?r=catalog&lang=nepali`
All songs on the site (without lyrics) in site order, plus Latest Added and Christmas. About 90 KB gzipped.
```json
{"lang":"nepali","version":"...","count":1745,"mp3_count":899,
 "songs":[{"id":"aadimaa thiye parmeshwor - b011 -mp3","title":"Aadimaa Thiye Parmeshwor","credits":"","code":"B011",
           "kind":"Bhajan","number":"11","mp3":true,"rev":"1583847114-11331"}],
 "latest":[{"id":"...","date":"30 Mar 2023"}],
 "christmas":["..."]}
```
`rev` changes when that song's lyrics change - the app re-downloads only songs whose `rev` changed and deletes songs that are no longer listed.

## GET `?r=song&lang=nepali&id=<id>`
```json
{"song":{"id":"...","title":"...","code":"B011","mp3":true,"rev":"...",
  "mp3_path":"mp3/nepali/aadimaa%20thiye%20parmeshwor%20-%20b011.mp3",
  "timings":[[0,1],[21.8,2],[36.3,3],[55.7,2],...,[156.3,0]],
  "order":[1,2,3,2,4,2,5,2,6],
  "sections":[
    {"name":"Verse1","label":"Verse 1","type":"lyrics","lines":[{"t":"np","text":"आदिमा थिए परमेश्‍वर,"},{"t":"ro","text":"aadi-maa thiye parameshwor,"}]},
    {"name":"Chorus","label":"Chorus","type":"lyrics","lines":[...]},
    {"name":"Info","label":"Info","type":"info","text":"...","html":"..."},
    {"name":"End","type":"end"}]}}
```
- mp3 URL = base site URL + `/songs/` + `mp3_path` (null when the song has no mp3).
- `timings`: `[seconds, section number]`; section numbers are 1-based positions in `sections`; `0` = end of song. Empty when there is no mp3. Ignore entries that point past the sections.
- `order`: the order the parts are sung in (also for songs without mp3) - used for the section buttons.
- Line types: `np` Devanagari, `ro` romanised, `en` English translation, `tx` other text (English/Hindi songs).
- Section types: `lyrics`, `info` (notes about the song), `chords` (placeholder, not shown), `end`.

## GET `?r=bundle&lang=nepali`
Every song with its full lyrics in one file, for offline use: `{"version","count","songs":[...song objects...],"latest","christmas"}`.
About 1 MB gzipped (5.7 MB unzipped) for Nepali. Built once per version and cached on the server.

## GET `?r=top&lang=nepali&limit=40`
`{"total_views":606151,"songs":[{"id":"...","views":20254}]}` - same numbers as Top Views on the website. `limit` 1-200.

## GET `?r=search&lang=nepali&q=words`
Search inside the lyrics (Nepali script or romanised). 2-100 characters. Not available for Hindi (empty result).
`{"q":"prem garchu","results":[{"id":"...","snippet":"... prabhu yeshu ma prem garchu sadhain"}]}`

## POST `?r=view` (form fields `lang`, `id`)
Counts one view in the website's Top Views. `{"ok":true}`; 404 for unknown songs.

## Errors
`{"error":"song not found"}` with status 400 / 404 / 405 / 500.
