import '../../../core/plan/plan_refusal.dart';
import 'linkedin_account.dart';

export 'compose_context.dart';
import 'compose_draft.dart';
import 'compose_models.dart';

/// The one failure type this slice raises.
///
/// The codebase convention is that a repository catches wire-level exceptions
/// once, at the boundary, and translates them into a per-feature type — so the
/// application layer never sees a `DioException`, never branches on a status
/// code, and `package:dio` stays out of everything above `data/`.
///
/// [refusal] is split out of [message] because the remedy is different in
/// kind. Every other failure here is "try again"; a plan refusal is "you
/// cannot, until you have a plan" or "not until the limit resets", and
/// showing it as a retryable error would send the user round a loop that
/// cannot succeed.
class ComposeFailure implements Exception {
  const ComposeFailure(this.message, {this.refusal, this.code});

  /// Safe to show the user. The server's own message when it sent one, because
  /// it is more specific than anything this client could guess.
  final String message;

  /// Set when the plan said no (HTTP 402). [message] already carries the
  /// server's copy and, for a limit, when it comes back.
  final PlanRefusal? refusal;

  bool get refusedByPlan => refusal != null;

  /// The envelope's stable `error.code`, for branching that outlives copy
  /// changes.
  final String? code;

  @override
  String toString() => 'ComposeFailure($code): $message';
}

/// The seam between the composer and the mobile API.
///
/// Every method maps to exactly one route in
/// `lib/core/network/api_paths.dart`. There are no invented paths here: where
/// the web composer calls something mobile does not expose (a voice-sample
/// count), there is deliberately no method and the UI says so out loud
/// instead of silently rendering a dead control.
abstract class ComposeRepository {
  /// `GET /linkedin/accounts`.
  ///
  /// Preferences are deliberately NOT fetched here. The screen needs both
  /// halves to render a correct connection panel — "company brand" comes from
  /// preferences and "has a company connection" comes from this list — but the
  /// controller composes them, reading preferences from the app's single
  /// reader rather than fetching /user/preferences a second time. A composer
  /// that keeps its own copy of `brandType` can disagree with the navigation
  /// about which product the user is using.
  Future<List<LinkedinAccount>> fetchAccounts();

  /// `GET /poster-tags` — the poster styles on offer, each with the number of
  /// live reference images standing behind it.
  ///
  /// The counts are what the picker filters on, not trivia: a tag with none
  /// produces the same poster as no tag at all, so offering it would let
  /// someone choose a style, get the default, and have no way to tell why.
  Future<List<PosterTagOption>> fetchPosterTags();

  /// `POST /ai/generate` — the post body, its visual category, and a poster
  /// headline, in one round-trip.
  ///
  /// [reference] is a post whose shape this one should borrow. It is passed per
  /// request and never stored: it is a one-off instruction about this post, not
  /// a standing fact about how the user writes, and persisting it would quietly
  /// re-apply a stranger's structure to every post after it.
  Future<GeneratedPost> generatePost({
    required String topic,
    required ComposeTone tone,
    required ComposeLength length,
    String? reference,
  });

  /// `POST /ai/poster` — the composited hero image, returned inline as a data
  /// URI.
  ///
  /// This is the route the web composer actually uses after `/ai/generate`
  /// (`POST /api/ai/poster`), not the plainer `/ai/image`. The difference is
  /// not cosmetic: `/ai/poster` composites the headline and the author badge
  /// onto the hero, which is what makes the output look like the product's
  /// posters rather than a stock illustration.
  Future<GeneratedPoster> generatePoster(PosterPrompt prompt);

  /// `POST /upload/image` with the `base64` form field — moves an inline
  /// poster into Supabase storage and compresses it for the LinkedIn feed.
  Future<UploadedImage> uploadBase64Image(String dataUri);

  /// `POST /posts`.
  ///
  /// [status] is `'draft'` or `'pending_approval'`; the second one is what
  /// starts the Slack approval flow server-side. The client never sets
  /// `'published'` — publishing is the server's job.
  Future<CreatedPost> createPost({
    required String content,
    required String status,
    String? title,
    String? imageUrl,
    String? imageThumbUrl,
    String? accountId,
    DateTime? scheduledFor,
    bool? aiWritten,
    bool aiEdited = false,
  });

  /// `GET /posts/{id}` — a post opened in the composer from Posts.
  Future<ExistingPost> fetchPost(String id);

  /// `PATCH /posts/{id}` — saves a post opened from Posts.
  ///
  /// The image is sent only when it changed ([imageChanged]): a null
  /// [imageUrl] then removes it. An unchanged image is left out of the body,
  /// so the stored one (and its thumbnail) is kept as it is. [scheduledFor]
  /// is always sent — null clears the time, as the web's PUT does.
  Future<CreatedPost> updatePost(
    String id, {
    required String content,
    required String status,
    String? title,
    bool imageChanged = false,
    String? imageUrl,
    String? imageThumbUrl,
    String? accountId,
    DateTime? scheduledFor,
    bool? aiWritten,
  });

  /// `GET /studio/templates` — the templates a post's image can be made from.
  Future<List<StudioTemplateOption>> fetchTemplates();

  /// `POST /studio/customize` — the template filled with the post, as a
  /// `data:` URI (nothing is stored until the post is saved). Not counted.
  Future<String> applyTemplate({
    required String templateId,
    required String title,
    required String body,
    required String name,
    required String headline,
    String? logoData,
  });

  /// `POST /linkedin/company-post` — push a post to the company page now.
  ///
  /// Only reachable in company mode. [postId] is the row `createPost` just
  /// returned; passing it is what lets the server flip that row to `published`
  /// instead of leaving a draft behind next to a live LinkedIn post.
  Future<CompanyPublishResult> publishCompanyPost({
    required String content,
    required String organizationId,
    String? imageUrl,
    String? postId,
  });
}
