/// Storage keys and fixed numbers (technique §2).
abstract final class ConstantManager {
  static const appName = 'Al Durra';

  // SecureStorage (credentials only).
  static const tokenKey = 'customer_token';
  static const guestTokenKey = 'guest_token';

  // CacheStorage (settings only).
  static const themeModeKey = 'theme_mode';
  static const localeKey = 'locale';
  static const installedKey = 'installed';
  static const recentSearchesKey = 'recent_searches';

  static const recentSearchesMax = 8;
  static const searchDebounce = Duration(milliseconds: 300);

  /// The website's cap on one cart line (`CartService::MAX_QUANTITY`).
  static const maxLineQuantity = 10;

  /// "Only {count} left" shows at or below this stock (website `LOW_STOCK`).
  static const lowStock = 5;
}
