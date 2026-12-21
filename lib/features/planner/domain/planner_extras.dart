/// The planner's smaller hand-offs that live outside the week plan itself:
/// a post's or the article's first comment, the five opening lines, and the
/// ChatGPT connector. Each is its own mobile route (21 Dec 2026), twinning
/// the web's `/api/write/first-comment`, `/api/ai/hooks` and
/// `/api/user/mcp-connection`.
library;

import 'planner_repository.dart' show PlannerActionFailure;

export 'planner_repository.dart' show PlannerActionFailure;

/// What a first comment is attached to.
enum FirstCommentTarget { post, article }

/// The first comment of a post or the week's article (the web's
/// `FirstCommentView`). The user posts it by hand — LinkedIn's API cannot
/// comment as a member.
class FirstCommentView {
  const FirstCommentView({
    required this.kind,
    required this.id,
    this.firstComment,
    this.openUrl,
    this.live = false,
  });

  factory FirstCommentView.fromJson(Map<String, dynamic> json) =>
      FirstCommentView(
        kind: json['kind'] == 'article'
            ? FirstCommentTarget.article
            : FirstCommentTarget.post,
        id: json['id'] as String? ?? '',
        firstComment: switch (json['firstComment']) {
          final String s when s.trim().isNotEmpty => s,
          _ => null,
        },
        openUrl: switch (json['openUrl']) {
          final String s when s.startsWith('https://') => s,
          _ => null,
        },
        live: json['live'] == true,
      );

  final FirstCommentTarget kind;
  final String id;
  final String? firstComment;

  /// LinkedIn's page for the post once it went out, or the article's
  /// claimed link. Opened in the browser, never fetched.
  final String? openUrl;

  /// The post (or article) is on LinkedIn now.
  final bool live;
}

/// One alternative opening line ("Try five opening lines").
class HookOption {
  const HookOption({required this.text, this.angle = ''});

  factory HookOption.fromJson(Map<String, dynamic> json) => HookOption(
    text: json['text'] as String? ?? '',
    angle: json['angle'] as String? ?? '',
  );

  final String text;

  /// One phrase on the angle, so the choice is informed.
  final String angle;
}

/// The post with its opening swapped; [reviewErrors] are the advisory
/// playbook review's fixes (never a block).
class HookApplied {
  const HookApplied({required this.content, this.reviewErrors = const []});

  final String content;
  final List<String> reviewErrors;
}

/// The ChatGPT connector as the tokens we issued say (never ChatGPT's own
/// "added" state).
class McpConnection {
  const McpConnection({
    required this.connected,
    required this.serverUrl,
    this.connections = const <McpClientConnection>[],
  });

  factory McpConnection.fromJson(Map<String, dynamic> json) => McpConnection(
    connected: json['connected'] == true,
    serverUrl: json['serverUrl'] as String? ?? '',
    connections: <McpClientConnection>[
      for (final Object? c in (json['connections'] as List<Object?>? ?? []))
        if (c is Map<String, dynamic>) McpClientConnection.fromJson(c),
    ],
  );

  final bool connected;

  /// The MCP server URL the user pastes into ChatGPT.
  final String serverUrl;
  final List<McpClientConnection> connections;
}

class McpClientConnection {
  const McpClientConnection({
    required this.clientName,
    this.connectedAt,
    this.lastUsedAt,
    this.canWrite = false,
  });

  factory McpClientConnection.fromJson(Map<String, dynamic> json) =>
      McpClientConnection(
        clientName: json['clientName'] as String? ?? 'Connected app',
        connectedAt: DateTime.tryParse(json['connectedAt'] as String? ?? ''),
        lastUsedAt: DateTime.tryParse(json['lastUsedAt'] as String? ?? ''),
        canWrite: json['canWrite'] == true,
      );

  final String clientName;
  final DateTime? connectedAt;
  final DateTime? lastUsedAt;
  final bool canWrite;
}

/// Reads and writes the planner's hand-offs. Every method throws
/// [PlannerActionFailure] (with the plan refusal set for a 402).
abstract class PlannerExtrasRepository {
  Future<FirstCommentView> firstComment(FirstCommentTarget kind, String id);

  /// Drafts one when there is none; [force] redrafts. Needs a plan.
  Future<FirstCommentView> draftFirstComment(
    FirstCommentTarget kind,
    String id, {
    bool force = false,
  });

  /// The user's edit ('' clears it).
  Future<FirstCommentView> saveFirstComment(
    FirstCommentTarget kind,
    String id,
    String text,
  );

  Future<List<HookOption>> hooks(String postId);
  Future<HookApplied> applyHook(String postId, String hook);

  Future<McpConnection> mcpConnection();
  Future<int> disconnectMcp();
}
