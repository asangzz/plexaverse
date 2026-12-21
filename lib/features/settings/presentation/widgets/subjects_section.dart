import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/engagement/top_voice_categories.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../../preferences/domain/user_preferences.dart';
import 'settings_section.dart';

/// **Comment topics** — what the day's curated posts are drawn from (the
/// Posting board's chips).
///
/// The one thing joining an imported post to a user. A post carries one of the
/// forty ids; a user carries the handful that match their work; the morning's
/// five are the intersection. Choosing none is not a setting with a sensible
/// default — it means the upper half of the comments screen is empty every
/// day, which looks exactly like a quiet day and says nothing.
///
/// ## Why it writes on dismiss rather than on every tap
///
/// Each tap would be a PATCH, and a user adjusting four subjects would fire
/// four writes against a rate-limited route to land one state. Worse, the
/// middle ones are states they never meant to be in — including, on the way
/// from one subject to another, the empty set, which is the value that turns
/// their curated feed off. The sheet holds a draft and commits once.
class SubjectsSection extends ConsumerWidget {
  const SubjectsSection({required this.preferences, super.key});

  final UserPreferences preferences;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<String> chosen = preferences.postCategories
        .where(isTopVoiceCategoryId)
        .toList(growable: false);

    return SettingsSection(
      title: 'Comment topics',
      lead: 'The posts you are shown to comment on.',
      boxed: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (chosen.isEmpty)
            const SettingsNote(
              'No topics yet — so no curated posts. Pick the ones you work in '
              'and they start tomorrow morning.',
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String id in chosen)
                  // Not individually removable here. The sheet is the one
                  // place this is edited, so there is exactly one path that
                  // can write an empty set and exactly one that can undo it.
                  _TopicChip(
                    label: topVoiceCategoryLabel(id),
                    onTap: () => _edit(context, ref, chosen),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          _SmallGhost(
            label: chosen.isEmpty ? 'Choose topics' : 'Edit topics',
            onTap: () => _edit(context, ref, chosen),
          ),
        ],
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    List<String> chosen,
  ) async {
    final List<String>? picked = await LandingSheet.show<List<String>>(
      context,
      builder: (BuildContext context) => _SubjectPicker(initial: chosen),
    );

    // Null is a dismissal, which is not the same as choosing nothing — and the
    // difference matters here, because choosing nothing turns the feed off.
    if (picked == null) return;
    await ref
        .read(preferencesControllerProvider.notifier)
        .setPostCategories(picked);
  }
}

/// A chosen topic — the board's lavender chip, 40 tall.
class _TopicChip extends StatelessWidget {
  const _TopicChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onTap,
      semanticLabel: '$label. Edit topics',
      builder: (BuildContext context, bool pressed) => ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                LandingColors.lavenderTabTop,
                LandingColors.lavenderTabBottom,
              ],
            ),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: LandingType.body(
              14,
              weight: FontWeight.w700,
              lineHeight: 18,
              color: LandingColors.lavenderInk,
            ),
          ),
        ),
      ),
    );
  }
}

/// The board's 40-tall ghost pill ("Edit topics"), inside a 44 hit area.
class _SmallGhost extends StatelessWidget {
  const _SmallGhost({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onTap,
      semanticLabel: label,
      builder: (BuildContext context, bool pressed) => ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          alignment: Alignment.centerLeft,
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: pressed ? LandingColors.ghostHover : LandingColors.glass,
              border: Border.all(color: LandingColors.ghostLine),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label,
              style: LandingType.body(
                14,
                weight: FontWeight.w700,
                lineHeight: 18,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SubjectPicker extends StatefulWidget {
  const _SubjectPicker({required this.initial});

  final List<String> initial;

  @override
  State<_SubjectPicker> createState() => _SubjectPickerState();
}

class _SubjectPickerState extends State<_SubjectPicker> {
  late final Set<String> _draft = widget.initial.toSet();

  @override
  Widget build(BuildContext context) {
    final List<MapEntry<String, String>> all = topVoiceCategories.entries
        .toList(growable: false);

    return LandingSheet(
      title: 'Comment topics',
      closeLabel: 'Close without saving',
      // Said plainly, because an empty set is a real choice with a
      // consequence the user cannot see from here.
      description: _draft.isEmpty
          ? 'None selected — no curated posts'
          : '${_draft.length} selected',
      footer: <Widget>[
        PrimaryButton(
          label: 'Save topics',
          size: LandingButtonSize.lg,
          expand: true,
          onPressed: () =>
              Navigator.of(context).pop(_draft.toList(growable: false)),
        ),
      ],
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (final MapEntry<String, String> c in all)
            ChipToggle(
              label: c.value,
              pressed: _draft.contains(c.key),
              onPressed: () => setState(() {
                if (!_draft.remove(c.key)) _draft.add(c.key);
              }),
            ),
        ],
      ),
    );
  }
}
