import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which view of the levels the learner is looking at — Today (the default)
/// or This week. The web's `useLevelsViewStore`
/// (components/contest/path/viewStore.ts): UI-only, kept for the visit, so
/// the choice holds while they open a level and come back, and set back to
/// Today by the header's mark and word, and by re-tapping Levels in the dock
/// while on Levels (MobileHeader.tsx, AppDock.tsx).
enum LevelsView { today, week }

class LevelsViewController extends Notifier<LevelsView> {
  @override
  LevelsView build() => LevelsView.today;

  void show(LevelsView view) {
    if (state != view) state = view;
  }

  /// Back to Today (the web's `setView('today')`).
  void today() => show(LevelsView.today);
}

final levelsViewProvider = NotifierProvider<LevelsViewController, LevelsView>(
  LevelsViewController.new,
);
