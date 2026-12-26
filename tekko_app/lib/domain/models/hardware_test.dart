// Catalogue of hardware tests. Adding a test means adding an entry here.

enum TestGroup {
  screen('Screen'),
  sound('Sound'),
  wireless('Wi-Fi and Bluetooth'),
  hardware('Memory and storage'),
  power('Power');

  const TestGroup(this.label);

  final String label;
}

enum HardwareTest {
  pixels(TestGroup.screen, 'Pixels and colour', 'Dead pixels, tint, burn-in'),
  touch(TestGroup.screen, 'Touch coverage', 'Every part of the glass responds'),
  multiTouch(TestGroup.screen, 'Multi-touch', 'Several fingers at once'),
  refreshRate(TestGroup.screen, 'Refresh rate', 'Measured frame timing'),
  speakers(TestGroup.sound, 'Speakers', 'Left, right, and full range'),
  earpiece(TestGroup.sound, 'Earpiece', 'The speaker used for calls'),
  microphone(TestGroup.sound, 'Microphone', 'Record and play back'),
  audioLoop(
    TestGroup.sound,
    'Speaker to mic loop',
    'Checks both automatically',
  ),
  vibration(TestGroup.sound, 'Vibration', 'Motor strength and rattle'),
  wifi(TestGroup.wireless, 'Wi-Fi', 'Signal, latency, and loss'),
  bluetooth(TestGroup.wireless, 'Bluetooth', 'Radio and nearby devices'),
  ram(TestGroup.hardware, 'RAM', 'Writes patterns and reads them back'),
  storage(TestGroup.hardware, 'Storage', 'Saves data and checks every byte'),
  battery(TestGroup.power, 'Battery', 'Health, drain, and heat under load');

  const HardwareTest(this.group, this.label, this.summary);

  final TestGroup group;
  final String label;
  final String summary;

  static List<HardwareTest> inGroup(TestGroup group) =>
      values.where((test) => test.group == group).toList(growable: false);
}
