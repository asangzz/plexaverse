import 'dart:typed_data';

import 'habit_levels.dart';

export 'habit_levels.dart';

/// Which paid habit level a call is about.
enum HabitKind {
  stories('stories'),
  steal('steal'),
  numbersImport('numbers_import');

  const HabitKind(this.wire);
  final String wire;
}

/// The habit levels' server half and the appeals (3 Dec / 23 Nov 2026).
/// Every refusal is a `ContestRefusal`, as the contest's own calls are.
abstract interface class HabitLevelRepository {
  /// `GET /contest/tasks/<kind>` — where the level stands.
  Future<HabitLevelView> fetchHabit(HabitKind kind);

  /// `POST /contest/tasks/<kind>` — settle it from the fact the server sees.
  Future<HabitSettleResult> settleHabit(HabitKind kind);

  /// `POST /substance` — one of this week's stories, filed under [kind]
  /// (`story`, `mistake`, `metric`, `lesson`).
  Future<void> addStory({required String text, required String kind});

  /// `POST /structures/steal` — a post's shape from its text, or from a
  /// screenshot's bytes. Never saved.
  Future<StealResult> stealStructure({
    String? text,
    Uint8List? image,
    String? filename,
  });

  /// `POST /structures` — keep a stolen shape in the learner's structures.
  Future<void> saveStructure(Map<String, dynamic> structure);

  /// `GET /reach/import` — the last import and the best recent post.
  Future<ReachImportStatus> fetchImportStatus();

  /// `POST /reach/import` — LinkedIn's export (.xlsx) or a screenshot of one
  /// post's analytics (needs [postId]).
  Future<ReachImportResult> importNumbers({
    required Uint8List bytes,
    required String filename,
    String? postId,
  });

  /// `GET /contest/tasks/first-comment?postId=|?article=`.
  Future<FirstCommentView> fetchFirstComment({String? postId, String? article});

  /// `POST /contest/tasks/first-comment` `{occurrence}` — "I've posted it".
  Future<FirstCommentResult> markFirstCommentPosted(String occurrence);

  /// `POST /write/first-comment` `{postId}` — Plexa drafts one. Returns the
  /// comment, or null when none could be written.
  Future<String?> draftFirstComment(String postId);

  /// `GET /contest/appeals`.
  Future<MyRevokedClaims> fetchAppeals();

  /// `POST /contest/appeals` `{taskId, message}`.
  Future<void> fileAppeal({required String taskId, required String message});
}
