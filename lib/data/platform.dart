import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Turns the screen wake lock on or off. Overridden in tests.
final wakelockProvider = Provider<Future<void> Function(bool)>(
  (ref) => (on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } on Exception {
      // Keeping the screen on is a convenience; scoring works without it.
    }
  },
);

typedef ShareContent = Future<void> Function({
  String? text,
  Uint8List? png,
  Rect? origin,
});

/// Opens the system share sheet. Overridden in tests.
final shareProvider = Provider<ShareContent>(
  (ref) => ({text, png, origin}) async {
    await SharePlus.instance.share(
      ShareParams(
        text: text,
        files: png == null
            ? null
            : [XFile.fromData(png, mimeType: 'image/png')],
        fileNameOverrides: png == null ? null : ['scores.png'],
        sharePositionOrigin: origin,
      ),
    );
  },
);
