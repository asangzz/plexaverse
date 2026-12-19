import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/zave/zave_dictate_button.dart';
import '../../domain/compose_draft.dart';

/// Where the draft's text came from, for the chip beside the author.
enum DraftOrigin {
  /// Written by Plexa and not changed since.
  ai,

  /// Written by Plexa, then changed by the user.
  edited,

  /// Typed or dictated by the user; no chip.
  hand,
}

/// The draft — LandingCreate's ink panel: who it goes out as, when, where
/// the text came from, and the post itself, edited in place.
class PostTextCard extends StatelessWidget {
  const PostTextCard({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.origin,
    required this.charCount,
    required this.nearLimit,
    this.authorName,
    this.authorImage,
    this.when,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final DraftOrigin origin;
  final int charCount;
  final bool nearLimit;

  /// The account or page it goes out as; null while that is still loading.
  final String? authorName;
  final String? authorImage;

  /// "Wed 25 Nov, 9:00" when it has a time.
  final String? when;

  @override
  Widget build(BuildContext context) {
    final (String, Color)? chip = switch (origin) {
      DraftOrigin.ai => ('AI draft', LandingColors.xp),
      DraftOrigin.edited => ('Edited by you', LandingColors.lavender),
      DraftOrigin.hand => null,
    };
    return LandingPanel(
      tone: PanelTone.ink,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (authorName != null) ...<Widget>[
                AvatarFace(size: 40, url: authorImage, name: authorName),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (authorName != null)
                      Text(
                        authorName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LandingType.body(15, weight: FontWeight.w700),
                      ),
                    Text(
                      when == null ? 'Draft' : 'Draft · $when',
                      style: LandingType.body(13, color: LandingColors.ink55),
                    ),
                  ],
                ),
              ),
              if (chip != null) ...<Widget>[
                const SizedBox(width: 8),
                LandingChip(label: chip.$1, dot: chip.$2),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            textField: true,
            label: 'Your post',
            hint: nearLimit
                ? '$charCount of ${ComposeDraft.charLimit} characters, near '
                      'the limit'
                : null,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              minLines: 6,
              maxLines: null,
              maxLength: ComposeDraft.charLimit,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              textCapitalization: TextCapitalization.sentences,
              cursorColor: LandingColors.white,
              style: LandingType.body(
                15,
                height: 1.7,
                color: LandingColors.ink88,
              ),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                counterText: '',
                hintText: 'What would you like to share on LinkedIn?',
                hintStyle: LandingType.body(
                  15,
                  height: 1.7,
                  color: LandingColors.ink50,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              // Speak the post instead of typing it. Hides itself where the
              // device cannot dictate. The field's own onChanged does not
              // fire for a programmatic write, so it reports here too.
              ZaveDictateButton(
                controller: controller,
                fieldId: 'compose.body',
                focusNode: focusNode,
                onChanged: onChanged,
              ),
              const Spacer(),
              // The count shows when it matters — near LinkedIn's limit.
              if (nearLimit)
                Text(
                  '$charCount/${ComposeDraft.charLimit} · near the limit',
                  style: LandingType.body(
                    12,
                    weight: FontWeight.w600,
                    color: LandingColors.xp,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
