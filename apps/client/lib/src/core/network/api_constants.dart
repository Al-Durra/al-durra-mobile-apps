/// Every customer endpoint, relative to `{API_BASE_URL}/api/v1` (technique §5.6).
/// Path segments typed by people or taken from data are encoded here.
abstract final class ApiConstants {
  // App
  static const config = '/config';
  static const guestToken = '/guest-token';
  static const home = '/home';

  // Catalogue
  static const categories = '/categories';
  static const brands = '/brands';
  static const products = '/products';
  static String product(String slug) => '/products/${Uri.encodeComponent(slug)}';
  static String productReviews(String slug) => '${product(slug)}/reviews';
  static String productReview(String slug) => '${product(slug)}/review';

  // Cart and wishlist
  static const cart = '/cart';
  static const cartItems = '/cart/items';
  static String cartItem(int lineId) => '/cart/items/$lineId';
  static const cartPromotion = '/cart/promotion';
  static const wishlist = '/wishlist';
  static String wishlistToggle(String slug) => '/wishlist/${Uri.encodeComponent(slug)}';

  // Auth
  static const authCode = '/auth/code';
  static const authCodeVerify = '/auth/code/verify';
  static const register = '/auth/register';
  static const login = '/auth/login';
  static const firebase = '/auth/firebase';
  static const twoFactorSignIn = '/auth/two-factor';
  static const logout = '/auth/logout';
  static const passwordEmail = '/auth/password/email';
  static const passwordReset = '/auth/password/reset';

  // Account
  static const me = '/me';
  static const meCode = '/me/code';
  static const meCodeVerify = '/me/code/verify';
  static const mePhone = '/me/phone';
  static const meEmail = '/me/email';
  static const mePendingEmail = '/me/email/pending';
  static const meEmailVerification = '/me/email/verification';
  static const mePassword = '/me/password';
  static const meFirstPassword = '/me/password/first';
  static const meTwoFactor = '/me/two-factor';
  static const meTwoFactorConfirm = '/me/two-factor/confirm';
  static const meRecoveryCodes = '/me/two-factor/recovery-codes';
  static const meSocial = '/me/social';
  static const meDevices = '/me/devices';
  static String meDevice(String token) => '/me/devices/${Uri.encodeComponent(token)}';
  static const addresses = '/addresses';
  static String address(int id) => '/addresses/$id';
  static String addressDefault(int id) => '/addresses/$id/default';

  // Checkout and orders
  static const checkout = '/checkout';
  static const orders = '/orders';
  static String order(String reference) => '/orders/${Uri.encodeComponent(reference)}';
  static String orderCancel(String reference) => '${order(reference)}/cancel';
  static String orderReorder(String reference) => '${order(reference)}/reorder';

  // Store pages
  static const faqs = '/faqs';
  static const policies = '/policies';
  static String policy(String slug) => '/policies/${Uri.encodeComponent(slug)}';
  static const branches = '/branches';
  static const about = '/about';
  static const contact = '/contact';
}
