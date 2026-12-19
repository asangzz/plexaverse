/// The frame the LinkedIn task levels are drawn in, in the Landing style —
/// a port of the web's `components/contest/tasks/TaskSheet.tsx` and the
/// tokens of `components/contest/ui.tsx` (panel, kicker, pageTitle, lead,
/// meta, Dot, XpTag, textLink).
///
/// The comment level, the feed comments, the invites, a post-link claim,
/// following the top learners and the week's plan share it, so they read as
/// one product and do not drift a pixel apart — the reason the web gives its
/// sheets one `SheetShell`. Private to the level pages: the path's own
/// widgets keep theirs.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/router/zave_routes.dart';
import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../application/contest_controllers.dart';
import '../../../domain/contest_repository.dart';
import '../../../domain/contest_words.dart';

// ── Words, as the web's ui.tsx sets them ──────────────────────────────────

/// The level pages' type: the web's `kicker`, `pageTitle`, `sectionTitle`,
/// `cardTitle`, `lead` and `meta`, at phone size.
abstract final class LevelType {
  /// Mono 14, medium, white/62.
  static TextStyle get kicker =>
      LandingType.mono(14, weight: FontWeight.w500, color: LandingColors.ink62);

  /// Manrope 30 / 1.08 / 800 / -0.04em — a level's one heading.
  static TextStyle get pageTitle =>
      LandingType.display(30, weight: FontWeight.w800, em: -0.04, height: 1.08);

  /// Mono 22 / 1.15 / 500 / -0.01em.
  static TextStyle get sectionTitle =>
      LandingType.mono(22, weight: FontWeight.w500, em: -0.01, height: 1.15);

  /// Mono 18 / 1.2 / 500 / -0.01em.
  static TextStyle get cardTitle =>
      LandingType.mono(18, weight: FontWeight.w500, em: -0.01, height: 1.2);

  /// 17 / 1.7, white/62.
  static TextStyle get lead =>
      LandingType.body(17, height: 1.7, color: LandingColors.ink62);

  /// 14, white/55.
  static TextStyle get meta =>
      LandingType.body(14, height: 1.5, color: LandingColors.ink55);

  /// 15, white/88 — a panel's sentence.
  static TextStyle get body =>
      LandingType.body(15, height: 1.55, color: LandingColors.ink88);
}

/// The one failure a level names: a dot of the console's danger red and a
/// lighter red for the words, the way mint carries green on the black.
abstract final class LevelColors {
  static const Color wrongDot = Color(0xFFE5484D);
  static const Color wrongText = Color(0xFFFF9592);
  static const Color liveText = Color(0xFF6EE7B7);
  static const Color idleDot = Color(0x66FFFFFF);
}

// ── The frame ─────────────────────────────────────────────────────────────

/// The sheet: black, a 640px measure, the web's `px-4 pt-6 pb-16`, and
/// [children] with [gap] between them (`space-y-8`, or `space-y-6` for a
/// short state). The way back is a child, where each page puts it.
class LevelSheet extends StatelessWidget {
  const LevelSheet({
    required this.children,
    this.gap = 32,
    this.onRefresh,
    super.key,
  });

  final List<Widget> children;
  final double gap;

  /// Pull to refresh: re-read what the level is drawn from. Null for a
  /// sheet with nothing to re-read.
  final Future<void> Function()? onRefresh;

  static const double _measure = 640;

  @override
  Widget build(BuildContext context) {
    final Widget list = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final double side = math.max(
          LandingSize.gutter,
          (c.maxWidth - _measure) / 2,
        );
        // A column, not a lazy list: a sheet is a handful of blocks, and a
        // form scrolled out of a list's cache would lose what was typed.
        return SingleChildScrollView(
          physics: onRefresh == null
              ? null
              : const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(side, 24, side, 64),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < children.length; i++) ...<Widget>[
                if (i > 0) SizedBox(height: gap),
                children[i],
              ],
            ],
          ),
        );
      },
    );
    final Future<void> Function()? refresh = onRefresh;
    return Scaffold(
      backgroundColor: LandingColors.black,
      body: SafeArea(
        child: refresh == null
            ? list
            : RefreshIndicator(
                color: LandingColors.lavenderInk,
                backgroundColor: LandingColors.white,
                onRefresh: refresh,
                child: list,
              ),
      ),
    );
  }
}

/// The web's arrow-left (lucide `ArrowLeft`).
const LandingGlyph _arrowLeft = LandingGlyph(
  '<path d="m12 19-7-7 7-7"/><path d="M19 12H5"/>',
);

/// "Back to your levels" — a glass pill at the top of every sheet. The web's
/// `BackToPath`.
class LevelBack extends StatelessWidget {
  const LevelBack({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: LandingPressable(
        onTap: () => context.go(ZaveRoutes.contest),
        builder: (BuildContext context, bool pressed) => Container(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: pressed ? LandingColors.ghostHover : LandingColors.glass,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: LandingColors.glassLine),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const LandingIcon(_arrowLeft, size: 16),
              const SizedBox(width: 8),
              Text(
                'Back to your levels',
                style: LandingType.body(15, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A level's kicker, title, what it pays and its lead. The web's
/// `SheetHeader` — with Plexa at the right when the page has her (the web's
/// `flex items-end justify-between`).
class LevelHeader extends StatelessWidget {
  const LevelHeader({
    required this.kicker,
    required this.title,
    this.points,
    this.lead,
    this.beside,
    super.key,
  });

  final String kicker;
  final String title;

  /// What the level pays. Drawn only above zero: a level that pays nothing,
  /// or a removed day, names no figure.
  final int? points;
  final String? lead;

  /// Plexa, beside the header.
  final Widget? beside;

  @override
  Widget build(BuildContext context) {
    final int? pays = points;
    final String? l = lead;
    final Widget header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(kicker, style: LevelType.kicker),
        const SizedBox(height: 12),
        Semantics(header: true, child: Text(title, style: LevelType.pageTitle)),
        if (pays != null && pays > 0) ...<Widget>[
          const SizedBox(height: 12),
          LevelXp(points: pays),
        ],
        if (l != null && l.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Text(l, style: LevelType.lead),
        ],
      ],
    );
    final Widget? plexa = beside;
    if (plexa == null) return header;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(child: header),
        const SizedBox(width: 16),
        plexa,
      ],
    );
  }
}

/// A level's card: 24px corners, the glass line, white/6. The web's `panel`
/// at phone size, `p-5`.
class LevelPanel extends StatelessWidget {
  const LevelPanel({
    required this.child,
    this.padding = const EdgeInsets.all(20),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 24,
    padding: padding,
    child: SizedBox(width: double.infinity, child: child),
  );
}

/// A dot's tone: `live` green, `waiting` amber, `idle` quiet, `wrong` red.
enum LevelTone { live, waiting, idle, wrong }

/// The status dot, with its word — never a bare colour. The web's `Dot`.
class LevelDot extends StatelessWidget {
  const LevelDot({required this.tone, required this.label, super.key});

  final LevelTone tone;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (Color dot, Color text) = switch (tone) {
      LevelTone.live => (LandingColors.live, LevelColors.liveText),
      LevelTone.waiting => (LandingColors.xp, LandingColors.xp),
      LevelTone.idle => (LevelColors.idleDot, LandingColors.ink62),
      LevelTone.wrong => (LevelColors.wrongDot, LevelColors.wrongText),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ExcludeSemantics(
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            style: LandingType.body(14, height: 1.4, color: text),
          ),
        ),
      ],
    );
  }
}

/// The web's `XpBolt`: the amber bolt with its shine and glow.
const String _boltSvg =
    '<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">'
    '<defs>'
    '<linearGradient id="g" x1="6" y1="2" x2="16" y2="22" gradientUnits="userSpaceOnUse">'
    '<stop offset="0%" stop-color="#fff3b0"/>'
    '<stop offset="30%" stop-color="#ffd166"/>'
    '<stop offset="65%" stop-color="#f5a623"/>'
    '<stop offset="100%" stop-color="#b9770e"/>'
    '</linearGradient>'
    '<linearGradient id="s" x1="8" y1="3" x2="11" y2="13" gradientUnits="userSpaceOnUse">'
    '<stop offset="0%" stop-color="#ffffff" stop-opacity="0.55"/>'
    '<stop offset="100%" stop-color="#ffffff" stop-opacity="0"/>'
    '</linearGradient>'
    '</defs>'
    '<path d="M13 2L4 14h7.5L9 22l12-13h-7.5z" fill="url(#g)"/>'
    '<path d="M13 2L9.5 9.5H13.5L13 2Z" fill="url(#s)"/>'
    '</svg>';

class _Bolt extends StatelessWidget {
  const _Bolt();

  static const double size = 16;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          // The web's two drop-shadows, as a soft amber glow behind it.
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: const Color(0xFFFFD166).withValues(alpha: 0.35),
                blurRadius: 8,
              ),
            ],
          ),
          child: SvgPicture.string(_boltSvg, width: size, height: size),
        ),
      ),
    );
  }
}

/// "+60 XP" with the bolt — what a level pays. The web's `XpTag`; a screen
/// reader hears "+60 XP".
class LevelXp extends StatelessWidget {
  const LevelXp({required this.points, super.key});

  final int points;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: contestXp(points),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const _Bolt(),
          const SizedBox(width: 6),
          Text.rich(
            TextSpan(
              children: <InlineSpan>[
                TextSpan(text: '${signed(points)} '),
                TextSpan(
                  text: 'XP',
                  style: LandingType.display(
                    15,
                    weight: FontWeight.w700,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
            ),
            style: LandingType.display(15, color: LandingColors.xp).copyWith(
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// A link in a sentence: white, semibold, underlined at white/40, with a
/// full tap target. The web's `textLink` + `tapTarget`.
class LevelTextLink extends StatelessWidget {
  const LevelTextLink({
    required this.label,
    required this.onTap,
    this.size = 15,
    this.trailing,
    super.key,
  });

  final String label;
  final VoidCallback onTap;
  final double size;
  final LandingGlyph? trailing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  label,
                  style:
                      LandingType.body(
                        size,
                        weight: FontWeight.w600,
                        height: 1.4,
                      ).copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: LandingColors.fieldLine,
                        decorationThickness: 1,
                      ),
                ),
              ),
              if (trailing case final LandingGlyph glyph) ...<Widget>[
                const SizedBox(width: 6),
                LandingIcon(glyph, size: size),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// What a locked level shows in place of its form: which level comes first,
/// and the way back. The web's `LockedNotice`.
///
/// [detail] is the path node's own line, "Unlocks after Lesson part 3 of 3"
/// — read from `todayLockProvider`, never composed here.
class LevelLocked extends StatelessWidget {
  const LevelLocked({required this.detail, super.key});

  final String detail;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: LevelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const LevelDot(tone: LevelTone.idle, label: 'Not open yet'),
            const SizedBox(height: 8),
            Text(
              '$detail. Levels open one after another — finish or skip it first.',
              style: LevelType.body,
            ),
            LevelTextLink(
              label: 'Back to the path',
              onTap: () => context.go(ZaveRoutes.contest),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Could not load …" — a read that failed, with its sentence and a way to
/// ask again. The web says "Refresh the page"; a phone has no page to
/// refresh, so it has the button instead.
class LevelLoadError extends StatelessWidget {
  const LevelLoadError({
    required this.title,
    required this.message,
    required this.onRetry,
    super.key,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: LevelPanel(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            LevelDot(tone: LevelTone.idle, label: title),
            const SizedBox(height: 8),
            Text(message, style: LevelType.meta),
            const SizedBox(height: 16),
            GhostButton(label: 'Try again', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}

/// A refusal, in red, where the action was — with the way back to the path
/// when the refusal was the gate (409 LOCKED), whose cure is on the path.
class LevelAlert extends StatelessWidget {
  const LevelAlert({required this.message, this.backToPath = false, super.key});

  final String message;
  final bool backToPath;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            message,
            style: LandingType.body(
              14,
              height: 1.5,
              color: LevelColors.wrongText,
            ),
          ),
          if (backToPath)
            LevelTextLink(
              label: 'Back to the path',
              size: 14,
              onTap: () => context.go(ZaveRoutes.contest),
            ),
        ],
      ),
    );
  }
}

/// Where a finished level sends the learner: "Next: Comment on a top voice
/// →", the next open level on today's path, or "Back to the path" when
/// nothing else is open today. The web's `NextLevelButton` — the white pill.
class LevelNext extends ConsumerWidget {
  const LevelNext({required this.from, super.key});

  /// The kind of the level just finished.
  final PathNodeKind from;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NextLevel next = nextOpenLevel(
      ref.watch(contestPathProvider).value,
      from,
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: PrimaryButton(
        label: next.label,
        trailingIcon: LandingIcons.arrowRight,
        onPressed: () => context.go(next.route),
      ),
    );
  }
}

/// A run of bullet points, 15 / 1.55, white/88. The web's `list-disc`.
class LevelBullets extends StatelessWidget {
  const LevelBullets({required this.items, super.key});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = LevelType.body;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int i = 0; i < items.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ExcludeSemantics(
                child: SizedBox(width: 20, child: Text('•', style: style)),
              ),
              Expanded(child: Text(items[i], style: style)),
            ],
          ),
        ],
      ],
    );
  }
}

// ── Loading ───────────────────────────────────────────────────────────────

/// The shapes a sheet shows while its read is out. The back link is the
/// real one: a slow open must never leave someone without a way back.
/// The web's `SheetSkeleton`.
enum LevelSkeletonShape { feed, invites, plan, claim }

/// The header's outline: kicker, title, the lead's two lines, and Plexa's
/// corner where the sheet has her.
class LevelHeaderSkeleton extends StatelessWidget {
  const LevelHeaderSkeleton({this.plexa = false, super.key});

  final bool plexa;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              LandingSkeleton(width: 180, height: 14),
              SizedBox(height: 12),
              FractionallySizedBox(
                widthFactor: 0.8,
                child: LandingSkeleton(height: 34, radius: 12),
              ),
              SizedBox(height: 12),
              LandingSkeleton(height: 16),
              SizedBox(height: 8),
              FractionallySizedBox(
                widthFactor: 0.7,
                child: LandingSkeleton(height: 16),
              ),
            ],
          ),
        ),
        if (plexa) ...const <Widget>[
          SizedBox(width: 16),
          LandingSkeleton(width: 86, height: 96, radius: 18),
        ],
      ],
    );
  }
}

/// A sheet's body in outline.
class LevelBodySkeleton extends StatelessWidget {
  const LevelBodySkeleton({required this.shape, super.key});

  final LevelSkeletonShape shape;

  static Widget _line(double factor, {double height = 12}) =>
      FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: factor,
        child: LandingSkeleton(height: height),
      );

  static const Widget _fieldRow = Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      LandingSkeleton(height: 44, radius: 999),
      SizedBox(height: 12),
      LandingSkeleton(height: 44, radius: 999),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return switch (shape) {
      LevelSkeletonShape.feed => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const LandingSkeleton(width: 240, height: 44, radius: 999),
          const SizedBox(height: 32),
          LevelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _fieldRow,
                const SizedBox(height: 16),
                _line(0.65),
                const SizedBox(height: 16),
                _line(0.45),
              ],
            ),
          ),
          const SizedBox(height: 32),
          const LandingSkeleton(height: 150, radius: 22),
          const SizedBox(height: 32),
          const LandingSkeleton(height: 150, radius: 22),
        ],
      ),
      LevelSkeletonShape.invites => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const LandingSkeleton(height: 44, radius: 999),
          const SizedBox(height: 12),
          const LandingSkeleton(height: 44, radius: 999),
          const SizedBox(height: 32),
          LevelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _line(0.7, height: 16),
                const SizedBox(height: 16),
                const LandingSkeleton(height: 96, radius: 18),
                const SizedBox(height: 16),
                _line(0.85),
                const SizedBox(height: 16),
                const LandingSkeleton(width: 230, height: 52, radius: 999),
              ],
            ),
          ),
        ],
      ),
      LevelSkeletonShape.plan => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const LandingSkeleton(width: 160, height: 28, radius: 10),
          const SizedBox(height: 8),
          const LandingSkeleton(width: 200, height: 12),
          const SizedBox(height: 12),
          const LandingSkeleton(width: 170, height: 44, radius: 999),
          const SizedBox(height: 16),
          for (int i = 0; i < 5; i++) ...<Widget>[
            LevelPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const LandingSkeleton(width: 140, height: 12),
                            const SizedBox(height: 8),
                            _line(0.65, height: 20),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      const LandingSkeleton(width: 70, height: 12),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _line(0.9),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 4),
          const LandingSkeleton(width: 230, height: 52, radius: 999),
        ],
      ),
      LevelSkeletonShape.claim => LevelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const LandingSkeleton(width: 70, height: 12),
                      const SizedBox(height: 8),
                      _line(0.6, height: 20),
                      const SizedBox(height: 8),
                      const LandingSkeleton(width: 140, height: 12),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const LandingSkeleton(width: 90, height: 12),
              ],
            ),
            const SizedBox(height: 12),
            _fieldRow,
          ],
        ),
      ),
    };
  }
}

/// A sheet's body while its read is out, under one label a screen reader
/// hears. The header above it, where the page already has one, is real.
class LevelSheetSkeleton extends StatelessWidget {
  const LevelSheetSkeleton({
    required this.shape,
    this.label = 'Loading this week',
    super.key,
  });

  final LevelSkeletonShape shape;
  final String label;

  @override
  Widget build(BuildContext context) => LandingSkeletonGroup(
    label: label,
    child: LevelBodySkeleton(shape: shape),
  );
}

/// A link field in the kit's field — 54px, 20px corners, a white/40 edge on
/// white/6, the error under it — with what a URL needs and the kit's field
/// does not offer: no autocorrect and no suggestion strip. The web's `field`
/// with `type="url"`, `spellCheck={false}`.
class LevelLinkField extends StatelessWidget {
  const LevelLinkField({
    required this.label,
    required this.controller,
    required this.placeholder,
    this.focusNode,
    this.error,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  /// What a screen reader hears for the field.
  final String label;
  final TextEditingController controller;
  final String placeholder;
  final FocusNode? focusNode;
  final String? error;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final String? said = error;
    final bool hasError = said != null && said.isNotEmpty;
    OutlineInputBorder edge(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(LandingSize.fieldRadius),
      borderSide: BorderSide(color: c),
    );
    final Color idle = hasError ? LandingColors.error : LandingColors.fieldLine;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.send,
            autofillHints: const <String>[AutofillHints.url],
            autocorrect: false,
            enableSuggestions: false,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            cursorColor: LandingColors.white,
            style: LandingType.body(16, height: 1.25),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: LandingColors.glass,
              hintText: placeholder,
              hintMaxLines: 1,
              hintStyle: LandingType.body(16, color: LandingColors.ink50),
              constraints: const BoxConstraints(
                minHeight: LandingSize.fieldHeight,
              ),
              contentPadding: const EdgeInsets.fromLTRB(20, 17, 20, 17),
              border: edge(idle),
              enabledBorder: edge(idle),
              focusedBorder: edge(
                hasError ? LandingColors.error : LandingColors.fieldFocus,
              ),
            ),
          ),
        ),
        if (hasError) ...<Widget>[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              said,
              style: LandingType.body(
                13,
                height: 1.6,
                color: LevelColors.wrongText,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
