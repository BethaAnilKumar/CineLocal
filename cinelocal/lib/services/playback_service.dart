import 'dart:io';
import 'package:flutter/foundation.dart';

import 'package:file_picker/file_picker.dart';
import 'settings_service.dart';

class PlaybackService {
  final SettingsService _settings;

  PlaybackService(this._settings);

  Future<void> playVideo(String path) async {
    if (!Platform.isWindows) return;

    final settings = _settings.settings;
    if (settings.rememberLastPlayer &&
        settings.lastPlayerPath != null &&
        settings.lastPlayerPath!.isNotEmpty) {
      try {
        await Process.start(settings.lastPlayerPath!, [path]);
        return;
      } catch (e) {
        debugPrint("Error launching custom player: $e");
        // Fallback to default
      }
    }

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
      await Process.start('rundll32.exe', ['shell32.dll,OpenAs_RunDLL', path]);
    } catch (e) {
      debugPrint("Error opening 'Open With' dialog: $e");
    }
  }

  Future<void> pickPlayer(String path) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      dialogTitle: 'Select Video Player Executable',
      type: FileType.custom,
      allowedExtensions: ['exe'],
    );

    if (result != null && result.files.single.path != null) {
      final playerPath = result.files.single.path!;

      // Save if remember is on (or just save it as last used anyway?)
      // Prompt says: "Remember Last Player" implies we persist specific choice.
      // If the toggle is ON, we should save.
      if (_settings.settings.rememberLastPlayer) {
        await _settings.setLastPlayerPath(playerPath);
      }

      try {
        await Process.start(playerPath, [path]);
      } catch (e) {
        debugPrint("Error launching picked player: $e");
      }
    }
  }
}
