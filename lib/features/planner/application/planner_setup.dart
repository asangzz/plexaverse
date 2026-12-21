import '../domain/plan_slot.dart';

/// The Planner's "Set up your week" stepper, as rules — the web's
/// `setupSteps`, `isSetupStepDone` and `initialSetupIndex`
/// (components/planner/slot-format.ts). Pure, so the levels' links and the
/// page agree on what a step is and when it is done.
enum SetupStepKind {
  post,
  image;

  static SetupStepKind? parse(String? raw) => switch (raw) {
    'post' => SetupStepKind.post,
    'image' => SetupStepKind.image,
    _ => null,
  };
}

class SetupStep {
  const SetupStep({
    required this.dayIndex,
    required this.kind,
    required this.weekday,
  });

  final int dayIndex;
  final SetupStepKind kind;

  /// "Monday".
  final String weekday;

  /// "Write Monday’s post" / "Add Monday’s image".
  String get label => switch (kind) {
    SetupStepKind.post => 'Write $weekday’s post',
    SetupStepKind.image => 'Add $weekday’s image',
  };

  @override
  bool operator ==(Object other) =>
      other is SetupStep && other.dayIndex == dayIndex && other.kind == kind;

  @override
  int get hashCode => Object.hash(dayIndex, kind);
}

const List<String> _weekdays = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const Map<String, String> _short = <String, String>{
  'mon': 'Monday',
  'tue': 'Tuesday',
  'wed': 'Wednesday',
  'thu': 'Thursday',
  'fri': 'Friday',
  'sat': 'Saturday',
  'sun': 'Sunday',
};

/// The slot's weekday in full ("Wed" → "Wednesday"), else by its index
/// (0 = Monday).
String setupWeekday(PlanSlot? slot, int index) {
  final String raw = (slot?.day ?? '').trim().toLowerCase();
  final String? named = raw.length >= 3 ? _short[raw.substring(0, 3)] : null;
  if (named != null) return named;
  return index >= 0 && index < _weekdays.length ? _weekdays[index] : 'This day';
}

/// Each post day's post, then its image, in week order — read from the
/// STORED slots, so a week planned before the playbook walks its own days.
List<SetupStep> setupSteps(List<PlanSlot> posts) {
  final List<SetupStep> out = <SetupStep>[];
  for (int i = 0; i < posts.length; i++) {
    final PlanSlot slot = posts[i];
    if (!slot.isPublishable) continue;
    final String day = setupWeekday(slot, i);
    out.add(SetupStep(dayIndex: i, kind: SetupStepKind.post, weekday: day));
    if (slot.wantsImage) {
      out.add(SetupStep(dayIndex: i, kind: SetupStepKind.image, weekday: day));
    }
  }
  return out;
}

/// Done from planner state alone: a post step once the slot has a post; an
/// image step once that post has an image, or the day is text only (the
/// levels' own rule).
bool isSetupStepDone(SetupStep step, PlanSlot? slot) {
  if (slot == null || !slot.hasPost) return false;
  if (step.kind == SetupStepKind.post) return true;
  return slot.textOnly ||
      (slot.fullImageUrl ?? '').isNotEmpty ||
      (slot.previewImageUrl ?? '').isNotEmpty;
}

/// Where a link lands: the asked-for step when it exists, else the first one
/// not done, else the last.
int initialSetupIndex(
  List<SetupStep> steps,
  List<bool> done, {
  int? day,
  SetupStepKind? kind,
}) {
  if (steps.isEmpty) return 0;
  if (day != null) {
    final int exact = steps.indexWhere(
      (SetupStep s) => s.dayIndex == day && (kind == null || s.kind == kind),
    );
    if (exact >= 0) return exact;
  }
  final int open = done.indexOf(false);
  return open >= 0 ? open : steps.length - 1;
}

/// Which step of a day is on screen (the web's `SetupView`).
enum SetupView { post, image, done }

/// The post day the set-up lands on: the asked-for one, else the first with
/// a step open, else the first (the web's `initialSetupDay`). Null with no
/// steps.
int? initialSetupDay(List<SetupStep> steps, List<bool> done, {int? day}) {
  if (steps.isEmpty) return null;
  if (day != null && steps.any((SetupStep s) => s.dayIndex == day)) {
    return day;
  }
  final int open = done.indexOf(false);
  return steps[open >= 0 ? open : 0].dayIndex;
}

/// Which step of a day to show (the web's `setupViewFor`): the image step
/// only once the post is written — it is made from the post; a step asked
/// for that is already done shows the day as set up, except an image step
/// asked for on a text-only day (its way to add one).
SetupView setupViewFor(
  List<SetupStep> daySteps,
  List<bool> done, {
  SetupStepKind? ask,
  bool textOnly = false,
}) {
  bool doneOf(SetupStepKind kind) {
    for (int i = 0; i < daySteps.length; i++) {
      if (daySteps[i].kind == kind && done[i]) return true;
    }
    return false;
  }

  if (!doneOf(SetupStepKind.post)) return SetupView.post;
  final int image = daySteps.indexWhere(
    (SetupStep s) => s.kind == SetupStepKind.image,
  );
  if (image < 0) return SetupView.done;
  if (!done[image]) return SetupView.image;
  if (ask == SetupStepKind.image && textOnly) return SetupView.image;
  return ask == SetupStepKind.image && !done.every((bool d) => d)
      ? SetupView.image
      : SetupView.done;
}
