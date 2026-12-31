// The shape of the legal texts, and which version people have to agree to.

abstract final class LegalConfig {
  /// Raise when a change matters enough to ask people to agree again.
  static const version = 1;

  static const updated = '31 December 2026';
}

class LegalSection {
  const LegalSection(this.heading, this.paragraphs);

  final String heading;
  final List<String> paragraphs;
}

class LegalDocument {
  const LegalDocument(this.title, this.sections);

  final String title;
  final List<LegalSection> sections;
}
