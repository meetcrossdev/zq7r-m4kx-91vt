import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState;
import 'package:just_audio_background/just_audio_background.dart';

import 'diagnostics.dart';
import 'notifications.dart';
import 'player.dart';
import 'repository.dart';
import 'screens/home_screen.dart';
import 'screens/more_screen.dart';
import 'screens/search_screen.dart';
import 'screens/song_screen.dart';
import 'screens/top_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initBackgroundAudio();
  SystemChrome.setSystemUIOverlayStyle(lightStatusBar);
  PlayerService.instance.onBackgroundDenied = () => messengerKey.currentState?.showSnackBar(
        const SnackBar(
          content: Text("Music won't play in the background unless you allow notifications."),
          duration: Duration(seconds: 8),
          action: SnackBarAction(label: 'Allow', onPressed: Notifications.openSettings),
        ),
      );
  SongRepository.instance.init();
  runApp(const NcsApp());
}

/// Music keeps playing with the screen off, with controls in the notification bar
/// and on the lock screen. If the full setup fails, a simpler one is tried; what
/// happened is shown in More > About.
Future<void> _initBackgroundAudio() async {
  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.meetcross.nepalichristiansongs.audio',
      androidNotificationChannelName: 'Music',
      androidNotificationOngoing: true,
      androidNotificationIcon: 'drawable/ic_stat_music',
    ).timeout(const Duration(seconds: 12));
    Diagnostics.backgroundPlayer = 'OK';
    return;
  } catch (e) {
    Diagnostics.backgroundPlayer = 'Setup 1 failed: $e';
  }
  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.meetcross.nepalichristiansongs.music',
      androidNotificationChannelName: 'Music',
    ).timeout(const Duration(seconds: 12));
    Diagnostics.backgroundPlayer += '\nSetup 2: OK';
  } catch (e) {
    Diagnostics.backgroundPlayer += '\nSetup 2 failed: $e';
  }
}

/// Shows messages on top of whatever screen is open.
final messengerKey = GlobalKey<ScaffoldMessengerState>();

class NcsApp extends StatelessWidget {
  const NcsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nepali Christian Songs',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messengerKey,
      theme: buildTheme(),
      home: const HomeShell(),
    );
  }
}

/// Bottom tabs: Home, Search, Top Views, More.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ps = PlayerService.instance;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      ps.appHidden(); // no notifications allowed: music stops when the app is not on screen
    } else if (state == AppLifecycleState.resumed) {
      ps.refreshBackground(); // maybe turned on in the phone's settings
    }
  }

  void _goTo(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(0); // back button: first go to Home, then leave the app
      },
      child: Scaffold(
        body: IndexedStack(
          index: _tab,
          children: [
            HomeScreen(onSearch: () => _goTo(1)),
            const SearchScreen(),
            const TopScreen(),
            const MoreScreen(),
          ],
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MiniPlayer(),
            NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: _goTo,
              destinations: const [
                NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
                NavigationDestination(icon: Icon(Icons.search), selectedIcon: Icon(Icons.search), label: 'Search'),
                NavigationDestination(icon: Icon(Icons.trending_up), selectedIcon: Icon(Icons.trending_up), label: 'Top Views'),
                NavigationDestination(icon: Icon(Icons.menu), selectedIcon: Icon(Icons.menu), label: 'More'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Small player above the tabs while a song is playing.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final ps = PlayerService.instance;
    return ListenableBuilder(
      listenable: ps,
      builder: (context, _) {
        final d = ps.current;
        if (d == null) return const SizedBox.shrink();
        final playing = ps.player.playing && ps.player.processingState != ProcessingState.completed;
        return Material(
          color: NcColors.deep,
          child: InkWell(
            onTap: () {
              if (SongRepository.instance.detail(d.song.id) == null) return;
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => SongScreen(songId: d.song.id)));
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StreamBuilder<Duration>(
                  stream: ps.player.positionStream,
                  builder: (context, snap) {
                    final total = ps.player.duration?.inMilliseconds ?? 0;
                    final pos = snap.data?.inMilliseconds ?? 0;
                    return LinearProgressIndicator(
                      value: total > 0 ? (pos / total).clamp(0.0, 1.0).toDouble() : 0.0,
                      minHeight: 2,
                      backgroundColor: Colors.white12,
                      color: NcColors.gold,
                    );
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
                  child: Row(
                    children: [
                      const Icon(Icons.music_note_rounded, color: NcColors.gold, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(d.song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      ),
                      if (ps.loadingSong)
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                              width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                        )
                      else
                        IconButton(
                          color: Colors.white,
                          icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                          onPressed: () => playing ? ps.pause() : ps.play(d, ps.currentLang!),
                        ),
                      IconButton(
                        color: Colors.white70,
                        tooltip: 'Close',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: ps.stop,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
