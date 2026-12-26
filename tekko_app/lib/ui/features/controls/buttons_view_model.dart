// Remembers which side buttons have answered.

import '../../../domain/models/phone_button.dart';
import '../../core/watch_view_model.dart';

class ButtonsViewModel extends WatchViewModel<Set<PhoneButton>> {
  ButtonsViewModel(super.platform);

  bool hasPressed(PhoneButton button) => reading?.contains(button) ?? false;
  bool get allPressed => reading?.length == PhoneButton.values.length;

  @override
  Future<bool> open() async {
    // So the screen only goes off because the button was pressed.
    await platform.keepAwake(enabled: true);
    await platform.watchButtons();
    return true;
  }

  @override
  Future<Set<PhoneButton>> read() => platform.pressedButtons();

  @override
  Future<void> close() async {
    await platform.keepAwake(enabled: false);
    await platform.stopButtons();
  }
}
