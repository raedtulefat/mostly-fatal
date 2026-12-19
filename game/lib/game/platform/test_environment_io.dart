import 'dart:io';

bool get isFlutterTestImpl => Platform.environment.containsKey('FLUTTER_TEST');
