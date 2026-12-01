# Nepali Christian Songs - mobile app

Android and iPhone app for [nepalichristiansongs.net](https://nepalichristiansongs.net): lyrics in Nepali and romanised Nepali, mp3 with slides that follow the music, and offline listening.

Built with Flutter. The app reads its songs from the website's API, so songs added in the website's admin panel appear in the app automatically.

## Test builds

Every push to `main` builds an Android test app (GitHub Actions, about 5-8 minutes).

1. Open **Releases** (right side of the repo page) on your Android phone.
2. Tap the newest **Test build #N** and download the `.apk`.
3. Install it. The first time, Android asks to allow installing from your browser - allow it.

## Plan

| Phase | What |
|---|---|
| 0 | Setup: project and automatic builds |
| 1 | Website API |
| 2 | App basics: home, search, lyrics stored on the phone |
| 3 | Player: slides follow the mp3, background play, offline caching |
| 4 | My Library: downloads, favourites, playlists, storage settings |
| 5 | Finishing: icon, splash, projector mode |
| 6 | Google Play release |
| 7 | iPhone / App Store |
