/// A reading of reach the user confirmed — typed in, or read off a
/// screenshot and approved. `POST /persona/reach/reading`.
///
/// With [postId] it is that post's figures ("The reach you saw"); without,
/// the profile's. A figure not supplied stays null: never estimated.
class ReachReadingInput {
  const ReachReadingInput({
    this.postId,
    this.impressions,
    this.reactions,
    this.comments,
    this.reposts,
    this.followers,
    this.source = 'manual',
  });

  final String? postId;
  final int? impressions;
  final int? reactions;
  final int? comments;
  final int? reposts;
  final int? followers;

  /// `manual` or `screenshot`.
  final String source;

  bool get isEmpty =>
      impressions == null &&
      reactions == null &&
      comments == null &&
      reposts == null &&
      followers == null;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'postId': ?postId,
    'impressions': impressions,
    'reactions': reactions,
    'comments': comments,
    'reposts': reposts,
    'followers': followers,
    'source': source,
  };
}

/// What a screenshot read proposes — saved by nothing until the user
/// confirms it.
class ParsedReach {
  const ParsedReach({
    this.impressions,
    this.reactions,
    this.comments,
    this.reposts,
    this.followers,
    this.unrecognised = false,
  });

  final int? impressions;
  final int? reactions;
  final int? comments;
  final int? reposts;
  final int? followers;

  /// The image did not look like LinkedIn analytics.
  final bool unrecognised;

  static int? _n(Object? v) => v is num ? v.toInt() : null;

  factory ParsedReach.fromJson(Map<String, dynamic> json) => ParsedReach(
    impressions: _n(json['impressions']),
    reactions: _n(json['reactions']),
    comments: _n(json['comments']),
    reposts: _n(json['reposts']),
    followers: _n(json['followers']),
    unrecognised: json['unrecognised'] == true,
  );
}

/// "Use whole numbers only": a typed figure as a count. Empty is null (not
/// reported); anything that is not a whole number is [invalidCount].
const int invalidCount = -1;

int? parseCount(String raw) {
  final String digits = raw.replaceAll(RegExp(r'[,\s]'), '');
  if (digits.isEmpty) return null;
  if (!RegExp(r'^\d+$').hasMatch(digits)) return invalidCount;
  return int.tryParse(digits) ?? invalidCount;
}
