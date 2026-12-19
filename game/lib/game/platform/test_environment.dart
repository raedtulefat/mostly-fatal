import 'test_environment_stub.dart'
    if (dart.library.io) 'test_environment_io.dart';

bool get isFlutterTest => isFlutterTestImpl;
