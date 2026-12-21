/// The post library's figures — `GET /posts/counts` (`getPostCounts` in the
/// web's `lib/services/post.service.ts`): exact, never "10+", advocacy stubs
/// left out. `scheduled` counts only an approved post whose time is still
/// ahead.
class PostCounts {
  const PostCounts({
    required this.total,
    required this.published,
    required this.scheduled,
    required this.pendingApproval,
    required this.failed,
  });

  final int total;
  final int published;
  final int scheduled;
  final int pendingApproval;
  final int failed;

  static int _n(Object? v) => v is num ? v.toInt() : 0;

  factory PostCounts.fromJson(Map<String, dynamic> json) => PostCounts(
    total: _n(json['total']),
    published: _n(json['published']),
    scheduled: _n(json['scheduled']),
    pendingApproval: _n(json['pendingApproval']),
    failed: _n(json['failed']),
  );
}
