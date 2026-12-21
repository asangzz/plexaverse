import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/linkedin.dart';
import '../../../../core/plan/plan_limit_sheet.dart';
import '../../../../core/plan/plan_refusal.dart';
import '../../../../core/platform/image_picking.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/headshot_save_controller.dart';
import '../../application/headshots_controller.dart';
import '../../domain/headshot_session.dart';
import '../widgets/ai_tool_image.dart';
import '../widgets/ai_tool_note.dart';
import '../widgets/headshot_stepper.dart';

/// **The Visual Persona** — the web's `/headshots`.
///
/// Upload three to ten reference photos, pick a look and a background, get
/// four LinkedIn portraits back, paid by the plan. It is the roadmap's Level 1 Step 5,
/// which is why it has no nav entry on either platform: it is reached from the
/// mission that asks for it.
///
/// ## The deliberate departure: step 1 does not block step 2
///
/// The web gates "Select Looks" on three photos; here the gate is on the
/// generate button instead, so the looks and backgrounds can be seen and
/// chosen before the photos are in. The button that actually generates still
/// refuses, and says why.
///
/// This began as a workaround — the app once shipped no image picker, so
/// gating step 1 would have left three quarters of the screen unreachable
/// for a reason that had nothing to do with the user. `image_picker` has
/// since been wired (`core/platform/image_picking.dart`, used by the two
/// buttons in step 1), and the departure is kept because browsing the looks
/// first is the better order anyway.
///
/// ## What the web gets wrong here, and this does not
///
/// • "Download HD" is hover-only, so on a phone the results are a dead end.
///   There is nothing to hover here.
class HeadshotsPage extends ConsumerWidget {
  const HeadshotsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final HeadshotSession session = ref.watch(headshotsControllerProvider);
    final HeadshotsController controller = ref.read(
      headshotsControllerProvider.notifier,
    );

    return LandingScaffold(
      header: const LandingBackHeader(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: <Widget>[
          const _Intro(),
          const SizedBox(height: 20),
          HeadshotStepper(current: session.step),
          const SizedBox(height: 20),

          if (session.error != null) ...<Widget>[
            Semantics(
              liveRegion: true,
              child: AiToolNoteRow(
                title: _errorTitle(session, controller.refusal),
                message: session.error!,
              ),
            ),
            const SizedBox(height: 16),
          ],

          switch (session.step) {
            HeadshotStep.upload => _UploadStep(
              session: session,
              controller: controller,
            ),
            HeadshotStep.style => _StyleStep(
              session: session,
              controller: controller,
            ),
            HeadshotStep.generate => const _GeneratingStep(),
            HeadshotStep.results => _ResultsStep(
              session: session,
              controller: controller,
            ),
          },
        ],
      ),
    );
  }
}

String _errorTitle(HeadshotSession session, PlanRefusal? refusal) {
  if (!session.insufficientXp) return 'That did not work';
  return refusal?.isLimit ?? false ? 'Limit reached' : 'Needs a plan';
}

/// The page title, where the page sits in the roadmap, and what it makes.
class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      const LandingPageTitle(
        'Visual Persona',
        eyebrow: 'LEVEL 1 · STEP 5 OF 7',
      ),
      const SizedBox(height: 12),
      Text(
        'AI headshots for LinkedIn.',
        style: LandingType.body(15, color: LandingColors.ink62),
      ),
      const SizedBox(height: 12),
      const Align(
        alignment: Alignment.centerLeft,
        child: LandingChip(label: '4 portraits'),
      ),
    ],
  );
}

/// A glass card, the page's one surface.
class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 28,
    padding: const EdgeInsets.all(20),
    child: child,
  );
}

Widget _cardTitle(String text) => Semantics(
  header: true,
  child: Text(text, style: LandingType.body(18, weight: FontWeight.w700)),
);

TextStyle get _muted =>
    LandingType.body(15, height: 1.55, color: LandingColors.ink62);

/// Step 1 — reference photos.
class _UploadStep extends StatelessWidget {
  const _UploadStep({required this.session, required this.controller});

  final HeadshotSession session;
  final HeadshotsController controller;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _cardTitle('Upload reference photos'),
            const SizedBox(height: 8),
            Text(
              'The generator learns how you look from these. It works best '
              'with at least two waist-up photos mixed in with close-ups.',
              style: _muted,
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: GhostButton(
                    label: 'Choose photos',
                    icon: LandingIcons.image,
                    expand: true,
                    onPressed: () =>
                        _pick(context, controller, ImageSourceKind.gallery),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GhostButton(
                    label: 'Take one',
                    icon: LandingIcons.plus,
                    expand: true,
                    onPressed: () =>
                        _pick(context, controller, ImageSourceKind.camera),
                  ),
                ),
              ],
            ),
            if (session.photos.isNotEmpty) ...<Widget>[
              const SizedBox(height: 16),
              Text(
                '${session.photos.length} of $maxHeadshotPhotos photos',
                style: LandingType.mono(13, color: LandingColors.ink62),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (int i = 0; i < session.photos.length; i++)
                    _PhotoThumb(
                      source: session.photos[i],
                      onRemove: () => controller.removePhoto(i),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 16),
      const _Requirements(),
      const SizedBox(height: 16),
      PrimaryButton(
        label: 'Select looks',
        trailingIcon: LandingIcons.arrowRight,
        expand: true,
        onPressed: () => controller.goTo(HeadshotStep.style),
      ),
    ],
  );
}

/// The web's four-row "Requirements" card, word for word without its emoji
/// (no emoji in copy).
class _Requirements extends StatelessWidget {
  const _Requirements();

  static const List<String> _rules = <String>[
    'High quality, high resolution photos.',
    'Different outfits, backgrounds and expressions.',
    'Same hairstyle and beard.',
    'Looking directly at the camera. No silly faces.',
  ];

  @override
  Widget build(BuildContext context) => _Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _cardTitle('Requirements'),
        const SizedBox(height: 8),
        Text(
          'A few clear, everyday photos where your face is visible.',
          style: _muted,
        ),
        const SizedBox(height: 14),
        for (final String rule in _rules)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Padding(
                  padding: EdgeInsets.only(top: 3, right: 10),
                  child: LandingIcon(
                    LandingIcons.check,
                    size: 16,
                    color: LandingColors.live,
                  ),
                ),
                Expanded(
                  child: Text(rule, style: LandingType.body(15, height: 1.5)),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

/// One attached reference photo.
class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({required this.source, required this.onRemove});

  final String source;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Stack(
    children: <Widget>[
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 88,
          width: 88,
          child: AiToolImage(source: source),
        ),
      ),
      Positioned(
        top: 0,
        right: 0,
        child: LandingIconButton(
          glyph: LandingIcons.close,
          label: 'Remove photo',
          iconSize: 16,
          onPressed: onRemove,
        ),
      ),
    ],
  );
}

/// Step 2 — the look and the background.
class _StyleStep extends StatelessWidget {
  const _StyleStep({required this.session, required this.controller});

  final HeadshotSession session;
  final HeadshotsController controller;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      const LandingLabel('SELECT YOUR STYLE', size: 13),
      const SizedBox(height: 12),
      for (final HeadshotStyle style in HeadshotStyle.values) ...<Widget>[
        _StyleCard(
          style: style,
          selected: session.style == style,
          onTap: () => controller.chooseStyle(style),
        ),
        const SizedBox(height: 10),
      ],

      const SizedBox(height: 12),
      const LandingLabel('BACKGROUND', size: 13),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (final HeadshotBackground bg in HeadshotBackground.values)
            ChipToggle(
              label: bg.label,
              pressed: session.background == bg,
              showCheck: false,
              onPressed: () => controller.chooseBackground(bg),
            ),
        ],
      ),

      const SizedBox(height: 20),
      const AiToolNoteRow(
        title: 'Four portraits',
        message:
            'Generated together, on your plan. If any of the four fails, the '
            'whole run is refused.',
      ),

      if (!session.canGenerate) ...<Widget>[
        const SizedBox(height: 12),
        const AiToolNoteRow(
          title: 'Nothing to generate from',
          message:
              'Generating needs at least three reference photos. Add them '
              'with the buttons above. The button stays off rather than '
              'spending a request the server would refuse.',
        ),
      ],

      const SizedBox(height: 16),
      PrimaryButton(
        label: 'Generate headshots',
        expand: true,
        busy: session.generating,
        onPressed: session.canGenerate
            ? () async {
                final PlanRefusal? refusal = await controller.generate();
                if (refusal != null && context.mounted) {
                  await PlanLimitSheet.show(context, refusal);
                }
              }
            : null,
      ),
      const SizedBox(height: 10),
      GhostButton(
        label: 'Back',
        icon: LandingIcons.back,
        expand: true,
        onPressed: () => controller.goTo(HeadshotStep.upload),
      ),
    ],
  );
}

/// One look. Selected is the white line and a check.
class _StyleCard extends StatelessWidget {
  const _StyleCard({
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final HeadshotStyle style;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onTap,
    selected: selected,
    semanticLabel: '${style.label}. ${style.description}',
    builder: (BuildContext context, bool pressed) => AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: pressed ? LandingColors.ghostHover : LandingColors.glass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected ? LandingColors.white : LandingColors.glassLine,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  style.label,
                  style: LandingType.body(16, weight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  style.description,
                  style: LandingType.body(14, color: LandingColors.ink62),
                ),
              ],
            ),
          ),
          if (selected) ...<Widget>[
            const SizedBox(width: 12),
            const LandingIcon(
              LandingIcons.check,
              size: 18,
              color: LandingColors.live,
            ),
          ],
        ],
      ),
    ),
  );
}

/// Step 3 — waiting. A plain indicator: the wait is a minute or two.
class _GeneratingStep extends StatelessWidget {
  const _GeneratingStep();

  @override
  Widget build(BuildContext context) => _Card(
    child: Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: LandingColors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: _cardTitle('Creating your persona')),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Your photos are being read and four portraits drawn from them. '
            'This usually takes one to two minutes.',
            style: _muted,
          ),
        ],
      ),
    ),
  );
}

/// Step 4 — the four portraits.
class _ResultsStep extends ConsumerWidget {
  const _ResultsStep({required this.session, required this.controller});

  final HeadshotSession session;
  final HeadshotsController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      const Align(
        alignment: Alignment.centerLeft,
        child: LandingChip(label: 'Ready', dot: LandingColors.live),
      ),
      const SizedBox(height: 12),
      Semantics(
        header: true,
        child: Text(
          'Your headshots are ready',
          style: LandingType.display(24, em: -0.02, height: 1.2),
        ),
      ),
      const SizedBox(height: 20),

      for (int i = 0; i < session.results.length; i++) ...<Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          // 4:5 — LinkedIn's portrait crop, the same ratio the web uses.
          child: AiToolImage(source: session.results[i], aspectRatio: 4 / 5),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: _SaveHeadshot(index: i),
        ),
        const SizedBox(height: 16),
      ],

      Text(
        'Save one, then set it as your LinkedIn profile picture.',
        style: LandingType.body(14, color: LandingColors.ink62),
      ),
      const SizedBox(height: 12),
      // The web opens exactly this URL once a headshot is downloaded.
      GhostButton(
        label: 'Open my LinkedIn profile',
        trailingIcon: LandingIcons.external,
        expand: true,
        onPressed: () => openLinkAndReport(context, ref, linkedInOwnProfileUrl),
      ),

      const SizedBox(height: 16),
      PrimaryButton(
        label: session.finished ? 'Step complete' : 'Finish step',
        expand: true,
        busy: session.finishing,
        onPressed: session.finished ? null : controller.finishStep,
      ),
      const SizedBox(height: 10),
      GhostButton(
        label: 'Generate new',
        icon: LandingIcons.retry,
        expand: true,
        onPressed: controller.restart,
      ),
    ],
  );
}

/// Runs the picker and reports only what is worth reporting.
///
/// A cancelled picker says nothing — the user closed it on purpose. This
/// screen previously carried a note claiming the build shipped no photo
/// picker, which stopped being true when `image_picker` landed for the
/// composer; the note outlived the limitation and told users something false
/// about their own app.
Future<void> _pick(
  BuildContext context,
  HeadshotsController controller,
  ImageSourceKind source,
) async {
  final String? message = await controller.pickPhoto(source);
  if (message == null || !context.mounted) return;
  showLandingToast(context, message);
}

/// Saves one generated headshot.
///
/// This screen used to say saving "needs a package this build does not
/// ship" — true when written, and false since `share_plus` landed for the
/// banner mission. iOS's sheet carries "Save Image", so the portrait reaches
/// the camera roll without a photo-library write permission.
class _SaveHeadshot extends ConsumerWidget {
  const _SaveHeadshot({required this.index});

  final int index;

  /// The download and the flag that disables the button are
  /// [HeadshotSaveController]'s — the download outlives this button, which is
  /// rebuilt every time the session is published. Only the snackbar is left
  /// here, because a [ScaffoldMessenger] needs a [BuildContext] and that is
  /// the one thing application/ cannot hold. A dismissed sheet says nothing —
  /// the user closed it on purpose — which is what a null note means.
  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final String? note = await ref
        .read(headshotSaveControllerProvider.notifier)
        .save(index);
    if (note == null || !context.mounted) return;
    showLandingToast(context, note);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool busy = ref.watch(
      headshotSaveControllerProvider.select(
        (Set<int> open) => open.contains(index),
      ),
    );

    return GhostButton(
      label: 'Save',
      semanticLabel: 'Save headshot ${index + 1}',
      icon: LandingIcons.download,
      busy: busy,
      onPressed: busy ? null : () => _save(context, ref),
    );
  }
}
