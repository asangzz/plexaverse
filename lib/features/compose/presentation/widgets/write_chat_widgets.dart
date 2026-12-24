import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../onboarding/presentation/widgets/chat_lane.dart';
import '../../domain/compose_draft.dart';
import '../../domain/write_chat_models.dart';
import '../../domain/write_chat_rules.dart';
import 'compose_image_view.dart';

/// The chat Write screen's pieces, in the Landing kit — the web's
/// `components/create/chat/ChatWidgets.tsx`. Stateless: every value and
/// callback comes from the page, which reads the controller.

/// Plexa's turn: her face, "Plexa", then the lines and any card under them.
class PlexaSays extends StatelessWidget {
  const PlexaSays({required this.children, this.busy = false, super.key});

  final List<Widget> children;

  /// A line still being worked on — a pulsing dot before it.
  final bool busy;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const PlexaAvatar(),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const PlexaLabel(),
              const SizedBox(height: 8),
              for (int i = 0; i < children.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: 12),
                children[i],
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

/// One of Plexa's lines.
class PlexaLine extends StatelessWidget {
  const PlexaLine(this.text, {this.busy = false, super.key});

  final String text;
  final bool busy;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      if (busy) ...<Widget>[
        const Padding(padding: EdgeInsets.only(top: 9), child: _Dot()),
        const SizedBox(width: 8),
      ],
      Expanded(
        child: Text(
          text,
          style: LandingType.body(
            16,
            lineHeight: 26,
            color: LandingColors.ink88,
          ),
        ),
      ),
    ],
  );
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: const BoxDecoration(
      color: LandingColors.lavender,
      shape: BoxShape.circle,
    ),
  );
}

/// A yellow line that is announced (a failure, a passed time).
class AlertLine extends StatelessWidget {
  const AlertLine(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      text,
      style: LandingType.body(15, lineHeight: 24, color: LandingColors.xp),
    ),
  );
}

/// The user's turn.
class YouSaid extends StatelessWidget {
  const YouSaid(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Semantics(
          label: 'You: $text',
          child: ExcludeSemantics(child: UserBubble(text: text)),
        ),
      ),
    ),
  );
}

/// A wrap of buttons under a turn.
class ChatActions extends StatelessWidget {
  const ChatActions({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 8, runSpacing: 8, children: children);
}

// ─── The topic ─────────────────────────────────────────────────────────────

/// The idea pool's topics — one row each, the source as its kicker.
class TopicList extends StatelessWidget {
  const TopicList({
    required this.ideas,
    required this.onPick,
    this.enabled = true,
    super.key,
  });

  final List<WriteIdea> ideas;
  final ValueChanged<WriteIdea> onPick;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      for (final WriteIdea idea in ideas)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: LandingPressable(
            enabled: enabled,
            semanticLabel: '${idea.source.label}: ${idea.label}',
            onTap: () => onPick(idea),
            builder: (BuildContext context, bool pressed) => AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              decoration: BoxDecoration(
                color: pressed ? LandingColors.ghostHover : LandingColors.glass,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: LandingColors.glassLine),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          idea.source.label,
                          style: LandingType.mono(
                            11,
                            color: LandingColors.ink50,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          idea.label,
                          style: LandingType.body(
                            15,
                            weight: FontWeight.w700,
                            lineHeight: 22,
                          ),
                        ),
                        if (idea.proof.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            idea.proof,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: LandingType.body(
                              13,
                              lineHeight: 19,
                              color: LandingColors.ink55,
                            ),
                          ),
                        ],
                        if (idea.steps.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            idea.steps.join(' → '),
                            style: LandingType.body(
                              13,
                              lineHeight: 19,
                              color: LandingColors.ink62,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const LandingIcon(
                    LandingIcons.chevronRight,
                    size: 18,
                    color: LandingColors.ink50,
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

/// A planner day's first answer: write the plan, or another topic — two
/// rows, as the web's `PlanChoice` and the board draw them (an icon tile,
/// the title, a line under it).
class PlanChoiceCard extends StatelessWidget {
  const PlanChoiceCard({
    required this.onPlan,
    required this.onOther,
    this.idea,
    this.disabled = false,
    super.key,
  });

  final WriteIdea? idea;
  final VoidCallback onPlan;
  final VoidCallback onOther;
  final bool disabled;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'The planned topic, or another',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _PlanRow(
          glyph: idea != null ? LandingIcons.pencil : LandingIcons.article,
          title: idea?.label ?? 'Go with the plan',
          sub: idea != null
              ? 'The planned topic'
              : 'Written from your field and experience',
          onTap: disabled ? null : onPlan,
        ),
        const SizedBox(height: 10),
        _PlanRow(
          glyph: LandingIcons.search,
          title: 'Pick another topic',
          sub: 'From your list, or tell Plexa something new',
          onTap: disabled ? null : onOther,
        ),
      ],
    ),
  );
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({
    required this.glyph,
    required this.title,
    required this.sub,
    required this.onTap,
  });

  final LandingGlyph glyph;
  final String title;
  final String sub;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onTap == null ? 0.5 : 1,
    child: LandingPressable(
      enabled: onTap != null,
      semanticLabel: '$title. $sub',
      onTap: onTap ?? () {},
      builder: (BuildContext context, bool pressed) => Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: pressed ? LandingColors.ghostHover : LandingColors.glass,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: LandingColors.glassLine),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0x0FFFFFFF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: LandingIcon(glyph, size: 18, color: LandingColors.ink88),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: LandingType.body(16, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sub,
                    style: LandingType.body(
                      13,
                      lineHeight: 18,
                      color: LandingColors.ink62,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const LandingIcon(
              LandingIcons.chevronRight,
              size: 18,
              color: LandingColors.ink50,
            ),
          ],
        ),
      ),
    ),
  );
}

// ─── The shape ─────────────────────────────────────────────────────────────

/// The shape step, as the web's `StructureCard`: the shape the post will be
/// written in on top ("Recommended for this post" while it is Plexa's pick,
/// else "Your pick"), every structure by category (Plexa's pick tagged
/// "Recommended"), then the steal, folded behind "Steal one". "Write my post"
/// is [StructureWriteBar], pinned at the foot by the page.
class StructurePicker extends StatelessWidget {
  const StructurePicker({
    required this.structures,
    required this.selectedId,
    required this.recommendedId,
    required this.reason,
    required this.onSelect,
    required this.stealController,
    required this.onStealText,
    required this.onStealScreenshot,
    required this.stealing,
    required this.stealError,
    this.disabled = false,
    super.key,
  });

  final WriteStructures structures;
  final String? selectedId;
  final String? recommendedId;
  final String? reason;
  final ValueChanged<String> onSelect;
  final TextEditingController stealController;
  final VoidCallback onStealText;
  final VoidCallback onStealScreenshot;
  final bool stealing;
  final String? stealError;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final List<WriteStructure> all = structures.all;
    WriteStructure? selected;
    for (final WriteStructure s in all) {
      if (s.id == selectedId) selected = s;
    }
    final bool isRecommended = selected != null && selected.id == recommendedId;
    final String kicker = selected != null
        ? 'Or pick another shape'
        : structures.familyLabel.isNotEmpty
        ? 'Shapes proven in ${structures.familyLabel}'
        : 'Proven shapes';
    final List<({StructureRole? role, List<WriteStructure> items})> rows =
        structuresByRole(all);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (selected != null) ...<Widget>[
          Text(
            isRecommended ? 'Recommended for this post' : 'Your pick',
            style: LandingType.mono(12, color: LandingColors.ink62),
          ),
          const SizedBox(height: 8),
          _StructureTile(
            structure: selected,
            selected: true,
            recommended: isRecommended,
            reason: isRecommended ? reason : null,
            onTap: null,
          ),
          const SizedBox(height: 16),
        ],
        if (rows.isNotEmpty) ...<Widget>[
          Text(kicker, style: LandingType.mono(12, color: LandingColors.ink62)),
          const SizedBox(height: 12),
        ],
        for (final ({StructureRole? role, List<WriteStructure> items}) row
            in rows) ...<Widget>[
          _RowHeading(role: row.role),
          const SizedBox(height: 8),
          // Sized by its tallest card (a fixed height clipped long names and
          // larger text); the row scrolls sideways, the next card peeking.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (int i = 0; i < row.items.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 10),
                    SizedBox(
                      width: 240,
                      child: _StructureTile(
                        structure: row.items[i],
                        selected: selectedId == row.items[i].id,
                        tag: row.items[i].id == recommendedId
                            ? 'Recommended'
                            : null,
                        onTap: disabled
                            ? null
                            : () => onSelect(row.items[i].id),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        _StealPanel(
          controller: stealController,
          onText: onStealText,
          onScreenshot: onStealScreenshot,
          busy: stealing,
          error: stealError,
          disabled: disabled,
        ),
      ],
    );
  }
}

/// A category's accent — the web's `ROLE_ACCENT` (components/planner/
/// slot-format.ts): teach #7B6CFF, story #3DD68C, opinion #F2B441.
Color structureRoleAccent(StructureRole role) => switch (role) {
  StructureRole.teach => const Color(0xFF7B6CFF),
  StructureRole.story => const Color(0xFF3DD68C),
  StructureRole.opinion => const Color(0xFFF2B441),
};

/// A shape row's heading, as the web's ScrollRow draws it: the category's
/// 8px accent dot, "Teach" in 14px semibold white and " · Something worth
/// saving" in normal weight white/55 — one line, cut short at the edge.
/// The rows of no category (an older server) read "More shapes", no dot.
class _RowHeading extends StatelessWidget {
  const _RowHeading({required this.role});

  final StructureRole? role;

  @override
  Widget build(BuildContext context) {
    final StructureRole? r = role;
    return Semantics(
      header: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 32),
        child: Row(
          children: <Widget>[
            if (r != null) ...<Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: structureRoleAccent(r),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: r == null ? 'More shapes' : r.label,
                  children: <InlineSpan>[
                    if (r != null)
                      TextSpan(
                        text: ' · ${r.purpose}',
                        style: LandingType.body(
                          14,
                          height: 1.45,
                          color: LandingColors.ink55,
                        ),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LandingType.body(
                  14,
                  weight: FontWeight.w600,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Write my post" pinned at the foot of the shape step (the board's bar
/// and the web's sticky one), with the shape it will be written in.
class StructureWriteBar extends StatelessWidget {
  const StructureWriteBar({
    required this.shapeName,
    required this.onWrite,
    this.disabled = false,
    super.key,
  });

  /// The selected shape's name; null when Plexa chooses as it writes.
  final String? shapeName;
  final VoidCallback onWrite;
  final bool disabled;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: LandingColors.black,
      border: Border(top: BorderSide(color: LandingColors.hairline)),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          PrimaryButton(
            label: 'Write my post',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: disabled ? null : onWrite,
          ),
          const SizedBox(height: 6),
          Text(
            shapeName != null
                ? 'Shape: $shapeName'
                : 'Plexa chooses the shape as it writes',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LandingType.mono(12, color: LandingColors.ink62),
          ),
        ],
      ),
    ),
  );
}

class _StructureTile extends StatelessWidget {
  const _StructureTile({
    required this.structure,
    required this.selected,
    required this.onTap,
    this.recommended = false,
    this.reason,
    this.tag,
  });

  final WriteStructure structure;
  final bool selected;
  final bool recommended;

  /// A lavender pill above the card's lines ("Recommended").
  final String? tag;
  final String? reason;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final List<String> steps = structure.steps.isNotEmpty
        ? structure.steps
        : structure.sequence
              .split('→')
              .map((String s) => s.trim())
              .where((String s) => s.isNotEmpty)
              .toList();
    // The board's card (LandingChatWriteShape): the top pick 18×20 / 24,
    // a row card 16 / 22; chosen, a 2px white edge on white 8%.
    final bool top = onTap == null;
    final List<String> kicker = <String>[
      if (structure.own)
        'Yours'
      else if (structure.badge.isNotEmpty)
        structure.badge,
      if (structure.hookLabel.isNotEmpty) structure.hookLabel,
    ];
    final String meta = <String>[
      structure.savedLine ?? structure.sourceLine,
      structure.lengthLine,
    ].where((String s) => s.isNotEmpty).join(' \u00b7 ');
    return LandingPressable(
      enabled: onTap != null,
      selected: selected,
      semanticLabel:
          '${structure.name}${structure.own ? ', yours' : ''}. ${structure.sequence}${recommended || tag != null ? '. Recommended' : ''}',
      onTap: onTap ?? () {},
      builder: (BuildContext context, bool pressed) => Container(
        padding: top
            ? const EdgeInsets.symmetric(horizontal: 20, vertical: 18)
            : const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0x14FFFFFF)
              : (pressed ? LandingColors.ghostHover : LandingColors.glass),
          borderRadius: BorderRadius.circular(top ? 24 : 22),
          border: Border.all(
            color: selected ? LandingColors.white : LandingColors.glassLine,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (tag != null) ...<Widget>[
              Container(
                constraints: const BoxConstraints(minHeight: 24),
                padding: const EdgeInsets.symmetric(horizontal: 9),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LandingSurfaces.lavender,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  tag!,
                  style: LandingType.mono(
                    11,
                    weight: FontWeight.w700,
                    color: LandingColors.lavenderInk,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (kicker.isNotEmpty) ...<Widget>[
              Text(
                kicker.join(' \u00b7 '),
                style: LandingType.mono(
                  12,
                  lineHeight: 18,
                  color: LandingColors.ink50,
                ),
              ),
              const SizedBox(height: 10),
            ],
            Text(
              structure.name,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: LandingType.display(
                top ? 19 : 18,
                em: -0.03,
                height: top ? 1.15 : 1.2,
              ),
            ),
            if (steps.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Wrap(
                spacing: 5,
                runSpacing: 5,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  for (int i = 0; i < steps.length && i < 6; i++) ...<Widget>[
                    if (i > 0)
                      ExcludeSemantics(
                        child: Text(
                          '\u2192',
                          style: LandingType.body(
                            12,
                            color: LandingColors.ink50,
                          ),
                        ),
                      ),
                    _StepPill(steps[i]),
                  ],
                ],
              ),
            ],
            if (meta.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                meta,
                style: LandingType.body(
                  13,
                  height: 1.5,
                  color: LandingColors.ink55,
                ),
              ),
            ],
            if (recommended &&
                reason != null &&
                reason!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    const TextSpan(
                      text: 'Why: ',
                      style: TextStyle(color: LandingColors.ink55),
                    ),
                    TextSpan(text: reason),
                  ],
                ),
                style: LandingType.body(
                  14,
                  height: 1.55,
                  color: LandingColors.ink88,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One step of a shape: the board's glass pill (26 high, 12px, 600).
class _StepPill extends StatelessWidget {
  const _StepPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 26),
    padding: const EdgeInsets.symmetric(horizontal: 9),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: LandingColors.glass,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: LandingColors.glassLine),
    ),
    child: Text(
      label,
      maxLines: 1,
      style: LandingType.body(
        12,
        weight: FontWeight.w600,
        color: LandingColors.ink88,
      ),
    ),
  );
}

class _StealPanel extends StatefulWidget {
  const _StealPanel({
    required this.controller,
    required this.onText,
    required this.onScreenshot,
    required this.busy,
    required this.error,
    required this.disabled,
  });

  final TextEditingController controller;
  final VoidCallback onText;
  final VoidCallback onScreenshot;
  final bool busy;
  final String? error;
  final bool disabled;

  @override
  State<_StealPanel> createState() => _StealPanelState();
}

/// Folded behind "Steal one", as on the web (only the fold is held here — a
/// UI flag; the steal itself lives in the controller).
class _StealPanelState extends State<_StealPanel> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final bool open = _open || widget.busy || widget.error != null;
    return LandingPanel(
      tone: PanelTone.glass,
      radius: 24,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Steal a post’s structure',
                      style: LandingType.body(15, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Paste a post you liked or add a screenshot. Plexa keeps its shape, never its words.',
                      style: LandingType.body(
                        13,
                        lineHeight: 19,
                        color: LandingColors.ink55,
                      ),
                    ),
                  ],
                ),
              ),
              if (!open) ...<Widget>[
                const SizedBox(width: 10),
                GhostButton(
                  label: 'Steal one',
                  onPressed: widget.disabled
                      ? null
                      : () => setState(() => _open = true),
                ),
              ],
            ],
          ),
          if (open) ...<Widget>[
            const SizedBox(height: 12),
            LandingField(
              label: 'The post you liked',
              placeholder: 'Paste the post here…',
              controller: widget.controller,
              multiline: true,
              minLines: 5,
              maxLength: 6000,
              enabled: !widget.busy && !widget.disabled,
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: widget.controller,
              builder: (BuildContext context, TextEditingValue v, _) {
                final String t = v.text.trim();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      'The text and the screenshot are read once and not kept.'
                      '${t.isNotEmpty && t.length < 80 ? ' Paste at least 80 characters.' : ''}',
                      style: LandingType.body(
                        13,
                        lineHeight: 19,
                        color: LandingColors.ink55,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ChatActions(
                      children: <Widget>[
                        PrimaryButton(
                          label: 'Read its structure',
                          busy: widget.busy,
                          onPressed:
                              widget.busy || widget.disabled || t.length < 80
                              ? null
                              : widget.onText,
                        ),
                        GhostButton(
                          label: 'Add a screenshot',
                          icon: LandingIcons.image,
                          onPressed: widget.busy || widget.disabled
                              ? null
                              : widget.onScreenshot,
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            if (widget.error != null) ...<Widget>[
              const SizedBox(height: 8),
              AlertLine(widget.error!),
            ],
          ],
        ],
      ),
    );
  }
}

// ─── The draft ─────────────────────────────────────────────────────────────

/// The post, its four tags, Plexa's changes marked; edit it by hand.
class DraftCard extends StatelessWidget {
  const DraftCard({
    required this.content,
    required this.changes,
    required this.editing,
    required this.editController,
    required this.onEdit,
    required this.onChanged,
    required this.onDoneEditing,
    this.style = PostStyle.slay,
    this.writtenFrom,
    this.busy = false,
    super.key,
  });

  final String content;
  final PostStyle style;
  final List<ChangedSpan> changes;
  final bool editing;
  final TextEditingController editController;
  final VoidCallback onEdit;
  final ValueChanged<String> onChanged;
  final VoidCallback onDoneEditing;
  final String? writtenFrom;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final List<Segment> segments = highlightSegments(content, changes);
    final bool marked = segments.any((Segment s) => s.changed);
    return LandingPanel(
      tone: PanelTone.night,
      radius: 28,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('Your post', style: LandingType.display(18, em: -0.02)),
          if (writtenFrom != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Written from $writtenFrom',
              style: LandingType.mono(11, color: LandingColors.ink50),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final (SlayStep s, bool ok) in draftTags(content, style))
                _SlayTag(step: s, ok: ok),
            ],
          ),
          const SizedBox(height: 14),
          if (editing) ...<Widget>[
            LandingField(
              label: 'Your post',
              hideLabel: true,
              controller: editController,
              multiline: true,
              minLines: 8,
              autofocus: true,
              onChanged: onChanged,
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: PrimaryButton(label: 'Done', onPressed: onDoneEditing),
            ),
          ] else ...<Widget>[
            SelectableText.rich(
              TextSpan(
                children: <InlineSpan>[
                  for (final Segment s in segments)
                    TextSpan(
                      text: s.text,
                      style: s.changed
                          ? LandingType.body(15, lineHeight: 24).copyWith(
                              backgroundColor: LandingColors.lavender
                                  .withValues(alpha: 0.22),
                              decoration: TextDecoration.underline,
                              decorationColor: LandingColors.lavender,
                            )
                          : LandingType.body(
                              15,
                              lineHeight: 24,
                              color: LandingColors.ink88,
                            ),
                    ),
                ],
              ),
            ),
            if (marked) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                'Plexa’s changes are marked.',
                style: LandingType.body(13, color: LandingColors.ink55),
              ),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: QuietButton(
                label: 'Edit it myself',
                icon: LandingIcons.pencil,
                onPressed: busy ? null : onEdit,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SlayTag extends StatelessWidget {
  const _SlayTag({required this.step, required this.ok});
  final SlayStep step;
  final bool ok;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${step.name}: ${ok ? 'there' : 'missing'}',
    child: ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
        decoration: BoxDecoration(
          color: LandingColors.glass,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: ok
                ? LandingColors.glassLine
                : LandingColors.xp.withValues(alpha: 0.6),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ok ? LandingColors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: ok ? null : Border.all(color: LandingColors.xp),
              ),
              child: Text(
                step.letter,
                style: LandingType.display(
                  12,
                  color: ok ? LandingColors.black : LandingColors.xp,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              ok ? step.name : '${step.name} missing',
              style: LandingType.body(
                12,
                weight: FontWeight.w600,
                color: ok ? LandingColors.ink88 : LandingColors.xp,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ─── The image ─────────────────────────────────────────────────────────────

class ImageStepCard extends StatelessWidget {
  const ImageStepCard({
    required this.image,
    required this.makingCard,
    required this.onCard,
    required this.onAnotherCard,
    required this.onPhoto,
    required this.onNone,
    required this.onContinue,
    this.photoError,
    super.key,
  });

  final ChatImage? image;
  final bool makingCard;
  final VoidCallback onCard;
  final VoidCallback onAnotherCard;
  final VoidCallback onPhoto;
  final VoidCallback onNone;
  final VoidCallback onContinue;
  final String? photoError;

  @override
  Widget build(BuildContext context) {
    final ChatImage? img = image;
    final String? uri = switch (img) {
      ChatCardImage(:final String dataUri) => dataUri,
      ChatPhotoImage(:final String dataUri) => dataUri,
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            ChipToggle(
              label: 'Card from the post',
              pressed: img is ChatCardImage,
              onPressed: onCard,
            ),
            ChipToggle(
              label: 'My own photo',
              pressed: img is ChatPhotoImage,
              onPressed: onPhoto,
            ),
            ChipToggle(
              label: 'Text only',
              pressed: img is ChatNoImage,
              onPressed: onNone,
            ),
          ],
        ),
        if (photoError != null) ...<Widget>[
          const SizedBox(height: 10),
          AlertLine(photoError!),
        ],
        const SizedBox(height: 12),
        // Another design for the card shown: the card stays, dimmed, under
        // the web's "Designing another card…".
        if (makingCard && img is ChatCardImage) ...<Widget>[
          Semantics(
            liveRegion: true,
            child: Text(
              'Designing another card…',
              style: LandingType.body(14, color: LandingColors.ink62),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (makingCard && img == null)
          Semantics(
            liveRegion: true,
            label: 'Designing your card…',
            child: const ExcludeSemantics(
              child: AspectRatio(
                aspectRatio: 4 / 5,
                child: LandingSkeleton(radius: 24),
              ),
            ),
          )
        else if (uri != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Semantics(
              image: true,
              label: img is ChatCardImage ? 'Your card' : 'Your photo',
              child: Opacity(
                opacity: makingCard ? 0.5 : 1,
                child: ComposeImageView(
                  image: ComposeImage(dataUri: uri, aiGenerated: false),
                ),
              ),
            ),
          ),
        if (img is ChatCardImage && !makingCard) ...<Widget>[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: QuietButton(
              label: 'Try another design',
              icon: LandingIcons.retry,
              onPressed: onAnotherCard,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: PrimaryButton(
            label: img is ChatNoImage
                ? 'Go without an image'
                : 'Use this image',
            onPressed: img == null || makingCard ? null : onContinue,
          ),
        ),
      ],
    );
  }
}

// ─── The time ──────────────────────────────────────────────────────────────

class TimingStepCard extends StatelessWidget {
  const TimingStepCard({
    required this.options,
    required this.chosenId,
    required this.onPick,
    required this.onContinue,
    required this.loading,
    required this.failed,
    super.key,
  });

  final List<TimingOption> options;
  final String? chosenId;
  final ValueChanged<String> onPick;
  final VoidCallback onContinue;
  final bool loading;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    if (loading && options.isEmpty) {
      return const LandingSkeleton(height: 64, radius: 20);
    }
    final bool any = options.any((TimingOption o) => !o.past);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (failed || options.isEmpty)
          PlexaLine(
            'I couldn’t read the times just now. You can keep it as a draft and set its time in Posts.',
          )
        else
          Semantics(
            container: true,
            label: 'When it goes out',
            child: Column(
              children: <Widget>[
                for (final TimingOption o in options)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: LandingPressable(
                      enabled: !o.past,
                      selected: o.id == chosenId,
                      semanticLabel:
                          '${timingKicker(o)}, ${clockLabel(o.localTime)}${o.past ? ', passed' : ''}',
                      onTap: () => onPick(o.id),
                      builder: (BuildContext context, bool pressed) => Opacity(
                        opacity: o.past ? 0.45 : 1,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: pressed
                                ? LandingColors.ghostHover
                                : LandingColors.glass,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: o.id == chosenId
                                  ? LandingColors.white
                                  : LandingColors.glassLine,
                              width: o.id == chosenId ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      timingKicker(o),
                                      style: LandingType.mono(
                                        11,
                                        color: LandingColors.ink50,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      o.past
                                          ? '${clockLabel(o.localTime)} · passed'
                                          : clockLabel(o.localTime),
                                      style: LandingType.display(20, em: -0.02),
                                    ),
                                    if (o.reason.isNotEmpty) ...<Widget>[
                                      const SizedBox(height: 4),
                                      Text(
                                        o.reason,
                                        style: LandingType.body(
                                          13,
                                          lineHeight: 19,
                                          color: LandingColors.ink62,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (o.id == chosenId)
                                const LandingIcon(LandingIcons.check, size: 18),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (!failed && options.isNotEmpty && !any) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            'Today’s times have passed. Keep it as a draft and give it a time in Posts.',
            style: LandingType.body(
              13,
              lineHeight: 20,
              color: LandingColors.ink55,
            ),
          ),
        ],
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerLeft,
          child: PrimaryButton(
            label: failed || options.isEmpty || !any
                ? 'Continue'
                : 'Use this time',
            // As on the web: with a time still to come, one must be chosen.
            onPressed:
                any &&
                    !failed &&
                    !options.any(
                      (TimingOption o) => o.id == chosenId && !o.past,
                    )
                ? null
                : onContinue,
          ),
        ),
      ],
    );
  }
}

// ─── The first comment ─────────────────────────────────────────────────────

class FirstCommentCard extends StatelessWidget {
  const FirstCommentCard({
    required this.controller,
    required this.onChanged,
    required this.stale,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool stale;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 24,
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            const LandingIcon(LandingIcons.comment, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'First comment',
                style: LandingType.body(15, weight: FontWeight.w700),
              ),
            ),
            LandingIconButton(
              glyph: LandingIcons.copy,
              label: 'Copy the first comment',
              tone: LandingIconButtonTone.glass,
              size: 44,
              iconSize: 16,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: controller.text));
                showLandingToast(context, 'Copied.');
              },
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'LinkedIn doesn’t let apps comment for you, so you post this yourself as soon as the post is live. It adds the detail the post leaves out.',
          style: LandingType.body(
            13,
            lineHeight: 19,
            color: LandingColors.ink55,
          ),
        ),
        if (stale) ...<Widget>[
          const SizedBox(height: 8),
          AlertLine(
            'Plexa wrote this for the first version of your post. Check it still fits, or change it here.',
          ),
        ],
        const SizedBox(height: 10),
        LandingField(
          label: 'First comment',
          hideLabel: true,
          controller: controller,
          multiline: true,
          minLines: 3,
          maxLength: 1250,
          onChanged: onChanged,
        ),
        const SizedBox(height: 6),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (BuildContext context, TextEditingValue v, _) => Text(
            '${v.text.length} / 1250 · no links or hashtags',
            style: LandingType.mono(11, color: LandingColors.ink50),
          ),
        ),
      ],
    ),
  );
}
