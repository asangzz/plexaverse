/// Page tours — the web's `lib/guides/registry.ts`, word for word.
///
/// The first visit to a page below plays its tour once; the account's
/// `seenGuides` (read and written through `/mobile/v1/user/guides`) records
/// it, so it never plays again on any device. Settings → App → Product guides
/// clears the record. A step whose anchor is not on screen within 1.5 s is
/// skipped, so a tour degrades the way the web's does when a widget is
/// conditional. A step with no anchor is a centred card.
library;

/// One step: the [TourAnchor] ids it points at (tried in order — the first
/// painted one wins), its title and its line. No anchors → a centred card.
class TourStep {
  const TourStep({
    required this.title,
    required this.body,
    this.anchors = const <String>[],
  });

  final List<String> anchors;
  final String title;
  final String body;
}

class PageTour {
  const PageTour({
    required this.key,
    required this.route,
    required this.label,
    required this.steps,
  });

  /// The `seenGuides` key. A tour whose screen changed gets a NEW key, so
  /// everyone sees it once.
  final String key;

  /// The page it plays on (exact path).
  final String route;

  /// Shown as "1 of 3 · <label>".
  final String label;
  final List<TourStep> steps;
}

/// Every tour. Keys and copy are the web's; the web checks unknown keys.
const List<PageTour> pageTours = <PageTour>[
  PageTour(
    key: 'dashboard-v1',
    route: '/roadmap',
    label: 'Roadmap',
    steps: <TourStep>[
      TourStep(
        title: 'Welcome to Plexaverse',
        body:
            'A quick look at this page. Skip any time; you can watch it again '
            'in Settings → App.',
      ),
      TourStep(
        anchors: <String>['connections-checkpoint'],
        title: 'Your connections, once a week',
        body:
            'Tell Plexa your connection count once a week. The graph shows '
            'what your connect and invite levels add up to.',
      ),
      TourStep(
        anchors: <String>['open-planner'],
        title: 'Your week of posts',
        body:
            'Open the Planner to set up this week’s posts and your Thursday '
            'newsletter.',
      ),
      TourStep(
        anchors: <String>['sidebar-nav', 'sidebar-toggle'],
        title: 'Everything else is in the menu',
        body: 'Posts, Discover, your profile and Settings are all in the menu.',
      ),
      TourStep(
        title: 'That’s it, you’re set',
        body:
            'Today’s tasks are on your Levels path. A short tour like this '
            'shows the first time you open a new page. Watch any of them '
            'again in Settings → App.',
      ),
    ],
  ),
  PageTour(
    key: 'planner-v3',
    route: '/planner',
    label: 'Planner',
    steps: <TourStep>[
      TourStep(
        title: 'Your week, planned',
        body:
            'Three posts a week, on Monday, Wednesday and Friday. Most help '
            'your readers; one is your own story when you have one. Thursday '
            'is your newsletter; Tuesday and the weekend are rest.',
      ),
      TourStep(
        anchors: <String>['planner-setup'],
        title: 'Set up your week',
        body:
            'Write each post and add its image, one step at a time. With no '
            'story for a day, Plexa asks you one question instead of making '
            'one up.',
      ),
      TourStep(
        title: 'Every post is checked',
        body:
            'Each post is checked before it can go out: no hashtags, no '
            'links, nothing made up. Your own edits are never rewritten '
            'unless you ask.',
      ),
      TourStep(
        anchors: <String>['planner-chatgpt'],
        title: 'ChatGPT is optional',
        body:
            'Prefer writing in ChatGPT? Connect Plexaverse to it once and it '
            'can fill any day of your Planner. You never need it.',
      ),
    ],
  ),
  PageTour(
    key: 'create-v2',
    route: '/create',
    label: 'Write a post',
    steps: <TourStep>[
      TourStep(
        title: 'Write a post with Plexa',
        body:
            'Plexa asks what the post is about, picks a shape for it and '
            'writes it in your voice. Nothing goes to LinkedIn until you '
            'approve it.',
      ),
      TourStep(
        anchors: <String>['write-topics', 'create-generate'],
        title: 'Start with the topic',
        body:
            'Go with your plan, pick one of your stories, or tell Plexa '
            'something new.',
      ),
      TourStep(
        anchors: <String>['write-composer'],
        title: 'Or just tell Plexa',
        body:
            'Type what happened in a line or two. If Plexa needs more, it '
            'asks one question.',
      ),
    ],
  ),
  PageTour(
    key: 'studio-v1',
    route: '/studio',
    label: 'Plexa Studio',
    steps: <TourStep>[
      TourStep(
        title: 'Design posts that stop the scroll',
        body:
            'Studio is your canvas for carousels and posters. Start from a '
            'template, or let the AI Designer build one from a prompt.',
      ),
      TourStep(
        anchors: <String>['studio-canvas'],
        title: 'The canvas',
        body:
            'Drag to move, tap to edit text, and use the toolbar to add '
            'images and shapes.',
      ),
      TourStep(
        anchors: <String>['studio-ai'],
        title: 'Ask the AI Designer',
        body:
            'Describe what you want (“make the headline bolder, use our brand '
            'colours”) and it edits the design for you.',
      ),
    ],
  ),
  PageTour(
    key: 'comments-v1',
    route: '/comments',
    label: 'Comments',
    steps: <TourStep>[
      TourStep(
        title: 'Comments get you seen',
        body:
            'A good comment on a busy post puts your name in front of that '
            'author’s readers, often more than a post of your own.',
      ),
      TourStep(
        anchors: <String>['comment-card'],
        title: 'Three comments, ready to go',
        body:
            'Plexa picks a busy topic in your field and writes three comments '
            'meant to start a reply.',
      ),
      TourStep(
        anchors: <String>['comment-action'],
        title: 'Copy, then post it',
        body:
            'This copies the comment and opens LinkedIn. Find a recent post '
            'on the topic, paste it and send.',
      ),
    ],
  ),
  PageTour(
    key: 'connections-v1',
    route: '/connections',
    label: 'Connections',
    steps: <TourStep>[
      TourStep(
        title: 'Grow the right network',
        body:
            'Connections in your field mean your posts reach people who care '
            'about them. Plexa finds the people and writes the note.',
      ),
      TourStep(
        anchors: <String>['connection-card'],
        title: 'Four people, and one to message',
        body:
            'Four requests with a note for each, and one person you can '
            'message without connecting.',
      ),
      TourStep(
        anchors: <String>['connection-action'],
        title: 'Send the request',
        body:
            'This copies the note and opens LinkedIn search. Find the person, '
            'tap Connect and paste the note.',
      ),
    ],
  ),
];

PageTour? tourByKey(String key) {
  for (final PageTour t in pageTours) {
    if (t.key == key) return t;
  }
  return null;
}

/// The account's record of tours already played, read and written on the
/// server (`/mobile/v1/user/guides`).
abstract interface class SeenGuidesRepository {
  Future<Set<String>> fetch();

  /// Records one tour as played; returns the record after the write.
  Future<Set<String>> markSeen(String key);

  /// Clears every tour (`key == null`) or one, so it plays again.
  Future<Set<String>> reset({String? key});
}
