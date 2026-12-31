// What may be done with the app and its code.

import 'legal_document.dart';

const tekkoLicence = LegalDocument('Tekko licence', [
  LegalSection('Copyright', ['Copyright © 2026 Tekko. All rights reserved.']),
  LegalSection('What is allowed', [
    'You may use official releases of the app and read its source code.',
    'You may not copy, change, publish, sell or redistribute the app or '
        'its code without written permission. GitHub’s terms still let others '
        'view and fork a public repository there.',
  ]),
  LegalSection('Other people’s work', [
    'Flutter, the fonts and other third-party parts keep their own '
        'licences, listed under Open-source licences.',
  ]),
]);
