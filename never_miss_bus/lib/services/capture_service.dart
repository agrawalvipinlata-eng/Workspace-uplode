import 'dart:typed_data';

import 'package:screenshot/screenshot.dart';

/// Shared screenshot state used by the admin shell and Capture & Report screen.
/// Recording remains owned by flutter_screen_recording; this service only keeps
/// the current screenshot and the last exported recording path.
abstract final class CaptureService {
  static final ScreenshotController controller = ScreenshotController();
  static Uint8List? lastScreenshot;
  static String? lastRecordingPath;

  static Future<Uint8List?> captureCurrent({double pixelRatio = 1}) async {
    try {
      final Uint8List? image = await controller.capture(
        pixelRatio: pixelRatio,
      );
      lastScreenshot = image;
      return image;
    } catch (_) {
      return null;
    }
  }
}
