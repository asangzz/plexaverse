import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/auth_gate.dart';
import '../data/seen_guides_repositories.dart';
import '../domain/page_tours.dart';

/// The tours this account has played. A failed read is "none known" for the
/// app's purposes only in that NO tour starts (see [PageTourHost]): a tour
/// replayed by a blip would be worse than one missed.
class SeenGuidesController extends AsyncNotifier<Set<String>> {
  /// Watches the auth gate, as the preferences do, so a sign-out drops one
  /// account's record before the next account signs in on this phone.
  @override
  Future<Set<String>> build() async {
    final AuthGate gate = await ref.watch(authGateProvider.future);
    if (!gate.signedIn) return <String>{};
    return ref.read(seenGuidesRepositoryProvider).fetch();
  }

  /// Recorded at once on screen; the write is best effort (the web's
  /// mutation does the same), and a failure only means it may play again.
  Future<void> markSeen(String key) async {
    state = AsyncData<Set<String>>(<String>{...?state.value, key});
    try {
      final Set<String> after = await ref
          .read(seenGuidesRepositoryProvider)
          .markSeen(key);
      state = AsyncData<Set<String>>(after);
    } on Object {
      // Kept as shown: the tour does not play again this session either.
    }
  }

  /// Settings → App → Product guides → Replay. Throws on failure so the
  /// screen can say so.
  Future<void> replayAll() async {
    final Set<String> after = await ref
        .read(seenGuidesRepositoryProvider)
        .reset();
    ref.read(activeTourProvider.notifier).forgetSession();
    state = AsyncData<Set<String>>(after);
  }
}

final seenGuidesProvider =
    AsyncNotifierProvider<SeenGuidesController, Set<String>>(
      SeenGuidesController.new,
    );

/// The tour on screen, if any, and its step.
class ActiveTour {
  const ActiveTour(this.tour, this.index);

  final PageTour tour;
  final int index;

  TourStep get step => tour.steps[index];
  bool get isLast => index >= tour.steps.length - 1;
}

class ActiveTourController extends Notifier<ActiveTour?> {
  /// Tours started since launch: one never restarts in the same session,
  /// even when navigating away closed it before it was recorded.
  final Set<String> _startedThisSession = <String>{};

  @override
  ActiveTour? build() => null;

  bool startedThisSession(String key) => _startedThisSession.contains(key);

  void start(String key) {
    final PageTour? tour = tourByKey(key);
    if (tour == null || tour.steps.isEmpty || state != null) return;
    _startedThisSession.add(key);
    state = ActiveTour(tour, 0);
  }

  void goTo(int index) {
    final ActiveTour? now = state;
    if (now == null) return;
    state = ActiveTour(now.tour, index.clamp(0, now.tour.steps.length - 1));
  }

  void next() {
    final ActiveTour? now = state;
    if (now == null) return;
    if (now.isLast) {
      finish();
    } else {
      goTo(now.index + 1);
    }
  }

  void back() {
    final ActiveTour? now = state;
    if (now != null && now.index > 0) goTo(now.index - 1);
  }

  /// Done or Skip tour: recorded, so it never auto-starts again.
  void finish() {
    final ActiveTour? now = state;
    if (now == null) return;
    state = null;
    ref.read(seenGuidesProvider.notifier).markSeen(now.tour.key);
  }

  /// Navigating away: closed, not recorded.
  void close() => state = null;

  void forgetSession() => _startedThisSession.clear();
}

final activeTourProvider = NotifierProvider<ActiveTourController, ActiveTour?>(
  ActiveTourController.new,
);
