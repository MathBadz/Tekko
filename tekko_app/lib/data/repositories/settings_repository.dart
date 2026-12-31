// Holds the app's settings, saved as one JSON file.

import 'package:flutter/foundation.dart';

import '../../domain/legal/legal_document.dart';
import '../../domain/models/app_settings.dart';
import '../services/json_file.dart';

class SettingsRepository extends ChangeNotifier {
  SettingsRepository({required String directory})
    : _file = JsonFile(directory, 'settings.json');

  final JsonFile _file;
  AppSettings _settings = const AppSettings();

  AppSettings get settings => _settings;

  /// Whether the terms as they are now have been agreed to.
  bool get hasAgreed => _settings.acceptedTerms >= LegalConfig.version;

  Future<void> load() async {
    await _file.read((json) => _settings = AppSettings.fromJson(json));
    notifyListeners();
  }

  void setTheme(ThemeChoice theme) => _update(_settings.copyWith(theme: theme));

  void setShopName(String name) =>
      _update(_settings.copyWith(shopName: name.trim()));

  void acceptTerms() =>
      _update(_settings.copyWith(acceptedTerms: LegalConfig.version));

  void _update(AppSettings settings) {
    _settings = settings;
    notifyListeners();
    _file.write(settings.toJson());
  }

  /// Completes once every change so far is on disk.
  @visibleForTesting
  Future<void> flush() => _file.flush();
}
