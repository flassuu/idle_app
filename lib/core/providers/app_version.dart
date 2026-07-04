import 'package:package_info_plus/package_info_plus.dart';

String _cachedVersion = '';
bool _cached = false;

Future<String> getAppVersion() async {
  if (_cached) return _cachedVersion;
  final info = await PackageInfo.fromPlatform();
  _cachedVersion = '${info.version}+${info.buildNumber}';
  _cached = true;
  return _cachedVersion;
}
