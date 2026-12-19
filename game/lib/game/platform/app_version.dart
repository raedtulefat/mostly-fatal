import 'app_version_stub.dart'
    if (dart.library.html) 'app_version_web.dart'
    if (dart.library.io) 'app_version_io.dart';

Future<String?> getAppVersion() => getAppVersionImpl();
