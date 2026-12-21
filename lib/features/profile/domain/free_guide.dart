/// The free guide — one short guide that solves one problem for the people
/// the user writes for, linked from their LinkedIn Featured (the web's
/// lib/guide.ts and lib/services/guide.service.ts `GuideView`; the builder's
/// pure rules are components/profile/guide/guide-builder.ts).
library;

String? _str(Object? v) => v is String && v.trim().isNotEmpty ? v : null;

/// The server's limits (lib/guide.ts GUIDE_LIMITS).
abstract final class GuideLimits {
  static const int title = 80;
  static const int promise = 220;
  static const int stepTitle = 70;
  static const int stepBody = 900;
  static const int stepsMin = 3;
  static const int stepsMax = 7;
  static const int instruction = 300;

  /// The largest PDF the server takes (GUIDE_PDF_MAX_BYTES).
  static const int pdfBytes = 10 * 1024 * 1024;
}

/// One of Plexa's three ideas.
class GuideIdea {
  const GuideIdea({
    required this.title,
    required this.promise,
    this.source = '',
  });

  final String title;
  final String promise;

  /// Where it came from: "From your story: 40 seconds to 6".
  final String source;
}

/// One step of the outline.
class GuideStep {
  const GuideStep({required this.title, required this.body});

  final String title;
  final String body;

  GuideStep copyWith({String? title, String? body}) =>
      GuideStep(title: title ?? this.title, body: body ?? this.body);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'title': title.trim(),
    'body': body.trim(),
  };
}

/// The outline: the steps and the extra sections, which are kept as the
/// server sent them (the app edits only the steps, as the web does).
class GuideOutline {
  const GuideOutline({
    required this.steps,
    this.raw = const <String, dynamic>{},
  });

  factory GuideOutline.fromJson(Map<String, dynamic> j) => GuideOutline(
    steps: <GuideStep>[
      if (j['steps'] is List)
        for (final Object? s in j['steps'] as List)
          if (s is Map)
            GuideStep(
              title: (s['title'] as String?) ?? '',
              body: (s['body'] as String?) ?? '',
            ),
    ],
    raw: j,
  );

  final List<GuideStep> steps;

  /// The whole outline as it came, so a save sends the extra sections back
  /// untouched (the web's `withSteps`).
  final Map<String, dynamic> raw;

  bool get hasChecklist => raw['checklist'] is Map;
  bool get hasBeforeAfter => raw['beforeAfter'] is Map;
  bool get hasTemplate => raw['template'] is Map;

  /// "Also in it: a checklist, a before and after." — or null.
  String? get extrasLine {
    final List<String> parts = <String>[
      if (hasChecklist) 'a checklist',
      if (hasBeforeAfter) 'a before and after',
      if (hasTemplate) 'a template',
    ];
    if (parts.isEmpty) return null;
    return 'Also in it: ${parts.join(', ')}. See them in the PDF.';
  }

  /// This outline with [edited] steps in place (trimmed), the rest kept.
  Map<String, dynamic> withSteps(List<GuideStep> edited) => <String, dynamic>{
    ...raw,
    'steps': <Map<String, dynamic>>[
      for (final GuideStep s in edited) s.toJson(),
    ],
  };
}

/// The user's uploaded PDF, as far as the server knows it.
class GuideUpload {
  const GuideUpload({this.bytes, this.pages});

  final int? bytes;
  final int? pages;
}

/// `GET /guide` — the owner's view of their guide.
class GuideView {
  const GuideView({
    this.exists = false,
    this.ideas = const <GuideIdea>[],
    this.title,
    this.promise,
    this.outline,
    this.uploaded = false,
    this.upload,
    this.ready = false,
    this.contents,
    this.showOnPage = false,
    this.consented = false,
    this.profilePublished = false,
    this.publicUrl,
    this.updatedAt,
  });

  factory GuideView.fromJson(Map<String, dynamic> j) {
    final Object? o = j['outline'];
    final Object? u = j['upload'];
    return GuideView(
      exists: j['exists'] == true,
      ideas: <GuideIdea>[
        if (j['ideas'] is List)
          for (final Object? i in j['ideas'] as List)
            if (i is Map && _str(i['title']) != null)
              GuideIdea(
                title: (i['title'] as String).trim(),
                promise: (i['promise'] as String?)?.trim() ?? '',
                source: (i['source'] as String?)?.trim() ?? '',
              ),
      ],
      title: _str(j['title']),
      promise: _str(j['promise']),
      outline: o is Map
          ? GuideOutline.fromJson(o.cast<String, dynamic>())
          : null,
      uploaded: j['uploaded'] == true,
      upload: u is Map
          ? GuideUpload(
              bytes: (u['bytes'] as num?)?.toInt(),
              pages: (u['pages'] as num?)?.toInt(),
            )
          : null,
      ready: j['ready'] == true,
      contents: _str(j['contents']),
      showOnPage: j['showOnPage'] == true,
      consented: j['consented'] == true,
      profilePublished: j['profilePublished'] == true,
      publicUrl: _str(j['publicUrl']),
      updatedAt: DateTime.tryParse(_str(j['updatedAt']) ?? ''),
    );
  }

  final bool exists;
  final List<GuideIdea> ideas;
  final String? title;
  final String? promise;
  final GuideOutline? outline;

  /// The page and the download serve the uploaded PDF, not the drawn one.
  final bool uploaded;
  final GuideUpload? upload;

  /// An outline or an upload exists — the Featured level's "made".
  final bool ready;

  /// "12 pages · 5 steps · a checklist…".
  final String? contents;

  /// Shown on the public page right now.
  final bool showOnPage;

  /// A current `public_guide` yes is on record (even while it is held).
  final bool consented;
  final bool profilePublished;

  /// , while the profile is published.
  final String? publicUrl;
  final DateTime? updatedAt;
}

/// What stands in for the handle while the page has none (offline).
const String kGuideHandlePlaceholder = 'your-handle';

/// The words the user agrees to by ticking the box (lib/public-profile-copy.ts
/// PUBLIC_GUIDE_CONSENT_TEXT), with their handle filled in. Legal copy:
/// word for word.
String guideConsentWords(String? handle) =>
    'Show my free guide on my public page at plexaverse.com/'
    '${handle ?? kGuideHandlePlaceholder}/guide for anyone on the internet: '
    'its title, its pages and my name. Nobody needs to sign up or give an '
    'email to read or download it.';

const String kGuideToggleLabel = 'Show this guide on my public page';
const String kGuideToggleLine =
    'Anyone with the link sees the guide’s title, its pages and your name. '
    'No sign-up and no email to read it.';
const String kGuideLinkLine =
    'The link opens only while the box above is ticked. Or add the PDF itself '
    'to Featured on LinkedIn.';

/// The box from the view: ticked whenever a current yes is on record (so it
/// can always be withdrawn here); a NEW yes needs a ready guide and a
/// published page. The web's `guideToggleState`.
({bool checked, bool grantDisabled, String? heldLine}) guideToggleState(
  GuideView v,
) {
  final bool checked = v.consented;
  final bool grantDisabled = !checked && !(v.ready && v.profilePublished);
  String? held;
  if (checked && !v.showOnPage) {
    held = !v.profilePublished
        ? 'On, but hidden while your page is offline. Untick to withdraw your yes.'
        : 'On, but hidden until your guide is ready. Untick to withdraw your yes.';
  }
  return (checked: checked, grantDisabled: grantDisabled, heldLine: held);
}

/// The handle out of `https://www.plexaverse.com/ana/guide`, or null.
String? handleFromGuideUrl(String? url) {
  if (url == null) return null;
  final RegExpMatch? m = RegExp(r'/([a-z0-9-]{3,30})/guide/?$').firstMatch(url);
  return m?.group(1);
}

/// The Featured link as LinkedIn shows it: "plexaverse.com/ana/guide".
String featuredLinkLabel(String url) =>
    url.replaceFirst(RegExp(r'^https?://(www\.)?'), '');

/// Every step has a title and a body, within the limits and the count.
bool guideStepsValid(List<GuideStep> steps) {
  if (steps.length < GuideLimits.stepsMin ||
      steps.length > GuideLimits.stepsMax) {
    return false;
  }
  return steps.every(
    (GuideStep s) =>
        s.title.trim().isNotEmpty &&
        s.body.trim().isNotEmpty &&
        s.title.length <= GuideLimits.stepTitle &&
        s.body.length <= GuideLimits.stepBody,
  );
}

/// Did the edits change the steps?
bool guideOutlineChanged(GuideOutline? saved, List<GuideStep> steps) {
  if (saved == null) return false;
  if (saved.steps.length != steps.length) return true;
  for (int i = 0; i < steps.length; i++) {
    if (saved.steps[i].title != steps[i].title.trim() ||
        saved.steps[i].body != steps[i].body.trim()) {
      return true;
    }
  }
  return false;
}

/// Can the outline section save? A title always; a promise and valid steps
/// only when there is an outline (an upload-only guide has none).
bool guideSaveValid(
  GuideView v,
  String title,
  String promise,
  List<GuideStep> steps,
) {
  if (title.trim().isEmpty) return false;
  if (v.outline != null) {
    return promise.trim().isNotEmpty && guideStepsValid(steps);
  }
  return true;
}

/// The Save body: a promise only when it has text and changed, the outline
/// only when there is one. The web's `guideSavePayload`.
Map<String, dynamic> guideSavePayload(
  GuideView v,
  String title,
  String promise,
  List<GuideStep> steps,
) {
  final String p = promise.trim();
  return <String, dynamic>{
    'title': title.trim(),
    if (p.isNotEmpty && p != (v.promise ?? '')) 'promise': p,
    if (v.outline != null) 'outline': v.outline!.withSteps(steps),
  };
}

/// Why a chosen file cannot be uploaded, or null.
String? guideUploadProblem(String name, int size) {
  if (!RegExp(r'\.pdf$', caseSensitive: false).hasMatch(name)) {
    return 'Choose a PDF file.';
  }
  if (size > GuideLimits.pdfBytes) {
    return 'That PDF is over 10 MB. Choose a smaller one.';
  }
  if (size == 0) return 'That file is empty. Choose another PDF.';
  return null;
}

/// "2.4 MB" / "340 KB", or null.
String? guideFileSize(int? bytes) {
  if (bytes == null || bytes <= 0) return null;
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  final int kb = (bytes / 1024).round();
  return '${kb < 1 ? 1 : kb} KB';
}

/// "Your PDF · 12 pages · 2.4 MB".
String guideUploadLine(GuideUpload? u) {
  final List<String> parts = <String>[
    if (u?.pages != null) '${u!.pages} ${u.pages == 1 ? 'page' : 'pages'}',
    ?guideFileSize(u?.bytes),
  ];
  return <String>['Your PDF', ...parts].join(' · ');
}

/// The guide as a file, made on request (never kept by the app).
class GuidePdf {
  const GuidePdf({required this.bytes, required this.fileName});

  final List<int> bytes;
  final String fileName;
}

/// A refusal from a guide call, in the server's words.
class GuideFailure implements Exception {
  const GuideFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}
