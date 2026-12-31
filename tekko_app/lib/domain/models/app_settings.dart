// The choices a person makes about the app itself.

enum ThemeChoice {
  system('System'),
  light('Light'),
  dark('Dark');

  const ThemeChoice(this.label);

  final String label;
}

class AppSettings {
  const AppSettings({this.theme = ThemeChoice.system, this.shopName = ''});

  factory AppSettings.fromJson(Map<String, Object?> json) => AppSettings(
    theme: ThemeChoice.values.asNameMap()[json['theme']] ?? ThemeChoice.system,
    shopName: json['shopName'] as String? ?? '',
  );

  final ThemeChoice theme;

  /// Put on shared reports. Empty leaves it out.
  final String shopName;

  AppSettings copyWith({ThemeChoice? theme, String? shopName}) => AppSettings(
    theme: theme ?? this.theme,
    shopName: shopName ?? this.shopName,
  );

  Map<String, Object?> toJson() => {'theme': theme.name, 'shopName': shopName};
}
