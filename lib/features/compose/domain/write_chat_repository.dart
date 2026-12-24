import 'write_chat_models.dart';

/// The planner day the chat writes for (Mon = 0), or none for today.
class WriteDayRef {
  const WriteDayRef({
    required this.weekNumber,
    required this.dayIndex,
    this.season,
  });

  final int weekNumber;
  final int dayIndex;
  final int? season;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'weekNumber': weekNumber,
    'dayIndex': dayIndex,
    if (season != null) 'season': season,
  };
}

/// The chat Write screen's server half — the app's twins of the web's
/// `/api/write/**` and `/api/structures/**`, plus the post save.
///
/// Every method throws a `ComposeFailure` (compose_repository.dart) on any
/// failure, with `refusal` set when the plan said no.
abstract class WriteChatRepository {
  Future<WriteIdeas> fetchIdeas(WriteDayRef? day);

  Future<WriteStructures> fetchStructures();

  /// Checked as the post's own (`ai_generate_post`), never counted.
  Future<ShapePick?> recommendShape({String? ideaKey, String? notes});

  /// Counted as `ai_generate_post` (a question is not).
  Future<DraftAnswer> writeDraft({
    String? ideaKey,
    String? structureId,
    String? notes,
    WriteDayRef? day,
  });

  /// Counted as `ai_refine_post`.
  Future<RewriteResult> rewrite({
    required String text,
    required String instruction,
    String? ideaKey,
    String? notes,
    PostStyle? style,
  });

  /// The designed card, as a `data:image/jpeg;base64,…` URI. Free. A bank
  /// topic ([ideaKey]) has its own poster, which comes first.
  Future<String> makeCard({
    required String content,
    String? title,
    String? ideaKey,
    int variant = 0,
  });

  Future<WriteTiming> fetchTiming(WriteDayRef? day);

  /// Counted (the steal). Nothing sent is kept.
  Future<StealResult> stealFromText(String text);

  Future<StealResult> stealFromScreenshot(List<int> bytes, String filename);

  /// Keeps a steal's draft as the user's own structure.
  Future<WriteStructure> saveOwnStructure(Map<String, dynamic> draft);

  /// Uploads an inline image to our Storage; returns (url, thumbUrl).
  Future<({String url, String? thumbUrl})> uploadImage(String dataUri);

  /// Saves the post; returns its id.
  Future<String> savePost(ChatPostToSave post);

  /// The user's edit of a post's first comment.
  Future<void> setFirstComment(String postId, String text);
}
