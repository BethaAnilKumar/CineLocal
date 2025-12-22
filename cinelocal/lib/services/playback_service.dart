import 'dart:io';
import 'package:flutter/foundation.dart';

class PlaybackService {
  Future<void> playVideo(String path) async {
    if (!Platform.isWindows) return;

    try {
      // Use explorer to open the file with default association
      await Process.start('explorer', [path]);
    } catch (e) {
      debugPrint("Error launching video: $e");
    }
  }

  Future<void> openWith(String path) async {
    if (!Platform.isWindows) return;

    try {
      // Open "Open With" dialog
      // rundll32.exe shell32.dll,OpenAs_RunDLL <path>
      await Process.start('rundll32.exe', ['shell32.dll,OpenAs_RunDLL', path]);
    } catch (e) {
      debugPrint("Error opening 'Open With' dialog: $e");
    }
  }
}
