// What the Settings page can do: remember choices and reach outside the app.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/check_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../data/services/platform_service.dart';
import '../../../domain/app_links.dart';
import '../../../domain/models/app_settings.dart';

class SettingsViewModel {
  SettingsViewModel({
    required PlatformService platform,
    required SettingsRepository settings,
    required CheckRepository checks,
  }) : _platform = platform,
       _settings = settings,
       _checks = checks;

  final PlatformService _platform;
  final SettingsRepository _settings;
  final CheckRepository _checks;

  /// Changes whenever anything on the page does.
  late final Listenable changes = Listenable.merge([_settings, _checks]);

  AppSettings get settings => _settings.settings;
  String? get appVersion => _checks.device.appVersion;
  int get savedChecks => _checks.history.length;

  void setTheme(ThemeChoice theme) => _settings.setTheme(theme);
  void setShopName(String name) => _settings.setShopName(name);
  void deletePastChecks() => _checks.clearHistory();

  /// Null when a mail app took the draft, else what to tell the person.
  Future<String?> sendFeedback() => _open(
    feedbackLink(
      appVersion: appVersion,
      deviceName: _checks.device.displayName,
      osLabel: _checks.device.osLabel,
    ),
    otherwise: 'No email app found. Write to ${AppLinks.feedbackEmail}',
  );

  Future<String?> openWebsite() => _open(
    AppLinks.website,
    otherwise: 'No browser found. Visit ${AppLinks.website}',
  );

  Future<String?> _open(String link, {required String otherwise}) async {
    try {
      await _platform.openLink(link);
      return null;
    } on HardwareUnavailable {
      return otherwise;
    }
  }
}
