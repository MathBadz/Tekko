// What Tekko reads, keeps, and sends.

import 'legal_document.dart';

const privacyPolicy = LegalDocument('Privacy policy', [
  LegalSection('In short', [
    'Tekko has no accounts, no ads and no tracking. What it records stays '
        'on your phone unless you share it.',
  ]),
  LegalSection('Saved on your phone', [
    'Your checks: the phone’s model and Android version, test results and '
        'readings, benchmark scores, and any job number or customer name you '
        'type. Tekko keeps the current check and up to 50 past ones.',
    'Your settings: the theme, the shop or technician name, and that you '
        'agreed to the terms.',
    'You can delete past checks in Settings. Uninstalling Tekko, or '
        'clearing its data, removes everything. Android cloud backup is turned '
        'off for Tekko, so none of this is copied to your Google account.',
  ]),
  LegalSection('Read by tests, not kept', [
    'Camera pictures and microphone recordings stay in memory and are '
        'thrown away when the test closes.',
    'The Wi-Fi test shows your network’s name, addresses and nearby '
        'networks, and the Bluetooth test shows nearby devices. Only summaries '
        'are saved, such as signal strength and how many devices were found.',
    'The SIM test saves the state of each slot, the network name and the '
        'signal. It never reads the phone number, IMEI or card number.',
    'The GPS test saves the number of satellites, the time to a fix and '
        'its accuracy, never your position.',
    'The NFC test notices a card or tag and reads nothing from it. Android '
        'does fingerprint and face checks, and Tekko only learns how the try '
        'went.',
  ]),
  LegalSection('Permissions', [
    'Tekko asks for the camera, microphone, location or nearby devices '
        'only when a test needs it. Android requires location to show Wi-Fi '
        'network names and to use GPS.',
    'You can take a permission back in your phone’s settings.',
  ]),
  LegalSection('What leaves your phone', [
    'The Wi-Fi test times connections to 1.1.1.1, a service run by '
        'Cloudflare, and to your router. No test results are sent, but as with '
        'any connection, the other end sees your network address.',
    'Sharing a report or phone details hands the text to the app you '
        'choose.',
    'Send feedback opens an email draft with the app version, phone model '
        'and Android version. You can change it, and nothing is sent until you '
        'send it.',
    'The Website button opens tekko-landing.vercel.app in your browser.',
  ]),
  LegalSection('The website', [
    'Tekko’s website uses no cookies and no analytics. It is hosted by '
        'Vercel and downloads come from GitHub, which keep their own server '
        'logs under their own policies.',
  ]),
  LegalSection('Contact and changes', [
    'Questions or requests: mathauricrosbadz@gmail.com',
    'If this policy changes in a way that matters, the app asks you to '
        'agree again.',
  ]),
]);
