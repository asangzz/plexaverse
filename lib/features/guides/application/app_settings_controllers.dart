import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/motion/app_haptics.dart';
import 'page_tour_controller.dart';

/// Settings → App → Vibration: this phone's haptics switch ([AppHaptics]).
class HapticsSettingController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    await AppHaptics.restore();
    return AppHaptics.enabled;
  }

  Future<void> set({required bool enabled}) async {
    state = AsyncData<bool>(enabled);
    await AppHaptics.setEnabled(enabled: enabled);
  }
}

final hapticsSettingProvider =
    AsyncNotifierProvider<HapticsSettingController, bool>(
      HapticsSettingController.new,
    );

/// Settings → App → Product guides → Replay: busy while the record clears.
class ReplayGuidesController extends Notifier<bool> {
  @override
  bool build() => false;

  /// True when the tours will play again.
  Future<bool> replay() async {
    if (state) return false;
    state = true;
    try {
      await ref.read(seenGuidesProvider.notifier).replayAll();
      return true;
    } on Object {
      return false;
    } finally {
      state = false;
    }
  }
}

final replayGuidesProvider = NotifierProvider<ReplayGuidesController, bool>(
  ReplayGuidesController.new,
);
