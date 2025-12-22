import 'package:flutter/foundation.dart';
import 'storage_service.dart';

class WatchStateService extends ChangeNotifier {
  static const String _fileName = 'watch_state.json';
  final StorageService _storage;

  // Set of paths that are watched
  // Or Map<String, bool>?
  // Prompt: "Watched / Unwatched ... Resume watching? ... No timestamp tracking".
  // Wait "Resume watching" implies timestamp?
  // "Resume watching ... No timestamp tracking" is contradictory?
  // Ah, "No timestamp tracking" probably means we don't save "14:20".
  // But "Resume watching" implies we technically can?
  // Maybe "Resume watching" in the prompt just means "Resume from where you left off" which implies timestamp.
  // But "No timestamp tracking" is explicit.
  // Let's re-read: "Resume watching ... No timestamp tracking".
  // Maybe it means "Mark as watching"?
  // Or maybe user meant "Resume" in the sense of "Continue watching the series" (Next episode)?
  // Given "Per movie / per episode", maybe it tracks progress?
  // I will stick to simple Watched/Unwatched boolean for now, as "No timestamp" suggests we can't really resume a video file position unless the external player handles it (which we can't control).
  // So "Resume" likely applies to TV Shows (resume next episode).

  Set<String> _watchedPaths = {};
  // We identify by Path usually.
  // If user moves file, state is lost. That's acceptable for "Local-first, lightweight".

  WatchStateService(this._storage);

  Future<void> init() async {
    final json = await _storage.readJson(_fileName);
    if (json != null && json is List) {
      _watchedPaths = Set<String>.from(json.map((e) => e.toString()));
    }
  }

  bool isWatched(String path) {
    return _watchedPaths.contains(path);
  }

  Future<void> toggleWatched(String path) async {
    if (_watchedPaths.contains(path)) {
      _watchedPaths.remove(path);
    } else {
      _watchedPaths.add(path);
    }
    notifyListeners();
    await _save();
  }

  Future<void> setWatched(String path, bool watched) async {
    if (watched) {
      if (_watchedPaths.add(path)) {
        notifyListeners();
        await _save();
      }
    } else {
      if (_watchedPaths.remove(path)) {
        notifyListeners();
        await _save();
      }
    }
  }

  Future<void> _save() async {
    await _storage.writeJson(_fileName, _watchedPaths.toList());
  }
}
