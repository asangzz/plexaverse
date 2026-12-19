import 'package:flutter/widgets.dart' show Color;

import '../../../core/theme/landing/landing_tokens.dart';
import '../domain/calendar_post.dart';

/// Maps a post's status onto a Landing-kit dot colour and its words.
///
/// The single place the calendar decides what each state looks like; every
/// other file asks this function rather than picking a colour. A colour never
/// stands alone — every dot it paints sits beside [label], or under a legend
/// that names it.
///
/// | web (`STATUS_META`) | kit token                    | why |
/// |---------------------|------------------------------|-----|
/// | `published`         | [LandingColors.live]         | the kit's green — done, live |
/// | `pending_approval`  | [LandingColors.xp]           | gold — waiting on the user |
/// | `scheduled`         | [LandingColors.periwinkle]   | queued, the kit's blue-violet |
/// | `approved`          | [LandingColors.lavender]     | past the gate, queued |
/// | `failed`            | [LandingColors.red]          | the kit's red — needs the user |
/// | `draft`             | [LandingColors.ink50]        | inert, not a status colour |
({Color color, String label, String description}) calendarSignal(
  CalendarPostStatus status,
) => (
  color: switch (status) {
    CalendarPostStatus.published => LandingColors.live,
    CalendarPostStatus.approved => LandingColors.lavender,
    CalendarPostStatus.scheduled => LandingColors.periwinkle,
    CalendarPostStatus.pendingApproval => LandingColors.xp,
    CalendarPostStatus.failed => LandingColors.red,
    CalendarPostStatus.draft => LandingColors.ink50,
  },
  label: status.label,
  description: status.description,
);
