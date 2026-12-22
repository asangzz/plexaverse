/// Settings' account extras, each a mobile twin of a web route (Dec 2026
/// parity): the account's name and photo, the Studio API token, what Plexa
/// holds of the user's voice, the buyer's optional GSTIN, and the plan facts
/// the invoices' empty state reads.
library;

/// What the AI holds of the user's voice (`GET /ai/style-memory`).
class VoiceSummary {
  const VoiceSummary({
    required this.count,
    required this.screenshots,
    required this.written,
    this.lastUpdatedAt,
  });

  factory VoiceSummary.fromJson(Map<String, dynamic> json) {
    final Object? sources = json['sources'];
    final Map<String, dynamic> s = sources is Map
        ? Map<String, dynamic>.from(sources)
        : const <String, dynamic>{};
    final Object? last = json['lastUpdatedAt'];
    return VoiceSummary(
      count: _int(json['count']),
      screenshots: _int(s['screenshots']),
      written: _int(s['written']),
      lastUpdatedAt: last is String ? DateTime.tryParse(last)?.toLocal() : null,
    );
  }

  final int count;
  final int screenshots;
  final int written;
  final DateTime? lastUpdatedAt;
}

/// The buyer's GSTIN on record (`GET /user/billing-state` → `gstin`).
class BuyerGstin {
  const BuyerGstin({
    required this.gstin,
    required this.legalName,
    required this.address,
  });

  /// Null when the field is absent or not the expected shape.
  static BuyerGstin? fromJson(Object? json) {
    if (json is! Map) return null;
    final Object? g = json['gstin'];
    final Object? n = json['legalName'];
    final Object? a = json['address'];
    if (g is! String || g.isEmpty) return null;
    return BuyerGstin(
      gstin: g,
      legalName: n is String ? n : '',
      address: a is String ? a : '',
    );
  }

  final String gstin;
  final String legalName;
  final String address;
}

/// The plan facts the web's Plan & billing page reads (`readPlanFacts`).
class PlanFacts {
  const PlanFacts({
    required this.testAccount,
    this.passCurrency,
    this.passEndsAt,
    this.accessEndsAt,
    this.entitled,
    this.reason,
    this.passStartsAt,
  });

  factory PlanFacts.fromJson(Map<String, dynamic> json) {
    final Object? pass = json['pass'];
    final Map<String, dynamic>? p = pass is Map
        ? Map<String, dynamic>.from(pass)
        : null;
    final Object? until = json['accessEndsAt'];
    final Object? passEnds = p?['endsAt'];
    final Object? currency = p?['currency'];
    final Object? entitled = json['entitled'];
    final Object? reason = json['reason'];
    final Object? passStarts = p?['startsAt'];
    return PlanFacts(
      entitled: entitled is bool ? entitled : null,
      reason: reason is String && reason.isNotEmpty ? reason : null,
      passStartsAt: passStarts is String ? DateTime.tryParse(passStarts) : null,
      testAccount: json['testAccount'] == true,
      passCurrency: currency is String ? currency : null,
      passEndsAt: passEnds is String ? DateTime.tryParse(passEnds) : null,
      accessEndsAt: until is String ? DateTime.tryParse(until) : null,
    );
  }

  /// An account whose payments get an emailed TEST copy, never a GST invoice.
  final bool testAccount;

  /// The plan's verdict (`resolveEntitlement`); null from an older server.
  final bool? entitled;

  /// Why it is entitled: `recent_purchase` (a 30-day pass), `granted`
  /// (plan time given), or another (a plan on the retired rail).
  final String? reason;

  /// The running pass's first day.
  final DateTime? passStartsAt;

  /// The running 30-day pass's currency, or null with no pass running.
  final String? passCurrency;
  final DateTime? passEndsAt;
  final DateTime? accessEndsAt;

  /// A pass paid in dollars: an export, never a GST invoice.
  bool get dollarPass => passCurrency != null && passCurrency != 'INR';
}

/// `GET /user/grievance`: the concerns raised, newest first, and the days we
/// have to respond — the web's "We respond within N days" under Raise a
/// concern, read from the server rather than quoted from a constant.
class ConcernsRead {
  const ConcernsRead({required this.concerns, this.responseDays});

  final List<PastConcern> concerns;

  /// Null when the server sent none.
  final int? responseDays;
}

/// A concern the user raised (DPDP s13), as `GET /user/grievance` lists it —
/// the web's "Your concerns" under Raise a concern.
class PastConcern {
  const PastConcern({
    required this.id,
    required this.category,
    required this.status,
    required this.message,
    this.response,
  });

  /// Null when the row is not the expected shape.
  static PastConcern? fromJson(Object? json) {
    if (json is! Map) return null;
    final Object? id = json['id'];
    final Object? message = json['message'];
    if (id is! String || message is! String) return null;
    final Object? category = json['category'];
    final Object? status = json['status'];
    final Object? response = json['response'];
    return PastConcern(
      id: id,
      category: category is String ? category : 'other',
      status: status is String ? status : 'open',
      message: message,
      response: response is String && response.trim().isNotEmpty
          ? response
          : null,
    );
  }

  final String id;
  final String category;
  final String status;
  final String message;
  final String? response;

  /// The web's CATEGORY_LABELS.
  String get categoryLabel => switch (category) {
    'data_access' => 'Access to my data',
    'data_correction' => 'Correcting my data',
    'data_erasure' => 'Deleting my data',
    'consent' => 'Consent',
    'other' => 'Something else',
    _ => category,
  };

  bool get isOpen => status == 'open';

  /// The status as the web prints it ("open", "resolved"), in sentence case.
  String get statusLabel {
    final String words = status.replaceAll('_', ' ').trim();
    if (words.isEmpty) return 'Open';
    return words[0].toUpperCase() + words.substring(1);
  }
}

/// A write the server refused, with the words to show and any field errors.
class AccountExtrasRefusal implements Exception {
  const AccountExtrasRefusal(
    this.message, {
    this.fields = const <String, String>{},
    this.conflict = false,
  });

  final String message;
  final Map<String, String> fields;

  /// 409: the state moved underneath the write (the GST State changed).
  final bool conflict;

  @override
  String toString() => message;
}

int _int(Object? v) => v is num ? v.toInt() : 0;

/// The seam. Every method throws [AccountExtrasRefusal] with words to show.
abstract interface class AccountExtrasRepository {
  Future<String> saveName(String name);
  Future<String> savePhoto(List<int> bytes, String filename, String mimeType);
  Future<String> studioToken();
  Future<String> newStudioToken();
  Future<VoiceSummary> voiceSummary();
  Future<void> addVoiceSample(String text);
  Future<BuyerGstin?> gstin();
  Future<BuyerGstin> saveGstin({
    required String gstin,
    required String legalName,
    required String address,
    required String source,
  });
  Future<void> removeGstin();
  Future<PlanFacts> planFacts();
  Future<ConcernsRead> concerns();
}
