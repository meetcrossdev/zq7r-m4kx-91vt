/// Test-build information shown in More > About, so problems on a phone can be
/// read from the screen (there is no log access on the phone).
library;

class Diagnostics {
  /// How the background player (notification + lock screen controls) was set up.
  static String backgroundPlayer = 'not started';

  /// Last error when saving a song's music while it played (it then plays online only).
  static String? saveWhilePlaying;

  /// Last error reported by the player while playing.
  static String? playbackError;

  /// What the notification was last told (e.g. "ready, playing").
  static String notificationState = '-';
}
