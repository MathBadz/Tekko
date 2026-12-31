// The choices a person makes about the app itself.

enum ThemeChoice {
  system('System'),
  light('Light'),
  dark('Dark');

  const ThemeChoice(this.label);

  final String label;
}

class AppSettings {
  const AppSettings({
    this.theme = ThemeChoice.system,
    this.shopName = '',
    this.acceptedTerms = 0,
  });

  factory AppSettings.fromJson(Map<String, Object?> json) => AppSettings(
    theme: ThemeChoice.values.asNameMap()[json['theme']] ?? ThemeChoice.system,
    shopName: json['shopName'] as String? ?? '',
    acceptedTerms: json['acceptedTerms'] as int? ?? 0,
  );

  final ThemeChoice theme;

  /// Put on shared reports. Empty leaves it out.
  final String shopName;

  /// The version of the terms last agreed to, or 0 before the first time.
  final int acceptedTerms;

  AppSettings copyWith({
    ThemeChoice? theme,
    String? shopName,
    int? acceptedTerms,
  }) => AppSettings(
    theme: theme ?? this.theme,
    shopName: shopName ?? this.shopName,
    acceptedTerms: acceptedTerms ?? this.acceptedTerms,
  );

  Map<String, Object?> toJson() => {
    'theme': theme.name,
    'shopName': shopName,
    'acceptedTerms': acceptedTerms,
  };
}
