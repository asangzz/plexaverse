import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/plan_slot.dart';
import '../../domain/video_script.dart' show HandoffState;

/// A day's dot and words, as its details sheet heads them.
///
/// Kind first, because three of the four kinds are not about a post's
/// progress at all. A video script and the newsletter are work WE prepare and
/// the USER posts, so the publish ladder below — scheduled, published —
/// describes something that will never happen to them. Reading `status` on a
/// hand-off day is how the planner came to promise that a video script would
/// go out on its own.
({Color color, String label}) slotSignal(
  PlanSlot slot, {
  HandoffState? handoff,
}) {
  switch (slot.kind) {
    case DayKind.rest:
      return (color: LandingColors.tickOff, label: 'Rest day');
    case DayKind.videoScript:
      return switch (handoff) {
        null => (color: LandingColors.tickOff, label: 'Video'),
        HandoffState.notWritten => (
          color: LandingColors.tickOff,
          label: 'Script to write',
        ),
        HandoffState.ready => (color: LandingColors.xp, label: 'Ready to film'),
        HandoffState.posted => (color: LandingColors.live, label: 'Posted'),
      };
    case DayKind.article:
      return switch (handoff) {
        null => (color: LandingColors.tickOff, label: 'Newsletter'),
        HandoffState.notWritten => (
          color: LandingColors.tickOff,
          label: 'Newsletter to write',
        ),
        // Gold: the only state that needs the user to go and do something.
        HandoffState.ready => (color: LandingColors.xp, label: 'Ready to post'),
        HandoffState.posted => (color: LandingColors.live, label: 'Posted'),
      };
    case DayKind.post:
      break;
  }
  return switch (slot.status) {
    SlotStatus.published => (color: LandingColors.live, label: 'Published'),
    SlotStatus.approved => (color: LandingColors.live, label: 'Approved'),
    SlotStatus.generated => (
      color: LandingColors.white,
      label: 'Ready to approve',
    ),
    SlotStatus.generating => (
      color: LandingColors.periwinkle,
      label: 'Writing…',
    ),
    SlotStatus.planned => (
      color: LandingColors.tickOff,
      label: 'Not written yet',
    ),
  };
}
