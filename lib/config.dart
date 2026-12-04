/// Values passed in by the GitHub build (--dart-define=...).
library;

/// App version shown in More > About (keep the same as `version:` in pubspec.yaml).
const String kAppVersion = '1.0.0';

/// GitHub build number.
const String kBuild = String.fromEnvironment('BUILD', defaultValue: 'dev');

/// App key for the website API (GitHub secret NCS_API_KEY - never in the code).
const String kApiKey = String.fromEnvironment('API_KEY');

/// Website folder that holds api/, lyrics/ and mp3/.
const String kSiteBase = String.fromEnvironment('API_BASE', defaultValue: 'https://new.nepalichristiansongs.net/songs/');

const List<String> kLanguages = ['nepali', 'english', 'hindi'];
const Map<String, String> kLanguageNames = {'nepali': 'नेपाली  Nepali', 'english': 'English', 'hindi': 'हिन्दी  Hindi'};

/// Lyrics display choices (English = Nepali words in English letters).
const Map<String, String> kLyricsModes = {
  'np': 'नेपाली only',
  'both': 'नेपाली + English',
  'ro': 'English only',
};
