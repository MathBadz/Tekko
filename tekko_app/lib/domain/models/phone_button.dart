// The side buttons an app can notice being pressed.

enum PhoneButton {
  volumeUp('Volume up'),
  volumeDown('Volume down'),
  power('Power');

  const PhoneButton(this.label);

  final String label;
}
