import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/plan/plan_limit_sheet.dart';
import '../../../../core/plan/plan_refusal.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../compose/application/compose_controller.dart';
import '../../application/festive_controller.dart';
import '../../domain/festive_template.dart';
import 'ai_tool_image.dart';
import 'ai_tool_note.dart';
import 'ai_tool_sheet.dart';

/// **Customize poster** — the web's `FestiveCustomizer`.
///
/// Collect a company name, an occasion, a date, a message and a brand colour,
/// and get a composited poster back, paid by the plan. The web lays this out as a
/// two-column modal that stacks below 1024px; a phone only ever renders the
/// stacked form, so that is all this is.
///
/// ## Three deliberate departures
///
/// • **The logo is uploaded, not inlined.** The web reads the file into a
///   data URI with `FileReader` and posts that inline as `logoUrl`. A phone
///   photo is still megabytes after the picker downscales it, and base64 adds
///   a third on top, so sending it with the generate call would park that
///   upload in front of the generation round-trip. The pick uploads to storage
///   immediately instead — while the user is still typing — and generate
///   sends the short URL it returned. Nothing about that upload is kept here:
///   it is [FestivePosterController]'s, because its in-flight flag and
///   Generate's have to be the same gate.
/// • **Preset swatches instead of a colour wheel.** The app ships no
///   colour-picker package. The presets are the kit's signal colours plus white,
///   and a hex field takes anything else. Note the swatch renders the chosen
///   value: this is the one place in the app where a colour is DATA rather
///   than chrome, so it is not bound by "colour only names a status".
/// • **"Use as post" hands the poster over in memory.** The web stashes it
///   in `sessionStorage` and pushes `/create?source=festive`; the app hands
///   it to the composer through `ComposeHandoff` and pushes the same route.
///   "Save to my images" stays beside it: `POST /upload/image` turns the
///   inline data URI into a link the user can paste anywhere.
class FestiveCustomizerSheet extends ConsumerStatefulWidget {
  const FestiveCustomizerSheet({required this.template, super.key});

  final FestiveTemplate template;

  @override
  ConsumerState<FestiveCustomizerSheet> createState() =>
      _FestiveCustomizerSheetState();
}

class _FestiveCustomizerSheetState
    extends ConsumerState<FestiveCustomizerSheet> {
  final TextEditingController _company = TextEditingController();
  final TextEditingController _event = TextEditingController();
  final TextEditingController _message = TextEditingController();
  late final TextEditingController _hex = TextEditingController(
    text: const FestiveCustomizations().primaryColor,
  );

  DateTime? _date;

  /// The sheet's whole part in the logo flow: say what came back.
  ///
  /// The pick, the upload and the flag that gates the form are the
  /// controller's — see [FestivePosterController.pickLogo]. Only the snackbar
  /// is left here, because a `ScaffoldMessenger` needs a `BuildContext` and
  /// that is the one thing application/ cannot hold.
  Future<void> _pickLogo(FestivePosterController controller) async {
    final String? message = await controller.pickLogo();
    if (message == null || !mounted) return;
    showLandingToast(context, message);
  }

  /// `RRGGBB`, already upper-cased by the caller.
  static final RegExp _hexPattern = RegExp(r'^[0-9A-F]{6}$');

  /// The presets: the web's default plus the kit's signal colours and white.
  /// A brand colour the user has not thought about is better served by a
  /// palette that already belongs to the product than by an arbitrary rainbow,
  /// and the hex field below takes anything else.
  static const List<String> _swatches = <String>[
    '#7000FF',
    '#2F3AF7',
    '#AEB4FF',
    '#00DC82',
    '#FFD166',
    '#FFFFFF',
  ];

  @override
  void dispose() {
    _company.dispose();
    _event.dispose();
    _message.dispose();
    _hex.dispose();
    super.dispose();
  }

  /// What the user typed, and only that. `logoUrl` is filled in by the
  /// controller on its way out — see [FestivePosterController.generate].
  FestiveCustomizations get _values => FestiveCustomizations(
    companyName: _company.text,
    eventName: _event.text,
    additionalText: _message.text,
    date: _date,
    primaryColor: _normalisedHex,
  );

  /// `#RRGGBB`, upper-cased, with the `#` restored if the user dropped it.
  /// Falls back to the default rather than sending something the server's
  /// compositor cannot parse.
  String get _normalisedHex {
    String raw = _hex.text.trim().toUpperCase();
    if (raw.startsWith('#')) raw = raw.substring(1);
    final bool valid = raw.length == 6 && _hexPattern.hasMatch(raw);
    return valid ? '#$raw' : const FestiveCustomizations().primaryColor;
  }

  /// The chosen colour as a [Color], for the swatch preview. Never a token:
  /// this is the user's value being shown back to them.
  Color get _previewColor {
    final String hex = _normalisedHex.substring(1);
    return Color(int.parse('FF$hex', radix: 16));
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      // A poster is for an occasion, which can be behind or ahead. A year
      // either way covers every festival the template set carries.
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    // The sheet is dismissible while the picker is up, so it can be gone by
    // the time this returns.
    if (!mounted || picked == null) return;
    setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final FestiveCustomizerState customizer = ref.watch(
      festivePosterControllerProvider(widget.template.id),
    );
    final FestivePosterController controller = ref.read(
      festivePosterControllerProvider(widget.template.id).notifier,
    );

    return AiToolSheet(
      children: <Widget>[
        const LandingLabel('FESTIVE POSTER', size: 13),
        const SizedBox(height: 10),
        Semantics(
          header: true,
          child: Text(
            widget.template.name,
            style: LandingType.display(22, em: -0.02, height: 1.2),
          ),
        ),
        const SizedBox(height: 20),

        // ── Preview ───────────────────────────────────────────────────────
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: <Widget>[
              AiToolImage(
                source: customizer.run.hasPoster
                    ? customizer.run.poster!.imageUrl
                    : widget.template.previewUrl,
                aspectRatio: 1,
                label: customizer.run.hasPoster ? null : 'Preview',
              ),
              if (customizer.run.busy == FestivePosterBusy.generating)
                const Positioned.fill(child: _GeneratingVeil()),
            ],
          ),
        ),
        const SizedBox(height: 20),

        if (customizer.run.error != null) ...<Widget>[
          AiToolNoteRow(
            title: !customizer.run.insufficientXp
                ? 'That did not work'
                : (customizer.refusal?.isLimit ?? false)
                ? 'Limit reached'
                : 'Needs a plan',
            message: customizer.run.error!,
          ),
          const SizedBox(height: 16),
        ],

        if (customizer.run.hasPoster)
          _Result(
            savedUrl: customizer.run.savedUrl,
            saving: customizer.run.busy == FestivePosterBusy.saving,
            onSave: controller.save,
            onRegenerate: controller.reset,
            onUseAsPost: () => _useAsPost(
              customizer.run.savedUrl ?? customizer.run.poster!.imageUrl,
            ),
          )
        else
          ..._form(controller),
      ],
    );
  }

  /// "Use as post": the poster becomes the image of a new post in Write
  /// (`/create?source=festive`), titled for the occasion.
  void _useAsPost(String image) {
    ref
        .read(composeHandoffProvider.notifier)
        .hand(image, title: 'Happy ${widget.template.name}');
    final GoRouter router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push('${ZaveRoutes.create}?source=festive');
  }

  List<Widget> _form(FestivePosterController controller) {
    final FestiveCustomizerState customizer = ref.watch(
      festivePosterControllerProvider(widget.template.id),
    );
    // One gate for the whole form, and it is now one field rather than an
    // `||` of two. The half that used to live on this widget — the logo
    // upload's in-flight flag — was invisible to the other: Generate stayed
    // live through an upload, the tap read a `logoUrl` that was still null,
    // and the user spent a generation on a poster missing the logo they had
    // just picked.
    final bool busy = customizer.busy;

    return <Widget>[
      Row(
        children: <Widget>[
          Expanded(
            child: Text(
              customizer.logoUrl == null
                  ? 'Add your logo (optional)'
                  : 'Logo added — it will be composited onto the poster.',
              style: LandingType.body(14, color: LandingColors.ink62),
            ),
          ),
          const SizedBox(width: 12),
          GhostButton(
            label: customizer.logoUrl == null ? 'Choose' : 'Replace',
            icon: LandingIcons.image,
            busy: customizer.uploadingLogo,
            onPressed: busy ? null : () => _pickLogo(controller),
          ),
        ],
      ),
      const SizedBox(height: 20),

      LandingField(
        controller: _company,
        label: 'Company / brand name',
        placeholder: 'Your company name',
        textInputAction: TextInputAction.next,
        enabled: !busy,
      ),
      const SizedBox(height: 16),

      LandingField(
        controller: _event,
        label: 'Event name',
        placeholder: 'e.g. Happy ${widget.template.name}',
        hint: 'Optional. Replaces the poster headline.',
        textInputAction: TextInputAction.next,
        enabled: !busy,
      ),
      const SizedBox(height: 16),

      const LandingLabel('DATE', size: 13),
      const SizedBox(height: 8),
      GhostButton(
        label: _date == null
            ? 'Pick a date'
            : _values.formattedDate ?? 'Pick a date',
        icon: LandingIcons.menuCalendar,
        expand: true,
        onPressed: busy ? null : _pickDate,
      ),
      const SizedBox(height: 16),

      LandingField(
        controller: _message,
        label: 'Additional message',
        placeholder: 'Any extra line to include',
        hint: 'Optional. Replaces the poster subtitle.',
        multiline: true,
        minLines: 2,
        maxLines: 2,
        enabled: !busy,
      ),
      const SizedBox(height: 16),

      const LandingLabel('BRAND COLOUR', size: 13),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (final String swatch in _swatches)
            _Swatch(
              hex: swatch,
              selected: _normalisedHex == swatch,
              onTap: busy ? null : () => setState(() => _hex.text = swatch),
            ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            // Beside the field's input line, below its label.
            padding: const EdgeInsets.only(top: 40, right: 12),
            child: Container(
              height: 20,
              width: 20,
              decoration: BoxDecoration(
                color: _previewColor,
                shape: BoxShape.circle,
                border: Border.all(color: LandingColors.ghostLine),
              ),
            ),
          ),
          Expanded(
            child: LandingField(
              controller: _hex,
              label: 'Hex colour',
              placeholder: '#RRGGBB',
              enabled: !busy,
              maxLength: 7,
              onChanged: (String _) => setState(() {}),
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),

      // Two different halves of `busy`, deliberately, because they want
      // different faces. While the POSTER is being made or saved, the spinner
      // stops the dispatch on its own and `onPressed` stays non-null — a null
      // one would dim the button to 50% and make its own spinner nearly
      // invisible. While the LOGO is uploading the button must still refuse
      // the tap, but it must not spin: the spinner here means "your poster is
      // being made", the preview veil keys off `generating` alone, and a
      // button claiming to generate while nothing is generating is a lie the
      // user would wait on. `generate` refuses on either half regardless —
      // this only decides which refusal the user sees.
      PrimaryButton(
        label: 'Generate poster',
        expand: true,
        busy: customizer.run.isBusy,
        onPressed: customizer.uploadingLogo
            ? null
            : () async {
                final PlanRefusal? refusal = await controller.generate(_values);
                if (refusal != null && mounted) {
                  await PlanLimitSheet.show(context, refusal);
                }
              },
      ),
    ];
  }
}

/// What the sheet becomes once a poster exists.
///
/// "Use as post" is the white button, as on the web; "Save to my images"
/// (not "Download": saving produces a link the user can use) sits under it.
class _Result extends StatefulWidget {
  const _Result({
    required this.savedUrl,
    required this.saving,
    required this.onSave,
    required this.onRegenerate,
    required this.onUseAsPost,
  });

  final VoidCallback onUseAsPost;
  final String? savedUrl;
  final bool saving;
  final Future<void> Function() onSave;
  final VoidCallback onRegenerate;

  @override
  State<_Result> createState() => _ResultState();
}

class _ResultState extends State<_Result> {
  /// Two seconds of "Copied", the same window the engagement cards use.
  ///
  /// A ValueNotifier rather than setState: this swaps one label, and
  /// ARCHITECTURE.md asks for the narrower rebuild. Nothing else on this
  /// sheet should repaint because the clipboard changed.
  final ValueNotifier<bool> _copied = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _copied.dispose();
    super.dispose();
  }

  Future<void> _copy(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    _copied.value = true;
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    _copied.value = false;
  }

  @override
  Widget build(BuildContext context) {
    final String? savedUrl = widget.savedUrl;
    final bool saving = widget.saving;
    if (savedUrl != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const LandingChip(label: 'Saved', dot: LandingColors.live),
          const SizedBox(height: 12),
          LandingPanel(
            tone: PanelTone.glass,
            radius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: SelectableText(
              savedUrl,
              style: LandingType.mono(13, color: LandingColors.ink88),
            ),
          ),
          const SizedBox(height: 16),
          // Say something. Copying is invisible — the clipboard gives no
          // sign — so a button that silently succeeds is indistinguishable
          // from one that did nothing, and the natural response is to press
          // it again.
          ValueListenableBuilder<bool>(
            valueListenable: _copied,
            builder: (_, bool copied, _) => PrimaryButton(
              label: copied ? 'Copied' : 'Copy link',
              icon: copied ? LandingIcons.check : LandingIcons.copy,
              expand: true,
              onPressed: () => _copy(savedUrl),
            ),
          ),
          const SizedBox(height: 12),
          GhostButton(
            label: 'Use as post',
            expand: true,
            onPressed: widget.onUseAsPost,
          ),
          const SizedBox(height: 12),
          GhostButton(
            label: 'Start over',
            expand: true,
            onPressed: widget.onRegenerate,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        PrimaryButton(
          label: 'Use as post',
          expand: true,
          onPressed: saving ? null : widget.onUseAsPost,
        ),
        const SizedBox(height: 12),
        GhostButton(
          label: 'Save to my images',
          icon: LandingIcons.download,
          expand: true,
          busy: saving,
          onPressed: () => widget.onSave(),
        ),
        const SizedBox(height: 12),
        GhostButton(
          label: 'Regenerate',
          icon: LandingIcons.retry,
          expand: true,
          onPressed: saving ? null : widget.onRegenerate,
        ),
        const SizedBox(height: 16),
        const AiToolNoteRow(
          title: 'The poster is not stored yet',
          message:
              'It came back inline with the response. Saving puts it in your '
              'image storage and gives you a link you can use anywhere.',
        ),
      ],
    );
  }
}

/// The "working on it" veil over the preview.
///
/// A plain white spinner on a dim of the black ground.
class _GeneratingVeil extends StatelessWidget {
  const _GeneratingVeil();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xC7000000),
    child: Semantics(
      liveRegion: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const SizedBox(
            height: 32,
            width: 32,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: LandingColors.white,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Generating your poster',
            style: LandingType.body(15, weight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'This takes a few seconds',
            style: LandingType.body(13, color: LandingColors.ink62),
          ),
        ],
      ),
    ),
  );
}

/// One brand-colour preset.
///
/// Selected is a white ring — the fill cannot carry the selection here
/// because the fill IS the value being chosen.
class _Swatch extends StatelessWidget {
  const _Swatch({required this.hex, required this.selected, this.onTap});

  final String hex;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = Color(int.parse('FF${hex.substring(1)}', radix: 16));

    return Semantics(
      button: true,
      selected: selected,
      label: hex,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: LandingSize.hit,
          width: LandingSize.hit,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              curve: Curves.easeOut,
              height: 36,
              width: 36,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? LandingColors.white
                      : LandingColors.ghostLine,
                  width: selected ? 3 : 1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
