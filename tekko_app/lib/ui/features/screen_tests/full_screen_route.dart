// Opens a test with the system bars hidden and restores them afterwards.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<T?> openFullScreen<T>(BuildContext context, Widget child) async {
  final navigator = Navigator.of(context);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  try {
    return await navigator.push(
      PageRouteBuilder<T>(pageBuilder: (_, _, _) => child),
    );
  } finally {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
}
