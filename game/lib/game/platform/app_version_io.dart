import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:mostly_fatal/game/platform/test_environment.dart';

const String _kVersionAssetPath = 'assets/version.json';

Future<String?> getAppVersionImpl() async {
  if (isFlutterTest) {
    return null;
  }
  try {
    final raw = await rootBundle.loadString(_kVersionAssetPath);
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      return null;
    }
    final rawVersion = decoded['version'];
    final version = rawVersion?.toString().trim();
    if (version == null || version.isEmpty) {
      return null;
    }
    return version;
  } catch (_) {
    return null;
  }
}
