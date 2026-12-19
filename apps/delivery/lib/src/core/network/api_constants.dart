/// Every driver endpoint, relative to `{API_BASE_URL}/api/v1` (technique §5.6).
abstract final class ApiConstants {
  static const config = '/driver/config';
  static const login = '/driver/auth/login';
  static const logout = '/driver/auth/logout';
  static const me = '/driver/me';
  static const devices = '/driver/me/devices';

  static const orders = '/driver/orders';
  static String order(String reference) => '/driver/orders/${Uri.encodeComponent(reference)}';
  static String pickedUp(String reference) => '${order(reference)}/picked-up';
  static String outForDelivery(String reference) => '${order(reference)}/out-for-delivery';
  static String photo(String reference) => '${order(reference)}/photo';
  static String delivered(String reference) => '${order(reference)}/delivered';
  static String failed(String reference) => '${order(reference)}/failed';

  static const history = '/driver/history';
  static const cash = '/driver/cash';
  static const settlements = '/driver/settlements';
}
