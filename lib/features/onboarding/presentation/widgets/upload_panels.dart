import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../../../core/platform/image_picking.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../settings/domain/settings_repository.dart';
import '../../domain/cv_read_failure.dart';
import '../../domain/onboarding_inputs.dart';
import 'onboarding_chrome.dart';
import 'onboarding_glyphs.dart';

/// The web's drop areas (`DropArea` in `SingleImageDropzone`, `CVDropzone`,
/// `ImageDropzone`), in the landing look: a night panel holding one dashed
/// glass area — 120px, round 24, the lavender icon on its tile, the title in
/// 16px and the hint in 13px — that opens the picker, and a ghost skip
/// centred under it when the step is optional.
///
/// The titles say "Choose" where the web says "Drop": nothing is dragged on a
/// phone, and an area that invites a gesture the device cannot make reads as
/// broken. The hints — format, size, required — are the web's.
class UploadPanel extends StatelessWidget {
  const UploadPanel({
    required this.icon,
    required this.title,
    required this.hint,
    required this.onPick,
    this.skipLabel,
    this.onSkip,
    super.key,
  });

  final LandingGlyph icon;
  final String title;
  final String hint;

  /// Null while the previous upload is still being read.
  final VoidCallback? onPick;

  /// No skip means the step is required (the company logo).
  final String? skipLabel;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    return OnboardingPanel(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      gap: 16,
      children: <Widget>[
        DropArea(icon: icon, title: title, hint: hint, onTap: onPick),
        if (onSkip != null && skipLabel != null)
          Center(
            child: GhostButton(
              label: skipLabel!,
              icon: OnboardingGlyphs.skip,
              onPressed: onSkip,
            ),
          ),
      ],
    );
  }
}

/// The screenshot step (the web's `ImageDropzone`, landing skin): the
/// dashed area adds screenshots — "N of 5 added" once there are some — a row
/// of 64px thumbnails, each with a remove button whose 44px target overhangs
/// its corner, then "Choose files" / "Analyse my style" in white and a ghost
/// "Skip". Nothing is sent until "Analyse my style".
class ScreenshotsPanel extends StatelessWidget {
  const ScreenshotsPanel({
    required this.shots,
    required this.onPick,
    required this.onRemove,
    required this.onAnalyse,
    required this.onSkip,
    super.key,
  });

  final List<PickedImage> shots;
  final VoidCallback? onPick;
  final ValueChanged<int> onRemove;
  final VoidCallback? onAnalyse;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final bool none = shots.isEmpty;
    return OnboardingPanel(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      gap: 16,
      children: <Widget>[
        DropArea(
          icon: OnboardingGlyphs.image,
          title: none ? 'Choose screenshots' : '${shots.length} of 5 added',
          hint: 'PNG / JPG · up to 5 images',
          onTap: shots.length >= 5 ? null : onPick,
        ),
        if (!none)
          Semantics(
            container: true,
            label: 'Screenshots added',
            child: SizedBox(
              height: 64 + 12 + 4,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(top: 12, right: 12, bottom: 4),
                itemCount: shots.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (BuildContext context, int i) =>
                    _Shot(shot: shots[i], onRemove: () => onRemove(i)),
              ),
            ),
          ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            PrimaryButton(
              label: none ? 'Choose files' : 'Analyse my style',
              icon: LandingIcons.sparkle,
              onPressed: none ? onPick : onAnalyse,
            ),
            GhostButton(
              label: 'Skip',
              icon: OnboardingGlyphs.skip,
              onPressed: onSkip,
            ),
          ],
        ),
      ],
    );
  }
}

/// One chosen screenshot: the 64px thumbnail, and its remove button drawn
/// 24px at the corner with a 44px target.
class _Shot extends StatelessWidget {
  const _Shot({required this.shot, required this.onRemove});

  final PickedImage shot;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 64,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0x1AFFFFFF)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Semantics(
                image: true,
                label: shot.name,
                child: Image.memory(
                  shot.bytes,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) =>
                      const ColoredBox(color: LandingColors.glass),
                ),
              ),
            ),
          ),
          Positioned(
            right: -12,
            top: -12,
            child: LandingPressable(
              onTap: onRemove,
              semanticLabel: 'Remove ${shot.name}',
              builder: (BuildContext context, bool pressed) => SizedBox(
                width: LandingSize.hit,
                height: LandingSize.hit,
                child: Center(
                  child: Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: LandingColors.black,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0x66FFFFFF)),
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        '×',
                        style: LandingType.body(
                          14,
                          weight: FontWeight.w700,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The dashed area that opens the picker. A real button: its name is the
/// title and the hint.
class DropArea extends StatelessWidget {
  const DropArea({
    required this.icon,
    required this.title,
    required this.hint,
    required this.onTap,
    super.key,
  });

  final LandingGlyph icon;
  final String title;
  final String hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onTap,
      enabled: onTap != null,
      semanticLabel: '$title. $hint',
      builder: (BuildContext context, bool pressed) => Opacity(
        opacity: onTap == null ? 0.5 : 1,
        child: CustomPaint(
          painter: _DashedEdge(
            color: pressed ? LandingColors.lavender : const Color(0x80FFFFFF),
          ),
          child: Container(
            constraints: const BoxConstraints(minHeight: 120),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: pressed ? const Color(0x14B8B0FF) : LandingColors.glass,
              borderRadius: BorderRadius.circular(24),
            ),
            child: ExcludeSemantics(
              child: Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0x17FFFFFF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: LandingIcon(
                      icon,
                      size: 20,
                      color: LandingColors.lavender,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          style: LandingType.body(
                            16,
                            weight: FontWeight.w700,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          hint,
                          style: LandingType.body(
                            13,
                            height: 1.5,
                            color: LandingColors.ink62,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The web's `border-2 border-dashed`: Flutter has no dashed border, so the
/// rounded edge is drawn in dashes.
class _DashedEdge extends CustomPainter {
  const _DashedEdge({required this.color});

  final Color color;

  static const double _dash = 6;
  static const double _gap = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final RRect r = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1),
      const Radius.circular(23),
    );
    for (final PathMetric edge in (Path()..addRRect(r)).computeMetrics()) {
      double d = 0;
      while (d < edge.length) {
        canvas.drawPath(
          edge.extractPath(d, math.min(d + _dash, edge.length)),
          paint,
        );
        d += _dash + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedEdge old) => old.color != color;
}

/// The profile step on a phone — the web's `CVPhonePicker`, as
/// LandingOnbProfile draws it: why a phone has no PDF to hand and what to do
/// instead, then the white "Choose your LinkedIn PDF (or your CV)", then the
/// limits and the ghost "Skip for now".
class CvPhonePicker extends StatelessWidget {
  const CvPhonePicker({required this.onPick, required this.onSkip, super.key});

  /// Null while the previous upload is still being read.
  final VoidCallback? onPick;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const OnboardingPanel(
          children: <Widget>[
            OnboardingNoteRow(
              glyph: OnboardingGlyphs.phone,
              title: 'LinkedIn’s phone app can’t save a PDF.',
              why:
                  'Save it on linkedin.com from a computer, then send it to '
                  'this phone.',
            ),
            _NoteDivider(
              child: OnboardingNoteRow(
                glyph: OnboardingGlyphs.briefcase,
                title: 'No computer to hand?',
                why:
                    'Skip the PDF and pick your role instead. Your role sets '
                    'the plan I build for you.',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        OnboardingWidePill(
          label: 'Choose your LinkedIn PDF (or your CV)',
          icon: OnboardingGlyphs.doc,
          onPressed: onPick,
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  'PDF only · max 5 MB',
                  style: LandingType.body(
                    13,
                    height: 1.5,
                    color: LandingColors.ink55,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            GhostButton(
              label: 'Skip for now',
              icon: OnboardingGlyphs.skip,
              onPressed: onSkip,
            ),
          ],
        ),
      ],
    );
  }
}

/// A panel row under a hairline (the second note of the profile board).
class _NoteDivider extends StatelessWidget {
  const _NoteDivider({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(top: 14),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: LandingColors.hairline)),
    ),
    child: child,
  );
}

/// The web's `CompanyPagePicker`: the pages the connected account manages.
///
/// A company brand must be grounded in a real page, so there is no "set it up
/// later" here. When no page can be used, the only ways forward are the web's
/// two: connect a different company account, or switch to a personal brand.
class CompanyPagePanel extends StatefulWidget {
  const CompanyPagePanel({
    required this.load,
    required this.onPick,
    required this.onReconnect,
    required this.onSwitchToPersonal,
    super.key,
  });

  final Future<CompanyPageOptions> Function() load;
  final void Function(String id, String name) onPick;
  final VoidCallback onReconnect;
  final VoidCallback onSwitchToPersonal;

  @override
  State<CompanyPagePanel> createState() => _CompanyPagePanelState();
}

class _CompanyPagePanelState extends State<CompanyPagePanel> {
  late final Future<CompanyPageOptions> _pages = widget.load();

  Widget _options() => Wrap(
    alignment: WrapAlignment.center,
    spacing: 12,
    runSpacing: 12,
    children: <Widget>[
      GhostButton(
        label: 'Another company profile',
        icon: OnboardingGlyphs.building,
        onPressed: widget.onReconnect,
      ),
      GhostButton(
        label: 'Switch to personal brand',
        icon: OnboardingGlyphs.user,
        onPressed: widget.onSwitchToPersonal,
      ),
    ],
  );

  Widget _note(String text, {bool alert = false, double size = 14}) {
    final Widget line = Text(
      text,
      textAlign: TextAlign.center,
      style: LandingType.body(
        size,
        weight: alert ? FontWeight.w600 : FontWeight.w400,
        height: 1.6,
        color: alert ? LandingColors.error : LandingColors.ink62,
      ),
    );
    return alert ? Semantics(liveRegion: true, child: line) : line;
  }

  Widget _panel(List<Widget> children) => OnboardingPanel(
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
    gap: 16,
    children: children,
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CompanyPageOptions>(
      future: _pages,
      builder: (BuildContext context, AsyncSnapshot<CompanyPageOptions> snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const DockHint(
            text: 'Pulling your company pages from LinkedIn…',
          );
        }
        final CompanyPageOptions? options = snap.data;
        final String? error = snap.hasError
            ? 'Failed to fetch company pages.'
            : (options?.needsManualInput ?? false)
            ? (options?.message ??
                  'LinkedIn needs reconnecting with company permissions.')
            : null;
        if (error != null) {
          return _panel(<Widget>[_note(error, alert: true), _options()]);
        }
        final List<CompanyPage> pages = options?.pages ?? const <CompanyPage>[];
        if (pages.isEmpty) {
          return _panel(<Widget>[
            _note(
              "This LinkedIn account doesn't manage any Company Pages. "
              'Connect a different account that admins a Company Page, or '
              'switch to a Personal brand.',
            ),
            _options(),
          ]);
        }
        return _panel(<Widget>[
          Semantics(
            label: 'Your company pages',
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final (int i, CompanyPage page)
                    in pages.indexed) ...<Widget>[
                  if (i > 0) const SizedBox(height: 8),
                  _PageRow(
                    page: page,
                    onTap: () => widget.onPick(page.id, page.name),
                  ),
                ],
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _note('Not the page you wanted?', size: 13),
              const SizedBox(height: 12),
              _options(),
            ],
          ),
        ]);
      },
    );
  }
}

/// A page the user can pick: a glass row of at least 56px with the page's
/// initial on a lavender tile, its name, "Company Page", and the arrow.
class _PageRow extends StatelessWidget {
  const _PageRow({required this.page, required this.onTap});

  final CompanyPage page;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String initial = page.name.isEmpty
        ? ''
        : page.name.characters.first.toUpperCase();
    return LandingPressable(
      onTap: onTap,
      semanticLabel: '${page.name}, Company Page',
      builder: (BuildContext context, bool pressed) => Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: pressed ? const Color(0x14FFFFFF) : const Color(0x0AFFFFFF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: LandingColors.ghostLine),
        ),
        child: ExcludeSemantics(
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0x29B8B0FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  initial,
                  style: LandingType.body(15, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      page.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LandingType.body(15, weight: FontWeight.w600),
                    ),
                    Text(
                      'Company Page',
                      style: LandingType.body(13, color: LandingColors.ink55),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const LandingIcon(
                LandingIcons.arrowRight,
                size: 14,
                color: LandingColors.ink62,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The web's `CompanyDetailsForm` — everything a company document did not
/// say, prefilled with what it did.
///
/// The same four requirements as the web: a real description (40+
/// characters), an industry, at least one product or service, and a website.
/// The tagline is optional.
class CompanyDetailsPanel extends StatefulWidget {
  const CompanyDetailsPanel({
    required this.doc,
    required this.onSubmit,
    super.key,
  });

  final CompanyDoc? doc;
  final void Function({
    required String description,
    required String industry,
    required String tagline,
    required List<String> features,
    required String website,
  })
  onSubmit;

  @override
  State<CompanyDetailsPanel> createState() => _CompanyDetailsPanelState();
}

class _CompanyDetailsPanelState extends State<CompanyDetailsPanel> {
  late final TextEditingController _description = TextEditingController(
    text: widget.doc?.description ?? '',
  );
  late final TextEditingController _industry = TextEditingController(
    text:
        widget.doc != null &&
            !kGenericIndustry.contains(
              widget.doc!.industry.trim().toLowerCase(),
            )
        ? widget.doc!.industry
        : '',
  );
  late final TextEditingController _features = TextEditingController(
    text: (widget.doc?.features ?? const <String>[]).join('\n'),
  );
  late final TextEditingController _website = TextEditingController(
    text: widget.doc?.website ?? '',
  );
  late final TextEditingController _tagline = TextEditingController(
    text: widget.doc?.tagline ?? '',
  );

  @override
  void dispose() {
    _description.dispose();
    _industry.dispose();
    _features.dispose();
    _website.dispose();
    _tagline.dispose();
    super.dispose();
  }

  List<String> get _featureList => _features.text
      .split('\n')
      .map((String f) => f.trim())
      .where((String f) => f.isNotEmpty)
      .toList();

  bool get _canSubmit =>
      _description.text.trim().length >= 40 &&
      _industry.text.trim().length >= 2 &&
      _featureList.isNotEmpty &&
      _website.text.trim().length >= 3;

  @override
  Widget build(BuildContext context) {
    void changed(String _) => setState(() {});
    final int description = _description.text.trim().length;
    final int features = _featureList.length;

    return OnboardingPanel(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      gap: 16,
      children: <Widget>[
        LandingField(
          label: 'What your company does',
          controller: _description,
          multiline: true,
          minLines: 3,
          maxLines: 6,
          placeholder:
              "What you build, who it's for, and what makes you different "
              '(1-2 sentences)…',
          textCapitalization: TextCapitalization.sentences,
          onChanged: changed,
          hint: description > 0 && description < 40
              ? 'A little more detail helps — aim for a full sentence.'
              : null,
        ),
        LandingField(
          label: 'Industry',
          controller: _industry,
          placeholder: 'e.g. AI software, B2B SaaS, FinTech, Healthcare',
          onChanged: changed,
        ),
        LandingField(
          label: 'Products & services (one per line)',
          controller: _features,
          multiline: true,
          minLines: 4,
          maxLines: 8,
          placeholder: 'The specific things you offer, one per line',
          onChanged: changed,
          hint: features > 0
              ? '$features feature${features > 1 ? 's' : ''} — these anchor '
                    'your posts & poster callouts.'
              : 'Add at least one product or service.',
        ),
        LandingField(
          label: 'Website',
          controller: _website,
          keyboardType: TextInputType.url,
          placeholder: 'e.g. www.yourcompany.com',
          onChanged: changed,
        ),
        LandingField(
          label: 'Tagline (optional)',
          controller: _tagline,
          placeholder: 'Short positioning line (optional)',
          onChanged: changed,
        ),
        OnboardingWidePill(
          label: 'Save & continue',
          onPressed: _canSubmit
              ? () => widget.onSubmit(
                  description: _description.text,
                  industry: _industry.text,
                  tagline: _tagline.text,
                  features: _featureList,
                  website: _website.text,
                )
              : null,
        ),
      ],
    );
  }
}

/// The LinkedIn PDF that could not be used (LandingOnbPdfLevelCheck, the
/// web's CvFailureCard on a phone): the file's name and size, "I couldn’t
/// read that file" and why, then "Choose another file" and "Type my role
/// instead".
class CvFailureCard extends StatelessWidget {
  const CvFailureCard({
    required this.failure,
    required this.onPick,
    required this.onTypeRole,
    super.key,
  });

  final CvReadFailure failure;
  final VoidCallback onPick;
  final VoidCallback onTypeRole;

  @override
  Widget build(BuildContext context) {
    // The file row (the web's CvFailureCard): a 20px glass box, a 36px
    // lavender doc tile, the name, and "7.2 MB · Not read" in mono.
    final Widget fileRow = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0x0FFFFFFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x1AFFFFFF)),
      ),
      child: Row(
        children: <Widget>[
          ExcludeSemantics(
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0x17FFFFFF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const LandingIcon(
                LandingIcons.document,
                size: 18,
                color: LandingColors.lavender,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  failure.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LandingType.body(
                    15,
                    weight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                    text: '${failure.sizeLabel} · ',
                    children: const <InlineSpan>[
                      TextSpan(
                        text: 'Not read',
                        style: TextStyle(color: LandingColors.red),
                      ),
                    ],
                  ),
                  style: LandingType.mono(
                    12,
                    lineHeight: 16,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        LandingPanel(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              fileRow,
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ExcludeSemantics(
                    child: Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0x0FFFFFFF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0x1AFFFFFF)),
                      ),
                      child: const LandingIcon(
                        LandingIcons.alert,
                        size: 18,
                        color: LandingColors.ink88,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Semantics(
                        header: true,
                        child: Text(
                          'I couldn’t read that file',
                          style: LandingType.display(
                            20,
                            em: -0.03,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Semantics(
                liveRegion: true,
                child: Text(
                  failure.sentence,
                  style: LandingType.body(
                    15,
                    height: 1.6,
                    color: LandingColors.ink62,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        OnboardingWidePill(
          label: 'Choose another file',
          icon: OnboardingGlyphs.doc,
          onPressed: onPick,
        ),
        const SizedBox(height: 6),
        Center(
          child: GhostButton(
            label: 'Type my role instead',
            onPressed: onTypeRole,
          ),
        ),
      ],
    );
  }
}
