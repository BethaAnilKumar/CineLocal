import 'package:flutter/foundation.dart';
import '../models/settings_model.dart';
import 'storage_service.dart';

class SettingsService extends ChangeNotifier {
  static const String _fileName = 'settings.json';
  final StorageService _storage;

  SettingsModel _settings = SettingsModel();

  SettingsService(this._storage);

  SettingsModel get settings => _settings;
  List<String> get folders => _settings.libraryFolders;
  String? get tmdbApiKey => _settings.tmdbApiKey;

  Future<void> loadSettings() async {
    final json = await _storage.readJson(_fileName);
    if (json != null) {
      try {
        _settings = SettingsModel.fromJson(json);
      } catch (e) {
        debugPrint("Error parsing settings, resetting to default: $e");
        _settings = SettingsModel();
      }
    }
    notifyListeners();
  }

  Future<void> _save() async {
    await _storage.writeJson(_fileName, _settings.toJson());
    notifyListeners();
  }

  Future<void> addFolder(String path) async {
    if (!_settings.libraryFolders.contains(path)) {
      _settings = _settings.copyWith(
        libraryFolders: [..._settings.libraryFolders, path],
      );
      await _save();
    }
  }

  Future<void> removeFolder(String path) async {
    final newFolders = List<String>.from(_settings.libraryFolders)
      ..remove(path);
    _settings = _settings.copyWith(libraryFolders: newFolders);
    await _save();
  }

  Future<void> setTmdbApiKey(String? key) async {
    _settings = _settings.copyWith(tmdbApiKey: key);
    await _save();
  }

  Future<void> setRememberLastPlayer(bool value) async {
    _settings = _settings.copyWith(rememberLastPlayer: value);
    await _save();
  }

  Future<void> setLastPlayerPath(String path) async {
    _settings = _settings.copyWith(lastPlayerPath: path);
    await _save();
  }
}
