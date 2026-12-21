import 'levels_finished.dart';
import 'roadmap_days.dart';
import 'roadmap_progress.dart';

export 'levels_finished.dart';
export 'roadmap_days.dart';
export 'roadmap_progress.dart';

/// Thrown when the home screen cannot be loaded. One sentinel per feature,
/// matching the posts/planner slices — the UI maps it to a single retryable
/// error card rather than branching on a typed taxonomy.
class HomeUnavailable implements Exception {
  const HomeUnavailable();
}

/// Seam between the home screen and the backend.
///
/// Reads only, no writes. That is not an oversight: on the web the roadmap
/// **never** POSTs a completion from the dashboard. The step rows only
/// navigate — completion happens server-side when the work actually lands.
/// Adding a tick-to-complete affordance here would let a user mark a post
/// published without publishing one.
///
/// There used to be a second read, `GET /user/xp`, for the balance chip in the
/// header. Wallet XP was retired on 10 Nov 2026 — the plan pays for AI
/// features now — and that route answers 0 for everyone, so the read is gone
/// rather than kept alive to draw a number that can no longer move.
abstract class HomeRepository {
  /// `GET /roadmap/progress`.
  Future<RoadmapProgress> fetchRoadmapProgress();

  /// `GET /roadmap/levels-finished` — how much of each day's levels was
  /// finished, for the day rows behind today and today. Throws
  /// [HomeUnavailable]; the roadmap then draws no figures and nothing else.
  Future<LevelsFinished> fetchLevelsFinished();

  /// `GET /roadmap/days?behind=N` — a planet's days for the planet's
  /// days sheet. Null when the user has no roadmap start. Throws
  /// [HomeUnavailable].
  Future<RoadmapDays?> fetchRoadmapDays(int behind);
}
