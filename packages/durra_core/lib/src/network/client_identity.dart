import '../helpers/app_info.dart';

/// Headers that name the client on every request (technique §5.7, handoff "Every request").
class ClientIdentity {
  ClientIdentity._();

  static Map<String, String> get headers => {
    'X-Client': 'mobile',
    'X-App-Platform': AppInfo.platform,
    'X-App-Version': ?AppInfo.wireVersion, // left off while unknown (§7.6)
  };
}
