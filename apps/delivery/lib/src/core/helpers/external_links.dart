import 'package:durra_ui/durra_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Phone, WhatsApp, email and map links, opened outside the app.
abstract final class ExternalLinks {
  static Future<void> _open(Uri uri) async {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication).catchError((_) => false);
    if (!opened) MessageUtils.showSnackBar('errors.generic', type: MessageType.error);
  }

  static Future<void> call(String phone) => _open(Uri(scheme: 'tel', path: phone.replaceAll(' ', '')));

  /// `wa.me` wants the number without `+` or spaces.
  static Future<void> whatsapp(String number, {String? message}) =>
      _open(Uri.https('wa.me', '/${number.replaceAll(RegExp(r'[^0-9]'), '')}', {'text': ?message}));

  static Future<void> email(String address, {String? subject}) => _open(
    Uri(scheme: 'mailto', path: address, query: subject == null ? null : 'subject=${Uri.encodeComponent(subject)}'),
  );

  static Future<void> web(String url) => _open(Uri.parse(url));

  /// Google Maps directions to the pin, or to the address text without one (BUILD-PLAN §8.2).
  static Future<void> googleMaps({double? lat, double? lng, required String address}) => _open(
    Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': lat != null && lng != null ? '$lat,$lng' : address,
    }),
  );

  /// Waze: navigate to the pin, or search the address text.
  static Future<void> waze({double? lat, double? lng, required String address}) => _open(
    Uri.https(
      'waze.com',
      '/ul',
      lat != null && lng != null ? {'ll': '$lat,$lng', 'navigate': 'yes'} : {'q': address, 'navigate': 'yes'},
    ),
  );
}
