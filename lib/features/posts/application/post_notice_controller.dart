import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What one post's page says back, in place — never a toast (the web's
/// /posts/[id], PostDetailClient): the outcome line under the post
/// (`said`), the "Your OK didn’t go through" panel with Try again
/// (`approveFailed`), and the time sheet's own error line (`sheetError`).
///
/// It lives here, not on the page, for the reason [PostDetailAction] does:
/// the sheet and the page both read it, and a write's outcome must not be
/// lost to a widget that was rebuilt or disposed mid-call.
@immutable
class PostNotice {
  const PostNotice({this.said, this.approveFailed = false, this.sheetError});

  /// The line under the post: "Approved. It goes out at …", "Published to
  /// LinkedIn.", or what went wrong (`ok` false, drawn in the error colour).
  final ({bool ok, String text})? said;

  /// The approve itself failed: the page shows the panel with Try again.
  final bool approveFailed;

  /// A failed action inside the time sheet, said in the sheet.
  final String? sheetError;
}

/// Keyed by the post's SERVER id, as [PostDetailAction] is. Cleared when
/// nothing reads it any more.
class PostNoticeController extends Notifier<PostNotice> {
  PostNoticeController(this.postId);

  final String postId;

  @override
  PostNotice build() => const PostNotice();

  /// Before a new action: nothing said, no failed OK, no sheet error.
  void clear() => state = const PostNotice();

  /// The outcome line (keeps nothing else).
  void say(String text, {bool ok = true}) =>
      state = PostNotice(said: (ok: ok, text: text));

  /// The approve failed: the panel with Try again.
  void approveFailed() => state = const PostNotice(approveFailed: true);

  /// The time sheet's error (null clears it), the rest kept.
  void sheetError(String? text) => state = PostNotice(
    said: state.said,
    approveFailed: state.approveFailed,
    sheetError: text,
  );
}

final postNoticeProvider = NotifierProvider.autoDispose
    .family<PostNoticeController, PostNotice, String>(PostNoticeController.new);
