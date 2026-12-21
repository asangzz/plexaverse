/// "Watch how" — a short animated guide for every LinkedIn step Plexa cannot
/// do for the learner. A port of the web's `lib/linkedin-guides.ts` (owner,
/// 16 Dec 2026; the "Watch how" boards), word for word.
///
/// NOT VIDEO FILES, ON PURPOSE. A step is a sentence and a scene description:
/// when LinkedIn moves a button, this file changes and nothing is re-recorded.
///
/// NOT LINKEDIN'S LOOK. The scenes are neutral mock screens — no logo, no
/// brand blue, no real person. They show WHERE to tap.
///
/// TWO DEVICES. Phone steps are the LinkedIn app; computer steps are
/// linkedin.com. The player opens on the phone's steps in the app. A guide
/// whose task only works on a computer has no phone steps ([Guide.phone] is
/// null) and says so ([Guide.phoneNote]).
///
/// A step's words name the app's REAL buttons ("Send Request", "I've posted
/// it"): rename a button, rename its step — on both platforms.
library;

enum GuideId {
  comment,
  commentLink,
  discoverComment,
  connectNote,
  sentInvites,
  exportNumbers,
  firstComment,
  publishArticle,
  headline,
  about,
  banner,
  featuredGuide,
  followLearner,
  profilePdf,
}

enum GuideDevice { phone, computer }

/// One scene: what the stage draws for a step. Where a scene has a target,
/// the ring and the finger sit on it.
sealed class GuideScene {
  const GuideScene();
}

/// A Plexaverse screen: an optional card of text and the button to press.
class GuidePlexaScene extends GuideScene {
  const GuidePlexaScene({
    required this.button,
    this.text,
    this.tapButton = false,
  });
  final String? text;
  final String button;
  final bool tapButton;
}

enum GuidePostTarget { comment, commentMenu, none }

/// A post in a feed, with its action row.
class GuidePostScene extends GuideScene {
  const GuidePostScene({this.mine = false, this.comment, this.target});
  final bool mine;
  final String? comment;
  final GuidePostTarget? target;
}

class GuideField {
  const GuideField(this.label, this.value);
  final String label;
  final String value;
}

enum GuideFormTarget { field, button }

/// A text box (a comment, a note, a profile field, an article).
class GuideFormScene extends GuideScene {
  const GuideFormScene({
    required this.title,
    required this.fields,
    required this.button,
    this.target,
  });
  final String title;
  final List<GuideField> fields;
  final String button;
  final GuideFormTarget? target;
}

/// A menu: a bottom sheet on a phone, a drop-down on a computer.
class GuideMenuScene extends GuideScene {
  const GuideMenuScene({required this.items, required this.target, this.title});
  final String? title;
  final List<String> items;
  final int target;
}

enum GuideProfileSpot { pencil, banner, section }

/// A profile: its banner, name, buttons and an optional section. The target
/// is one of its buttons ([targetButton]) or a [spot].
class GuideProfileScene extends GuideScene {
  const GuideProfileScene({
    required this.buttons,
    this.section,
    this.targetButton,
    this.spot,
  });
  final List<String> buttons;
  final String? section;
  final int? targetButton;
  final GuideProfileSpot? spot;
}

/// A question LinkedIn asks in a box.
class GuideDialogScene extends GuideScene {
  const GuideDialogScene({
    required this.title,
    required this.buttons,
    required this.target,
    this.body,
  });
  final String title;
  final String? body;
  final List<String> buttons;
  final int target;
}

enum GuideTabsTarget { tab, button }

/// A page with tabs and a list under them.
class GuideTabsScene extends GuideScene {
  const GuideTabsScene({
    required this.title,
    required this.tabs,
    required this.selected,
    required this.rows,
    this.target,
    this.button,
  });
  final String title;
  final List<String> tabs;
  final int selected;
  final List<String> rows;
  final GuideTabsTarget? target;
  final String? button;
}

/// Keys or buttons pressed together.
class GuideKeysScene extends GuideScene {
  const GuideKeysScene({required this.keys, required this.caption});
  final List<String> keys;
  final String caption;
}

/// Plexaverse asking for a file.
class GuideUploadScene extends GuideScene {
  const GuideUploadScene({
    required this.label,
    required this.file,
    required this.button,
  });
  final String label;
  final String file;
  final String button;
}

class GuideStep {
  const GuideStep({
    required this.title,
    required this.line,
    required this.scene,
  });

  /// Short: what to do, as the step list and the progress read it.
  final String title;

  /// One line: how, and what to look for if it is not there.
  final String line;
  final GuideScene scene;
}

class Guide {
  const Guide({
    required this.id,
    required this.title,
    required this.short,
    required this.phone,
    required this.computer,
    this.phoneNote,
  });

  final GuideId id;

  /// "How to …" — the player's heading.
  final String title;

  /// The card's line: what the video shows.
  final String short;

  /// Steps on a phone (the LinkedIn app); null when it only works on a
  /// computer.
  final List<GuideStep>? phone;

  /// Said on a phone when [phone] is null.
  final String? phoneNote;

  /// Steps on a computer (linkedin.com).
  final List<GuideStep> computer;

  bool get computerOnly => phone == null;
}

/// How long one step stays on screen while playing.
const Duration guideStepDuration = Duration(milliseconds: 3200);

Guide guideById(GuideId id) =>
    linkedinGuides.firstWhere((Guide g) => g.id == id);

/// The steps a device shows: the computer's when the phone has none.
List<GuideStep> guideSteps(Guide guide, GuideDevice device) =>
    device == GuideDevice.phone && guide.phone != null
    ? guide.phone!
    : guide.computer;

/// "0:16" — how long the steps play.
String guideDuration(int steps) {
  final int s = (steps * guideStepDuration.inMilliseconds / 1000).round();
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

const List<Guide> linkedinGuides = <Guide>[
  Guide(
    id: GuideId.comment,
    title: 'How to post your comment',
    short: 'Copy it, open the post, paste, post',
    phone: <GuideStep>[
      GuideStep(
        title: 'Copy your comment',
        line:
            'Tap “Comment on LinkedIn”. Plexa copies your comment and opens the post.',
        scene: GuidePlexaScene(
          text:
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
          button: 'Comment on LinkedIn',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Tap Comment',
        line: 'Under the post, tap Comment.',
        scene: GuidePostScene(target: GuidePostTarget.comment),
      ),
      GuideStep(
        title: 'Paste it',
        line: 'Press and hold in the box, then tap Paste.',
        scene: GuideFormScene(
          title: 'Add a comment',
          fields: <GuideField>[
            GuideField(
              'Comment',
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
            ),
          ],
          button: 'Post',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Tap Post',
        line: 'Your comment goes up under the post, in your name.',
        scene: GuideFormScene(
          title: 'Add a comment',
          fields: <GuideField>[
            GuideField(
              'Comment',
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
            ),
          ],
          button: 'Post',
          target: GuideFormTarget.button,
        ),
      ),
      GuideStep(
        title: 'It is live',
        line: 'That’s it. Come back to Plexa for your next level.',
        scene: GuidePostScene(
          comment:
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
          target: GuidePostTarget.none,
        ),
      ),
    ],
    computer: <GuideStep>[
      GuideStep(
        title: 'Copy your comment',
        line:
            'Click “Comment on LinkedIn”. Plexa copies it and opens the post in a new tab.',
        scene: GuidePlexaScene(
          text:
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
          button: 'Comment on LinkedIn',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Click Comment',
        line: 'Under the post, click Comment.',
        scene: GuidePostScene(target: GuidePostTarget.comment),
      ),
      GuideStep(
        title: 'Paste it',
        line: 'Click in the box and press Ctrl + V (⌘ + V on a Mac).',
        scene: GuideFormScene(
          title: 'Add a comment',
          fields: <GuideField>[
            GuideField(
              'Comment',
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
            ),
          ],
          button: 'Post',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Click Post',
        line: 'Your comment goes up under the post, in your name.',
        scene: GuideFormScene(
          title: 'Add a comment',
          fields: <GuideField>[
            GuideField(
              'Comment',
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
            ),
          ],
          button: 'Post',
          target: GuideFormTarget.button,
        ),
      ),
      GuideStep(
        title: 'It is live',
        line: 'That’s it. Come back to the Plexa tab for your next level.',
        scene: GuidePostScene(
          comment:
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
          target: GuidePostTarget.none,
        ),
      ),
    ],
  ),
  Guide(
    id: GuideId.commentLink,
    title: 'How to copy the link to your comment',
    short: 'Comment, copy its link, paste it here',
    phone: <GuideStep>[
      GuideStep(
        title: 'Comment on a post',
        line:
            'Open your LinkedIn feed and comment on a post with something useful.',
        scene: GuidePostScene(target: GuidePostTarget.comment),
      ),
      GuideStep(
        title: 'Tap ⋯ on your comment',
        line:
            'Find your comment under the post and tap the three dots beside it.',
        scene: GuidePostScene(
          comment:
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
          target: GuidePostTarget.commentMenu,
        ),
      ),
      GuideStep(
        title: 'Copy link to comment',
        line: 'Tap “Copy link to comment”.',
        scene: GuideMenuScene(
          items: <String>['Copy link to comment', 'Edit', 'Delete'],
          target: 0,
        ),
      ),
      GuideStep(
        title: 'Paste it in Plexa',
        line:
            'Come back to Plexa, press and hold the link box, then tap Paste.',
        scene: GuideFormScene(
          title: 'Your comment links',
          fields: <GuideField>[
            GuideField('Link to your comment', 'linkedin.com/feed/update/…'),
          ],
          button: 'Send comment',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Tap Send comment',
        line: 'One link at a time. Then go and leave the next comment.',
        scene: GuideFormScene(
          title: 'Your comment links',
          fields: <GuideField>[
            GuideField('Link to your comment', 'linkedin.com/feed/update/…'),
          ],
          button: 'Send comment',
          target: GuideFormTarget.button,
        ),
      ),
    ],
    computer: <GuideStep>[
      GuideStep(
        title: 'Comment on a post',
        line:
            'Open your LinkedIn feed and comment on a post with something useful.',
        scene: GuidePostScene(target: GuidePostTarget.comment),
      ),
      GuideStep(
        title: 'Click ⋯ on your comment',
        line:
            'Find your comment under the post and click the three dots beside it.',
        scene: GuidePostScene(
          comment:
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
          target: GuidePostTarget.commentMenu,
        ),
      ),
      GuideStep(
        title: 'Copy link to comment',
        line: 'Click “Copy link to comment”.',
        scene: GuideMenuScene(
          items: <String>['Copy link to comment', 'Edit', 'Delete'],
          target: 0,
        ),
      ),
      GuideStep(
        title: 'Paste it in Plexa',
        line:
            'Go back to the Plexa tab, click the link box and press Ctrl + V (⌘ + V).',
        scene: GuideFormScene(
          title: 'Your comment links',
          fields: <GuideField>[
            GuideField('Link to your comment', 'linkedin.com/feed/update/…'),
          ],
          button: 'Send comment',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Click Send comment',
        line: 'One link at a time. Then go and leave the next comment.',
        scene: GuideFormScene(
          title: 'Your comment links',
          fields: <GuideField>[
            GuideField('Link to your comment', 'linkedin.com/feed/update/…'),
          ],
          button: 'Send comment',
          target: GuideFormTarget.button,
        ),
      ),
    ],
  ),
  Guide(
    id: GuideId.discoverComment,
    title: 'How to comment from Discover',
    short: 'Plexa drafts it, you post it, tell Plexa',
    phone: <GuideStep>[
      GuideStep(
        title: 'Tap Comment',
        line:
            'On a member’s post in Discover, tap Comment. Plexa drafts something specific.',
        scene: GuidePlexaScene(
          text: 'A member’s post in Discover',
          button: 'Comment',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Copy & open LinkedIn',
        line:
            'Read the draft, change it if you like, then tap “Copy & open LinkedIn”.',
        scene: GuidePlexaScene(
          text:
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
          button: 'Copy & open LinkedIn',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Comment and paste',
        line: 'On LinkedIn, tap Comment, press and hold, then Paste.',
        scene: GuideFormScene(
          title: 'Add a comment',
          fields: <GuideField>[
            GuideField(
              'Comment',
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
            ),
          ],
          button: 'Post',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Tap Post',
        line: 'Your comment goes up under the member’s post.',
        scene: GuideFormScene(
          title: 'Add a comment',
          fields: <GuideField>[
            GuideField(
              'Comment',
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
            ),
          ],
          button: 'Post',
          target: GuideFormTarget.button,
        ),
      ),
      GuideStep(
        title: 'Tell Plexa',
        line:
            'Back in Plexa, tap “I’ve posted it”. It counts as one of today’s comments.',
        scene: GuidePlexaScene(
          text: 'Did your comment go up?',
          button: 'I’ve posted it',
          tapButton: true,
        ),
      ),
    ],
    computer: <GuideStep>[
      GuideStep(
        title: 'Click Comment',
        line:
            'On a member’s post in Discover, click Comment. Plexa drafts something specific.',
        scene: GuidePlexaScene(
          text: 'A member’s post in Discover',
          button: 'Comment',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Copy & open LinkedIn',
        line:
            'Read the draft, change it if you like, then click “Copy & open LinkedIn”.',
        scene: GuidePlexaScene(
          text:
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
          button: 'Copy & open LinkedIn',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Comment and paste',
        line: 'On LinkedIn, click Comment, then press Ctrl + V (⌘ + V).',
        scene: GuideFormScene(
          title: 'Add a comment',
          fields: <GuideField>[
            GuideField(
              'Comment',
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
            ),
          ],
          button: 'Post',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Click Post',
        line: 'Your comment goes up under the member’s post.',
        scene: GuideFormScene(
          title: 'Add a comment',
          fields: <GuideField>[
            GuideField(
              'Comment',
              'The point about asking the question first is the one most teams skip. We started doing it last quarter and our reviews got shorter.',
            ),
          ],
          button: 'Post',
          target: GuideFormTarget.button,
        ),
      ),
      GuideStep(
        title: 'Tell Plexa',
        line:
            'Back on the Plexa tab, click “I’ve posted it”. It counts as one of today’s comments.',
        scene: GuidePlexaScene(
          text: 'Did your comment go up?',
          button: 'I’ve posted it',
          tapButton: true,
        ),
      ),
    ],
  ),
  Guide(
    id: GuideId.connectNote,
    title: 'How to send a connection request with a note',
    short: 'Copy the note, Connect, add a note, send',
    phone: <GuideStep>[
      GuideStep(
        title: 'Copy the note',
        line:
            'Tap “Send Request”. Plexa copies the note it wrote and opens LinkedIn.',
        scene: GuidePlexaScene(
          text:
              'Hi Arjun, your post on question-first dashboards changed how I build mine. I would love to keep learning from you.',
          button: 'Send Request',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Open their profile',
        line: 'Find the person in LinkedIn’s results and open their profile.',
        scene: GuideProfileScene(
          buttons: <String>['Connect', 'Message', 'More'],
        ),
      ),
      GuideStep(
        title: 'Tap Connect',
        line: 'No Connect button? Tap More, then Connect.',
        scene: GuideProfileScene(
          buttons: <String>['Connect', 'Message', 'More'],
          targetButton: 0,
        ),
      ),
      GuideStep(
        title: 'Tap Add a note',
        line: 'LinkedIn asks if you want to add a note. You do.',
        scene: GuideDialogScene(
          title: 'Add a note to your invitation?',
          buttons: <String>['Add a note', 'Send without a note'],
          target: 0,
        ),
      ),
      GuideStep(
        title: 'Paste the note',
        line: 'Press and hold in the box, then tap Paste.',
        scene: GuideFormScene(
          title: 'Add a note',
          fields: <GuideField>[
            GuideField(
              'Note',
              'Hi Arjun, your post on question-first dashboards changed how I build mine. I would love to keep learning from you.',
            ),
          ],
          button: 'Send',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Tap Send',
        line: 'Done. Come back to Plexa for the next person.',
        scene: GuideFormScene(
          title: 'Add a note',
          fields: <GuideField>[
            GuideField(
              'Note',
              'Hi Arjun, your post on question-first dashboards changed how I build mine. I would love to keep learning from you.',
            ),
          ],
          button: 'Send',
          target: GuideFormTarget.button,
        ),
      ),
    ],
    computer: <GuideStep>[
      GuideStep(
        title: 'Copy the note',
        line:
            'Click “Send Request”. Plexa copies the note it wrote and opens LinkedIn in a new tab.',
        scene: GuidePlexaScene(
          text:
              'Hi Arjun, your post on question-first dashboards changed how I build mine. I would love to keep learning from you.',
          button: 'Send Request',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Open their profile',
        line: 'Find the person in LinkedIn’s results and open their profile.',
        scene: GuideProfileScene(
          buttons: <String>['Connect', 'Message', 'More'],
        ),
      ),
      GuideStep(
        title: 'Click Connect',
        line: 'No Connect button? Click More, then Connect.',
        scene: GuideProfileScene(
          buttons: <String>['Connect', 'Message', 'More'],
          targetButton: 0,
        ),
      ),
      GuideStep(
        title: 'Click Add a note',
        line: 'LinkedIn asks if you want to add a note. You do.',
        scene: GuideDialogScene(
          title: 'Add a note to your invitation?',
          buttons: <String>['Add a note', 'Send without a note'],
          target: 0,
        ),
      ),
      GuideStep(
        title: 'Paste the note',
        line: 'Click in the box and press Ctrl + V (⌘ + V on a Mac).',
        scene: GuideFormScene(
          title: 'Add a note',
          fields: <GuideField>[
            GuideField(
              'Note',
              'Hi Arjun, your post on question-first dashboards changed how I build mine. I would love to keep learning from you.',
            ),
          ],
          button: 'Send',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Click Send',
        line: 'Done. Come back to the Plexa tab for the next person.',
        scene: GuideFormScene(
          title: 'Add a note',
          fields: <GuideField>[
            GuideField(
              'Note',
              'Hi Arjun, your post on question-first dashboards changed how I build mine. I would love to keep learning from you.',
            ),
          ],
          button: 'Send',
          target: GuideFormTarget.button,
        ),
      ),
    ],
  ),
  Guide(
    id: GuideId.sentInvites,
    title: 'How to screenshot your sent invitations',
    short: 'Open Sent, take a screenshot, upload it',
    phone: <GuideStep>[
      GuideStep(
        title: 'Open your sent invitations',
        line:
            'Tap “Open your sent invitations”. Or on LinkedIn: My Network → Manage → Sent.',
        scene: GuidePlexaScene(
          button: 'Open your sent invitations',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Check you are on Sent',
        line: 'The Sent tab lists everyone you invited and is still waiting.',
        scene: GuideTabsScene(
          title: 'Manage invitations',
          tabs: <String>['Received', 'Sent'],
          selected: 1,
          rows: <String>[
            'Priya Shah · Sent today',
            'Rahul Verma · Sent today',
            'Meera Iyer · Sent yesterday',
          ],
          target: GuideTabsTarget.tab,
        ),
      ),
      GuideStep(
        title: 'Take a screenshot',
        line: 'Press the power and volume-up buttons together (most phones).',
        scene: GuideKeysScene(
          keys: <String>['Power', 'Volume up'],
          caption: 'Press together',
        ),
      ),
      GuideStep(
        title: 'Upload it to Plexa',
        line:
            'Back in Plexa, choose the screenshot from your photos and send it.',
        scene: GuideUploadScene(
          label: 'Your screenshot of the Sent page',
          file: 'Screenshot.png',
          button: 'Send screenshot',
        ),
      ),
    ],
    computer: <GuideStep>[
      GuideStep(
        title: 'Open your sent invitations',
        line:
            'Click “Open your sent invitations”. Or on LinkedIn: My Network → Manage → Sent.',
        scene: GuidePlexaScene(
          button: 'Open your sent invitations',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Check you are on Sent',
        line: 'The Sent tab lists everyone you invited and is still waiting.',
        scene: GuideTabsScene(
          title: 'Manage invitations',
          tabs: <String>['Received', 'Sent'],
          selected: 1,
          rows: <String>[
            'Priya Shah · Sent today',
            'Rahul Verma · Sent today',
            'Meera Iyer · Sent yesterday',
          ],
          target: GuideTabsTarget.tab,
        ),
      ),
      GuideStep(
        title: 'Take a screenshot',
        line:
            'Windows: Win + Shift + S. Mac: ⌘ + Shift + 4, then drag over the list.',
        scene: GuideKeysScene(
          keys: <String>['Win', 'Shift', 'S'],
          caption: 'Mac: ⌘ + Shift + 4',
        ),
      ),
      GuideStep(
        title: 'Upload it to Plexa',
        line: 'Back on the Plexa tab, choose the screenshot and send it.',
        scene: GuideUploadScene(
          label: 'Your screenshot of the Sent page',
          file: 'Screenshot.png',
          button: 'Send screenshot',
        ),
      ),
    ],
  ),
  Guide(
    id: GuideId.exportNumbers,
    title: 'How to bring in your post numbers',
    short: 'Export from Analytics, upload the file',
    phone: <GuideStep>[
      GuideStep(
        title: 'Open one of your posts',
        line:
            'On a phone, a screenshot of one post’s analytics works. Open the post.',
        scene: GuidePostScene(mine: true, target: GuidePostTarget.none),
      ),
      GuideStep(
        title: 'Tap View analytics',
        line: 'Under your post, tap the impressions line or “View analytics”.',
        scene: GuideTabsScene(
          title: 'Post analytics',
          tabs: <String>['Discovery', 'Engagement'],
          selected: 0,
          rows: <String>[
            'Impressions · 1,284',
            'Members reached · 902',
            'Reactions · 41',
          ],
          target: GuideTabsTarget.tab,
        ),
      ),
      GuideStep(
        title: 'Take a screenshot',
        line: 'Press the power and volume-up buttons together (most phones).',
        scene: GuideKeysScene(
          keys: <String>['Power', 'Volume up'],
          caption: 'Press together',
        ),
      ),
      GuideStep(
        title: 'Upload and pick the post',
        line:
            'Back in Plexa, choose the screenshot, then say which post it is.',
        scene: GuideUploadScene(
          label: 'The .xlsx export, or a screenshot',
          file: 'Screenshot.png',
          button: 'Import',
        ),
      ),
    ],
    computer: <GuideStep>[
      GuideStep(
        title: 'Open your Analytics',
        line:
            'On linkedin.com, open your profile and click Analytics (or Me → Posts & Activity).',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
          section: 'Analytics',
          spot: GuideProfileSpot.section,
        ),
      ),
      GuideStep(
        title: 'Click Content',
        line: 'Content shows how each of your posts did.',
        scene: GuideTabsScene(
          title: 'Analytics',
          tabs: <String>['Content', 'Audience'],
          selected: 0,
          rows: <String>[
            'Impressions · 4,920',
            'Members reached · 3,110',
            'Engagements · 188',
          ],
          target: GuideTabsTarget.tab,
        ),
      ),
      GuideStep(
        title: 'Pick this week, then Export',
        line: 'Choose a date range that covers this week and click Export.',
        scene: GuideTabsScene(
          title: 'Analytics · Content',
          tabs: <String>['Past 7 days', 'Past 28 days'],
          selected: 0,
          rows: <String>['Your posts this week'],
          target: GuideTabsTarget.button,
          button: 'Export',
        ),
      ),
      GuideStep(
        title: 'Upload the file',
        line: 'Back on the Plexa tab, choose the .xlsx file and press Import.',
        scene: GuideUploadScene(
          label: 'The .xlsx export, or a screenshot',
          file: 'Content_2026.xlsx',
          button: 'Import',
        ),
      ),
    ],
  ),
  Guide(
    id: GuideId.firstComment,
    title: 'How to add your first comment',
    short: 'Copy it, open your post, paste, post',
    phone: <GuideStep>[
      GuideStep(
        title: 'Copy the first comment',
        line: 'Plexa wrote it for your post. Tap Copy.',
        scene: GuidePlexaScene(
          text: 'A question to start the conversation under your post.',
          button: 'Copy comment',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Open your post',
        line: 'Tap “Open post”. It opens in the LinkedIn app.',
        scene: GuidePostScene(mine: true, target: GuidePostTarget.comment),
      ),
      GuideStep(
        title: 'Paste it',
        line: 'Tap Comment, press and hold in the box, then Paste.',
        scene: GuideFormScene(
          title: 'Add a comment',
          fields: <GuideField>[
            GuideField(
              'Comment',
              'What is the one question you ask before any dashboard?',
            ),
          ],
          button: 'Post',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Tap Post',
        line: 'Then come back to Plexa and tap “I’ve posted it”.',
        scene: GuideFormScene(
          title: 'Add a comment',
          fields: <GuideField>[
            GuideField(
              'Comment',
              'What is the one question you ask before any dashboard?',
            ),
          ],
          button: 'Post',
          target: GuideFormTarget.button,
        ),
      ),
    ],
    computer: <GuideStep>[
      GuideStep(
        title: 'Copy the first comment',
        line: 'Plexa wrote it for your post. Click Copy.',
        scene: GuidePlexaScene(
          text: 'A question to start the conversation under your post.',
          button: 'Copy comment',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Open your post',
        line: 'Click “Open post”. It opens in a new tab.',
        scene: GuidePostScene(mine: true, target: GuidePostTarget.comment),
      ),
      GuideStep(
        title: 'Paste it',
        line: 'Click Comment, click in the box and press Ctrl + V (⌘ + V).',
        scene: GuideFormScene(
          title: 'Add a comment',
          fields: <GuideField>[
            GuideField(
              'Comment',
              'What is the one question you ask before any dashboard?',
            ),
          ],
          button: 'Post',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Click Post',
        line: 'Then come back to the Plexa tab and click “I’ve posted it”.',
        scene: GuideFormScene(
          title: 'Add a comment',
          fields: <GuideField>[
            GuideField(
              'Comment',
              'What is the one question you ask before any dashboard?',
            ),
          ],
          button: 'Post',
          target: GuideFormTarget.button,
        ),
      ),
    ],
  ),
  Guide(
    id: GuideId.publishArticle,
    title: 'How to publish your newsletter article',
    short: 'Write article, paste, publish, share the link',
    phone: null,
    phoneNote:
        'LinkedIn’s article editor works best on a computer, so these are the computer steps.',
    computer: <GuideStep>[
      GuideStep(
        title: 'Copy the article',
        line:
            'In the Planner, open Thursday’s article and copy the title, then the body.',
        scene: GuidePlexaScene(
          text: 'Why your dashboard should start with a question',
          button: 'Copy article',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Click Write article',
        line:
            'On your LinkedIn home page, click “Write article” under the post box.',
        scene: GuideMenuScene(
          title: 'Start a post',
          items: <String>['Media', 'Event', 'Write article'],
          target: 2,
        ),
      ),
      GuideStep(
        title: 'Paste the title and body',
        line:
            'Pick your newsletter if asked, then paste the title and the body in their places.',
        scene: GuideFormScene(
          title: 'Article',
          fields: <GuideField>[
            GuideField(
              'Title',
              'Why your dashboard should start with a question',
            ),
            GuideField(
              'Body',
              'Last spring our team built a dashboard nobody opened…',
            ),
          ],
          button: 'Next',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Publish',
        line: 'Click Next, then Publish.',
        scene: GuideFormScene(
          title: 'Article',
          fields: <GuideField>[
            GuideField(
              'Title',
              'Why your dashboard should start with a question',
            ),
          ],
          button: 'Publish',
          target: GuideFormTarget.button,
        ),
      ),
      GuideStep(
        title: 'Copy its link',
        line:
            'Open the published article and copy the address from the browser’s address bar.',
        scene: GuideKeysScene(
          keys: <String>['Ctrl', 'L'],
          caption: 'then Ctrl + C (⌘ on a Mac)',
        ),
      ),
      GuideStep(
        title: 'Paste it in Plexa',
        line: 'Back on the Plexa tab, paste the link and click Submit.',
        scene: GuideFormScene(
          title: 'Share your article’s link',
          fields: <GuideField>[GuideField('Link', 'linkedin.com/pulse/…')],
          button: 'Submit',
          target: GuideFormTarget.button,
        ),
      ),
    ],
  ),
  Guide(
    id: GuideId.headline,
    title: 'How to change your headline',
    short: 'Copy it, edit your intro, paste, save',
    phone: <GuideStep>[
      GuideStep(
        title: 'Copy the headline',
        line: 'Tap Copy under the headline you chose with Plexa.',
        scene: GuidePlexaScene(
          text:
              'Head of Analytics · I help teams ask better questions of their data',
          button: 'Copy',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Open your profile',
        line: 'In the LinkedIn app, tap your photo, then View profile.',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
        ),
      ),
      GuideStep(
        title: 'Tap the pencil',
        line: 'The pencil beside your name edits your intro.',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
          spot: GuideProfileSpot.pencil,
        ),
      ),
      GuideStep(
        title: 'Paste in Headline',
        line: 'Clear the old headline, press and hold, then Paste.',
        scene: GuideFormScene(
          title: 'Edit intro',
          fields: <GuideField>[
            GuideField(
              'Headline',
              'Head of Analytics · I help teams ask better questions of their data',
            ),
          ],
          button: 'Save',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Tap Save',
        line: 'Your new headline shows under your name everywhere.',
        scene: GuideFormScene(
          title: 'Edit intro',
          fields: <GuideField>[
            GuideField(
              'Headline',
              'Head of Analytics · I help teams ask better questions of their data',
            ),
          ],
          button: 'Save',
          target: GuideFormTarget.button,
        ),
      ),
    ],
    computer: <GuideStep>[
      GuideStep(
        title: 'Copy the headline',
        line: 'Click Copy under the headline you chose with Plexa.',
        scene: GuidePlexaScene(
          text:
              'Head of Analytics · I help teams ask better questions of their data',
          button: 'Copy',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Open your profile',
        line: 'On linkedin.com, click Me, then View profile.',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
        ),
      ),
      GuideStep(
        title: 'Click the pencil',
        line: 'The pencil on your intro card edits it.',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
          spot: GuideProfileSpot.pencil,
        ),
      ),
      GuideStep(
        title: 'Paste in Headline',
        line: 'Clear the old headline, then press Ctrl + V (⌘ + V).',
        scene: GuideFormScene(
          title: 'Edit intro',
          fields: <GuideField>[
            GuideField(
              'Headline',
              'Head of Analytics · I help teams ask better questions of their data',
            ),
          ],
          button: 'Save',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Click Save',
        line: 'Your new headline shows under your name everywhere.',
        scene: GuideFormScene(
          title: 'Edit intro',
          fields: <GuideField>[
            GuideField(
              'Headline',
              'Head of Analytics · I help teams ask better questions of their data',
            ),
          ],
          button: 'Save',
          target: GuideFormTarget.button,
        ),
      ),
    ],
  ),
  Guide(
    id: GuideId.about,
    title: 'How to rewrite your About',
    short: 'Copy it, edit About, paste, save',
    phone: <GuideStep>[
      GuideStep(
        title: 'Copy the About',
        line: 'Tap Copy under the About you wrote with Plexa.',
        scene: GuidePlexaScene(
          text:
              'I lead analytics at a retail company. For ten years I have helped teams turn messy data into decisions people trust…',
          button: 'Copy',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Open your profile',
        line: 'In the LinkedIn app, tap your photo, then View profile.',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
          section: 'About',
        ),
      ),
      GuideStep(
        title: 'Tap the pencil on About',
        line: 'Scroll to About. No About yet? Add section → About.',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
          section: 'About',
          spot: GuideProfileSpot.section,
        ),
      ),
      GuideStep(
        title: 'Paste it',
        line: 'Clear the old text, press and hold, then Paste.',
        scene: GuideFormScene(
          title: 'Edit about',
          fields: <GuideField>[
            GuideField(
              'About',
              'I lead analytics at a retail company. For ten years I have helped teams turn messy data into decisions people trust…',
            ),
          ],
          button: 'Save',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Tap Save',
        line: 'Your About now tells your story in your words.',
        scene: GuideFormScene(
          title: 'Edit about',
          fields: <GuideField>[
            GuideField(
              'About',
              'I lead analytics at a retail company. For ten years I have helped teams turn messy data into decisions people trust…',
            ),
          ],
          button: 'Save',
          target: GuideFormTarget.button,
        ),
      ),
    ],
    computer: <GuideStep>[
      GuideStep(
        title: 'Copy the About',
        line: 'Click Copy under the About you wrote with Plexa.',
        scene: GuidePlexaScene(
          text:
              'I lead analytics at a retail company. For ten years I have helped teams turn messy data into decisions people trust…',
          button: 'Copy',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Open your profile',
        line: 'On linkedin.com, click Me, then View profile.',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
          section: 'About',
        ),
      ),
      GuideStep(
        title: 'Click the pencil on About',
        line: 'Scroll to About. No About yet? Add profile section → About.',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
          section: 'About',
          spot: GuideProfileSpot.section,
        ),
      ),
      GuideStep(
        title: 'Paste it',
        line: 'Clear the old text, then press Ctrl + V (⌘ + V).',
        scene: GuideFormScene(
          title: 'Edit about',
          fields: <GuideField>[
            GuideField(
              'About',
              'I lead analytics at a retail company. For ten years I have helped teams turn messy data into decisions people trust…',
            ),
          ],
          button: 'Save',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Click Save',
        line: 'Your About now tells your story in your words.',
        scene: GuideFormScene(
          title: 'Edit about',
          fields: <GuideField>[
            GuideField(
              'About',
              'I lead analytics at a retail company. For ten years I have helped teams turn messy data into decisions people trust…',
            ),
          ],
          button: 'Save',
          target: GuideFormTarget.button,
        ),
      ),
    ],
  ),
  Guide(
    id: GuideId.banner,
    title: 'How to change your banner',
    short: 'Your image, uploaded behind your photo',
    phone: <GuideStep>[
      GuideStep(
        title: 'Have your banner ready',
        line:
            'Put Plexa’s line on a 1584 × 396 image (any photo or design app) and save it to your photos.',
        scene: GuidePlexaScene(
          text: 'The line for your banner, from Plexa',
          button: 'Copy line',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Open your profile',
        line: 'In the LinkedIn app, tap your photo, then View profile.',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
        ),
      ),
      GuideStep(
        title: 'Tap the camera on the banner',
        line: 'The small camera or pencil on the wide image at the top.',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
          spot: GuideProfileSpot.banner,
        ),
      ),
      GuideStep(
        title: 'Pick the image',
        line: 'Choose “Upload photo”, then the banner from your photos.',
        scene: GuideMenuScene(
          title: 'Background photo',
          items: <String>[
            'Upload photo',
            'Choose from library',
            'Delete photo',
          ],
          target: 0,
        ),
      ),
      GuideStep(
        title: 'Save',
        line: 'Move it so nothing is under your photo, then Save.',
        scene: GuideDialogScene(
          title: 'Background photo',
          body: 'Drag to reposition',
          buttons: <String>['Save', 'Cancel'],
          target: 0,
        ),
      ),
    ],
    computer: <GuideStep>[
      GuideStep(
        title: 'Have your banner ready',
        line:
            'Put Plexa’s line on a 1584 × 396 image (any design app) and save it to your computer.',
        scene: GuidePlexaScene(
          text: 'The line for your banner, from Plexa',
          button: 'Copy line',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Open your profile',
        line: 'On linkedin.com, click Me, then View profile.',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
        ),
      ),
      GuideStep(
        title: 'Click the camera on the banner',
        line: 'The camera icon on the wide image at the top.',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
          spot: GuideProfileSpot.banner,
        ),
      ),
      GuideStep(
        title: 'Upload the image',
        line: 'Click “Upload photo” and choose your banner image.',
        scene: GuideMenuScene(
          title: 'Background photo',
          items: <String>['Upload photo', 'Delete photo'],
          target: 0,
        ),
      ),
      GuideStep(
        title: 'Apply',
        line: 'Move it so nothing is under your photo, then click Apply.',
        scene: GuideDialogScene(
          title: 'Background photo',
          body: 'Drag to reposition',
          buttons: <String>['Apply', 'Cancel'],
          target: 0,
        ),
      ),
    ],
  ),
  Guide(
    id: GuideId.featuredGuide,
    title: 'How to feature your free guide',
    short: 'Copy the link, add it to Featured',
    phone: <GuideStep>[
      GuideStep(
        title: 'Copy the guide’s link',
        line: 'Tap “Copy guide link”.',
        scene: GuidePlexaScene(
          text: 'plexaverse.com/arjun/guide',
          button: 'Copy guide link',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Open your profile',
        line: 'In the LinkedIn app, tap your photo, then View profile.',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
        ),
      ),
      GuideStep(
        title: 'Add section → Featured',
        line: 'Tap Add section, then Recommended → Add featured.',
        scene: GuideMenuScene(
          title: 'Add to profile',
          items: <String>['Add featured', 'Add licenses', 'Add projects'],
          target: 0,
        ),
      ),
      GuideStep(
        title: 'Add a link, paste',
        line: 'Tap the + and “Add a link”, then press and hold and Paste.',
        scene: GuideFormScene(
          title: 'Add link',
          fields: <GuideField>[GuideField('URL', 'plexaverse.com/arjun/guide')],
          button: 'Add',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Save',
        line: 'Give it a short title if asked, then Save.',
        scene: GuideFormScene(
          title: 'Add link',
          fields: <GuideField>[
            GuideField('URL', 'plexaverse.com/arjun/guide'),
            GuideField('Title', 'My free guide'),
          ],
          button: 'Save',
          target: GuideFormTarget.button,
        ),
      ),
    ],
    computer: <GuideStep>[
      GuideStep(
        title: 'Copy the guide’s link',
        line: 'Click “Copy guide link”.',
        scene: GuidePlexaScene(
          text: 'plexaverse.com/arjun/guide',
          button: 'Copy guide link',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Open your profile',
        line: 'On linkedin.com, click Me, then View profile.',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
          targetButton: 1,
        ),
      ),
      GuideStep(
        title: 'Add section → Featured',
        line: 'Click Add profile section, then Recommended → Add featured.',
        scene: GuideMenuScene(
          title: 'Add to profile',
          items: <String>['Add featured', 'Add licenses', 'Add projects'],
          target: 0,
        ),
      ),
      GuideStep(
        title: 'Add a link, paste',
        line: 'Click + → “Add a link”, then press Ctrl + V (⌘ + V).',
        scene: GuideFormScene(
          title: 'Add link',
          fields: <GuideField>[GuideField('URL', 'plexaverse.com/arjun/guide')],
          button: 'Add',
          target: GuideFormTarget.field,
        ),
      ),
      GuideStep(
        title: 'Save',
        line: 'Give it a short title if asked, then Save.',
        scene: GuideFormScene(
          title: 'Add link',
          fields: <GuideField>[
            GuideField('URL', 'plexaverse.com/arjun/guide'),
            GuideField('Title', 'My free guide'),
          ],
          button: 'Save',
          target: GuideFormTarget.button,
        ),
      ),
    ],
  ),
  Guide(
    id: GuideId.followLearner,
    title: 'How to follow a top learner',
    short: 'Follow on LinkedIn, then on Plexaverse',
    phone: <GuideStep>[
      GuideStep(
        title: 'Follow on LinkedIn',
        line: 'Tap “Follow on LinkedIn”. Their profile opens.',
        scene: GuidePlexaScene(
          text: 'A top learner from last round',
          button: 'Follow on LinkedIn',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Tap Follow',
        line: 'No Follow button? Tap More, then Follow.',
        scene: GuideProfileScene(
          buttons: <String>['Follow', 'Message', 'More'],
          targetButton: 0,
        ),
      ),
      GuideStep(
        title: 'Follow on Plexaverse',
        line:
            'Back in Plexa, tap “Follow on Plexaverse”. Both done, the level pays.',
        scene: GuidePlexaScene(
          text: 'A top learner from last round',
          button: 'Follow on Plexaverse',
          tapButton: true,
        ),
      ),
    ],
    computer: <GuideStep>[
      GuideStep(
        title: 'Follow on LinkedIn',
        line: 'Click “Follow on LinkedIn”. Their profile opens in a new tab.',
        scene: GuidePlexaScene(
          text: 'A top learner from last round',
          button: 'Follow on LinkedIn',
          tapButton: true,
        ),
      ),
      GuideStep(
        title: 'Click Follow',
        line: 'No Follow button? Click More, then Follow.',
        scene: GuideProfileScene(
          buttons: <String>['Follow', 'Message', 'More'],
          targetButton: 0,
        ),
      ),
      GuideStep(
        title: 'Follow on Plexaverse',
        line:
            'Back on the Plexa tab, click “Follow on Plexaverse”. Both done, the level pays.',
        scene: GuidePlexaScene(
          text: 'A top learner from last round',
          button: 'Follow on Plexaverse',
          tapButton: true,
        ),
      ),
    ],
  ),
  Guide(
    id: GuideId.profilePdf,
    title: 'How to save your LinkedIn profile as a PDF',
    short: 'More → Save to PDF, then upload it',
    phone: null,
    phoneNote:
        'LinkedIn makes this PDF only on a computer, so these are the computer steps.',
    computer: <GuideStep>[
      GuideStep(
        title: 'Open your profile',
        line: 'On linkedin.com, click Me, then View profile.',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
        ),
      ),
      GuideStep(
        title: 'Click More',
        line: 'The More button under your name (Resources on some profiles).',
        scene: GuideProfileScene(
          buttons: <String>['Open to', 'Add section', 'More'],
          targetButton: 2,
        ),
      ),
      GuideStep(
        title: 'Save to PDF',
        line: 'Click “Save to PDF”. The file downloads.',
        scene: GuideMenuScene(
          items: <String>[
            'Send profile in a message',
            'Save to PDF',
            'About this profile',
          ],
          target: 1,
        ),
      ),
      GuideStep(
        title: 'Upload it to Plexa',
        line: 'Back on the Plexa tab, choose the PDF you just downloaded.',
        scene: GuideUploadScene(
          label: 'Your LinkedIn PDF',
          file: 'Profile.pdf',
          button: 'Upload',
        ),
      ),
    ],
  ),
];
