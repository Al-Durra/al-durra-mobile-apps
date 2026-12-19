/// Storage keys and fixed numbers (technique §2).
///
/// Privacy (BUILD-PLAN §8.1): only the driver's token and the two settings
/// are ever stored. Customer details live in memory only.
abstract final class ConstantManager {
  static const appName = 'Al Durra Driver';

  // SecureStorage (credentials only).
  static const tokenKey = 'driver_token';

  // CacheStorage (settings only).
  static const themeModeKey = 'theme_mode';
  static const localeKey = 'locale';
  static const installedKey = 'installed';

  /// The handoff's photo limit.
  static const maxPhotoBytes = 8 * 1024 * 1024;
  static const failedNoteMax = 500;

  /// The swipe confirms past this share of the track (6.3 H).
  static const swipeThreshold = 0.85;
}
