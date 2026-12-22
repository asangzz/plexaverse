import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/platform/file_picking.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../../preferences/domain/user_preferences.dart';
import '../../application/profile_controllers.dart';
import '../../domain/public_profile_words.dart';
import '../profile_format.dart';
import 'profile_kit.dart';

/// How the LinkedIn PDF sheet was left.
enum PdfSheetOutcome {
  /// Closed: done, later, or dismissed.
  closed,

  /// "Type my role" / "Type my role instead".
  typeRole,
}

/// "Add your LinkedIn PDF" — LandingProfilePdf (the web's
/// `EditProfileDialog`): where the page's and the CV's details come from,
/// and the one way to fill them in from LinkedIn — the profile saved as a
/// PDF, read by `POST /ai/parse-cv` and saved to the preferences (only the
/// fields the page and the CV show, and only those the PDF had).
///
/// The board's states: the two steps; "Reading your PDF" with the file's
/// name; refused before sending (not a PDF, over 5 MB); a failed read. Each
/// refusal offers "Choose another" and "Type my role".
Future<PdfSheetOutcome> showLinkedInPdfSheet(
  BuildContext context, {
  required bool? cvReady,
  bool offerTypeRole = true,
}) async {
  final PdfSheetOutcome? outcome = await LandingSheet.show<PdfSheetOutcome>(
    context,
    builder: (BuildContext ctx) =>
        _LinkedInPdfSheet(cvReady: cvReady, offerTypeRole: offerTypeRole),
  );
  return outcome ?? PdfSheetOutcome.closed;
}

class _LinkedInPdfSheet extends ConsumerStatefulWidget {
  const _LinkedInPdfSheet({required this.cvReady, required this.offerTypeRole});

  final bool? cvReady;
  final bool offerTypeRole;

  @override
  ConsumerState<_LinkedInPdfSheet> createState() => _LinkedInPdfSheetState();
}

class _LinkedInPdfSheetState extends ConsumerState<_LinkedInPdfSheet> {
  String? _fileName;
  PdfProblem? _refused;

  Future<void> _choose() async {
    final FilePickResult picked = await ref
        .read(filePickingProvider)
        .pick(extensions: const <String>['pdf']);
    if (!mounted) return;
    switch (picked) {
      case FilePickCancelled():
        return;
      case FilePickFailure():
        ref.read(linkedInPdfImportProvider.notifier).reset();
        setState(() => _refused = pdfReadProblem(null));
      case PickedFile():
        ref.read(linkedInPdfImportProvider.notifier).reset();
        final PdfProblem? bad = pdfFileProblem(picked);
        setState(() {
          _fileName = picked.name;
          _refused = bad;
        });
        if (bad == null) {
          await ref.read(linkedInPdfImportProvider.notifier).read(picked);
        }
    }
  }

  void _leave(PdfSheetOutcome outcome) => Navigator.of(context).pop(outcome);

  @override
  Widget build(BuildContext context) {
    final AsyncValue<bool> import = ref.watch(linkedInPdfImportProvider);
    final bool reading = import.isLoading;
    final PdfProblem? problem =
        _refused ?? (import.hasError ? pdfReadProblem(import.error) : null);

    final List<Widget> body;
    if (reading) {
      body = <Widget>[_Reading(fileName: _fileName ?? '')];
    } else if (problem != null) {
      body = <Widget>[
        ProfileAlert(title: problem.title, detail: problem.detail),
        PrimaryButton(
          label: 'Choose another',
          size: LandingButtonSize.lg,
          expand: true,
          onPressed: _choose,
        ),
        if (widget.offerTypeRole)
          GhostButton(
            label: 'Type my role',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: () => _leave(PdfSheetOutcome.typeRole),
          ),
      ];
    } else if (import.value == true) {
      body = <Widget>[
        const SavedLine(
          'Your details are updated. Your page and your CV show them now.',
        ),
        PrimaryButton(
          label: 'Done',
          size: LandingButtonSize.lg,
          expand: true,
          onPressed: () => _leave(PdfSheetOutcome.closed),
        ),
      ];
    } else {
      body = <Widget>[
        if (widget.cvReady == false)
          Text(
            kCvEmptyMessage,
            style: LandingType.body(
              14,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
        const _Step(
          n: 1,
          text:
              'LinkedIn makes this PDF on a computer: open your profile, '
              'select More, then Save to PDF.',
        ),
        const _Step(
          n: 2,
          text:
              'If the PDF is already on this device, choose it here. PDF '
              'only, up to 5 MB.',
        ),
        PrimaryButton(
          label: 'Choose the PDF',
          size: LandingButtonSize.lg,
          expand: true,
          onPressed: _choose,
        ),
        GhostButton(
          label: 'Do it later on a computer',
          size: LandingButtonSize.lg,
          expand: true,
          onPressed: () => _leave(PdfSheetOutcome.closed),
        ),
        if (widget.offerTypeRole)
          Center(
            child: UnderlinedAction(
              label: 'Type my role instead',
              onPressed: () => _leave(PdfSheetOutcome.typeRole),
            ),
          ),
      ];
    }

    return PopScope(
      canPop: !reading,
      child: ProfileSheet(
        showClose: !reading,
        title: 'Add your LinkedIn PDF',
        description:
            'It fills in your experience, so your posts sound like you.',
        children: body,
      ),
    );
  }
}

/// A numbered step: a 28px ring with the number, then the words.
class _Step extends StatelessWidget {
  const _Step({required this.n, required this.text});

  final int n;
  final String text;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: LandingColors.glass,
            shape: BoxShape.circle,
            border: Border.all(color: LandingColors.ghostLine),
          ),
          child: Text(
            '$n',
            style: LandingType.body(13, weight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: LandingType.body(
              15,
              height: 1.6,
              color: LandingColors.ink88,
            ),
          ),
        ),
      ],
    ),
  );
}

/// "Reading your PDF": the file's name, a bar, and what is being looked for.
class _Reading extends StatelessWidget {
  const _Reading({required this.fileName});

  final String fileName;

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.of(context).disableAnimations;
    return Semantics(
      liveRegion: true,
      label: 'Reading $fileName. Finding your roles, dates and skills.',
      child: ExcludeSemantics(
        child: LandingPanel(
          tone: PanelTone.nightCorner,
          radius: 24,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                fileName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LandingType.mono(15),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 8,
                  child: Stack(
                    children: <Widget>[
                      const Positioned.fill(
                        child: ColoredBox(color: Color(0x33FFFFFF)),
                      ),
                      FractionallySizedBox(
                        widthFactor: 0.4,
                        child: still
                            ? const _Fill()
                            : const _PulsingFill(child: _Fill()),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Finding your roles, dates and skills.',
                style: LandingType.body(14, color: LandingColors.ink62),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Fill extends StatelessWidget {
  const _Fill();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.all(Radius.circular(999)),
      gradient: LinearGradient(
        colors: <Color>[
          LandingColors.lavenderTabTop,
          LandingColors.lavenderTabBottom,
        ],
      ),
    ),
    child: SizedBox.expand(),
  );
}

/// The web's `animate-pulse` on the bar, only when motion is allowed.
class _PulsingFill extends StatefulWidget {
  const _PulsingFill({required this.child});

  final Widget child;

  @override
  State<_PulsingFill> createState() => _PulsingFillState();
}

class _PulsingFillState extends State<_PulsingFill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween<double>(begin: 1, end: 0.5).animate(_c),
    child: widget.child,
  );
}

/// "Your background" — LandingProfilePdf's last sheet ("Type my role
/// instead"): the role is the one thing the posts need; the LinkedIn headline
/// and About are optional, pasted from LinkedIn. An empty optional field is
/// left as it was, never wiped.
Future<void> showBackgroundSheet(BuildContext context) =>
    LandingSheet.show<void>(
      context,
      builder: (BuildContext ctx) => const _BackgroundSheet(),
    );

class _BackgroundSheet extends ConsumerStatefulWidget {
  const _BackgroundSheet();

  @override
  ConsumerState<_BackgroundSheet> createState() => _BackgroundSheetState();
}

class _BackgroundSheetState extends ConsumerState<_BackgroundSheet> {
  late final TextEditingController _role;
  late final TextEditingController _headline;
  late final TextEditingController _about;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    // Filled from what is on record each time the sheet opens.
    final UserPreferences? p = ref.read(preferencesControllerProvider).value;
    _role = TextEditingController(text: p?.profession ?? '');
    _headline = TextEditingController(text: p?.headline ?? '');
    _about = TextEditingController(text: p?.summary ?? '');
    for (final TextEditingController c in <TextEditingController>[
      _role,
      _headline,
      _about,
    ]) {
      c.addListener(_changed);
    }
    Future<void>.microtask(() {
      if (mounted) ref.read(profileDetailsSaveProvider.notifier).reset();
    });
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _role.dispose();
    _headline.dispose();
    _about.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final Map<String, dynamic> changes = <String, dynamic>{
      'profession': _role.text.trim(),
      if (_headline.text.trim().isNotEmpty) 'headline': _headline.text.trim(),
      if (_about.text.trim().isNotEmpty) 'summary': _about.text.trim(),
    };
    final bool ok = await ref
        .read(profileDetailsSaveProvider.notifier)
        .save(changes);
    if (ok && mounted) setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<bool> save = ref.watch(profileDetailsSaveProvider);
    final bool busy = save.isLoading;
    return PopScope(
      canPop: !busy,
      child: ProfileSheet(
        showClose: !busy,
        title: 'Your background',
        description:
            'Your role is the one thing we need. Paste the rest from LinkedIn '
            'if you have it.',
        children: <Widget>[
          LandingField(
            label: 'Your role',
            controller: _role,
            maxLength: 120,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.sentences,
          ),
          LandingField(
            label: 'LinkedIn headline (optional)',
            controller: _headline,
            placeholder: 'Paste it from your LinkedIn profile',
            maxLength: 220,
            textInputAction: TextInputAction.next,
          ),
          LandingField(
            label: 'About (optional)',
            controller: _about,
            placeholder: 'Paste your LinkedIn About',
            multiline: true,
            minLines: 3,
            maxLength: 2600,
          ),
          if (save.hasError)
            const ProfileAlert(
              title: 'We couldn’t save that',
              detail: 'Nothing changed. Try once more.',
            ),
          if (_saved)
            const SavedLine(
              'Saved. Your posts and your page use it from now on.',
            ),
          if (_saved)
            PrimaryButton(
              label: 'Done',
              size: LandingButtonSize.lg,
              expand: true,
              onPressed: () => Navigator.of(context).pop(),
            )
          else
            PrimaryButton(
              label: busy ? 'Saving…' : 'Save',
              busy: busy,
              size: LandingButtonSize.lg,
              expand: true,
              onPressed: _role.text.trim().isEmpty ? null : _save,
            ),
        ],
      ),
    );
  }
}
