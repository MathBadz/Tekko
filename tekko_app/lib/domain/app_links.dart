// Where the app sends people, and the email it drafts for feedback.

abstract final class AppLinks {
  static const feedbackEmail = 'mathauricrosbadz@gmail.com';
  static const website = 'https://tekko-landing.vercel.app';
}

/// A draft the sender can read and change before it goes anywhere.
String feedbackLink({
  required String? appVersion,
  required String deviceName,
  required String osLabel,
}) {
  final app = appVersion == null ? 'Tekko' : 'Tekko $appVersion';
  // Built by hand: Uri would write spaces as "+", which mail apps show as is.
  String encode(String text) => Uri.encodeComponent(text);
  return 'mailto:${AppLinks.feedbackEmail}'
      '?subject=${encode('$app feedback')}'
      '&body=${encode('\n\n--\n$app\n$deviceName, $osLabel')}';
}
