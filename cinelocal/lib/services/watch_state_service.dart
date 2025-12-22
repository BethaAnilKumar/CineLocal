import 'package:flutter/foundation.dart';
import 'storage_service.dart';

class WatchStateService extends ChangeNotifier {
  static const String _fileName = 'watch_state.json';
  final StorageService _storage;

  Set<String> _watchedPaths = {};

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
