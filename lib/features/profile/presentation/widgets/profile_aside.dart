import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../home/application/connections_controller.dart';
import '../../../persona/application/persona_controller.dart';
import '../../../settings/application/settings_controllers.dart';
import '../../../settings/domain/settings_entities.dart';
import '../../application/profile_level_controllers.dart';
import '../../domain/profile_steps.dart';

/// The width from which a profile step draws its LinkedIn preview beside
/// the chat (the web's `xl` aside). A phone never reaches it; a tablet held
/// sideways does.
const double profileAsideMinWidth = 1024;

/// What a step's chat has on screen now, for the header's bar and the
/// preview beside it: how far through the step the learner is (0–1) and the
/// words the preview shows.
@immutable
class ProfileStepPreview {
  const ProfileStepPreview({
    this.progress = 0,
    this.headline,
    this.about,
    this.bannerLine,
    this.bannerLoading = false,
    this.guideTitle,
    this.guideHost,
    this.guideMade = false,
    this.guideKnown = false,
  });

  final double progress;
  final String? headline;
  final String? about;
  final String? bannerLine;
  final bool bannerLoading;
  final String? guideTitle;
  final String? guideHost;
  final bool guideMade;
  final bool guideKnown;

  @override
  bool operator ==(Object other) =>
      other is ProfileStepPreview &&
      other.progress == progress &&
      other.headline == headline &&
      other.about == about &&
      other.bannerLine == bannerLine &&
      other.bannerLoading == bannerLoading &&
      other.guideTitle == guideTitle &&
      other.guideHost == guideHost &&
      other.guideMade == guideMade &&
      other.guideKnown == guideKnown;

  @override
  int get hashCode => Object.hash(
    progress,
    headline,
    about,
    bannerLine,
    bannerLoading,
    guideTitle,
    guideHost,
    guideMade,
    guideKnown,
  );
}

/// Sets [notifier] to [next] after this frame (a chat reports from its
/// build, where a listener may not be told synchronously).
void reportStepPreview(
  ValueNotifier<ProfileStepPreview>? notifier,
  ProfileStepPreview next,
) {
  if (notifier == null || notifier.value == next) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    notifier.value = next;
  });
}

/// The aside list's name for each step (the web's LIST_NAME).
const Map<String, String> _listName = <String, String>{
  'headline': 'Headline',
  'about': 'About',
  'banner': 'Banner',
  'guide': 'Feature your free guide',
};

/// What the shown step's item adds after its name, and whether it is bold
/// whole (the web's LIST_TAIL).
const Map<String, ({String text, bool bold})> _listTail =
    <String, ({String text, bool bold})>{
      'headline': (text: 'What I do, proof, a number.', bold: false),
      'about': (text: 'Open with the reader’s problem.', bold: true),
      'banner': (text: 'Your promise, behind your photo.', bold: true),
    };

String _addDays(String key, int days) {
  final DateTime? d = DateTime.tryParse('${key}T00:00:00Z');
  if (d == null) return key;
  final DateTime n = d.add(Duration(days: days));
  String two(int v) => v.toString().padLeft(2, '0');
  return '${n.year}-${two(n.month)}-${two(n.day)}';
}

/// Each step's word from the server: Done / Today / Still to do / Tomorrow
/// / Then / To do (the web's `listWords`).
Map<String, String> profileListWords(ProfileLevelsView view, [DateTime? now]) {
  String todayKey = indiaDayKey(now ?? DateTime.now());
  for (final ProfileLevelStep s in view.steps) {
    if (s.when == 'today') {
      todayKey = s.dayKey;
      break;
    }
  }
  final String tomorrow = _addDays(todayKey, 1);
  return <String, String>{
    for (final String step in profileStepOrder)
      step: () {
        if (view.isDone(step)) return 'Done';
        final ProfileLevelStep? row = view.rowOf(step);
        if (row == null) return 'To do';
        if (row.when == 'today') return 'Today';
        if (row.when == 'past') return 'Still to do';
        return row.dayKey == tomorrow ? 'Tomorrow' : 'Then';
      }(),
  };
}

/// The web board's right column: "How it reads on LinkedIn" — a preview of
/// the profile as the step leaves it — and the four steps with the server's
/// Done / Today / Tomorrow / Then. Nothing here is sample data: the name and
/// photo are the learner's (their personal LinkedIn account's, else their
/// sign-in's), the counts are the ones they logged, and a line is left out
/// when there is nothing true to put in it.
class ProfileAside extends StatelessWidget {
  const ProfileAside({
    required this.step,
    required this.view,
    required this.preview,
    super.key,
  });

  final String step;
  final ProfileLevelsView view;
  final ProfileStepPreview preview;

  @override
  Widget build(BuildContext context) {
    final String sub = step == 'headline'
        ? 'Updates with the rewrite you pick'
        : 'Updates with what you pick';
    return Semantics(
      container: true,
      label: 'How it reads on LinkedIn',
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 22),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'How it reads on LinkedIn',
                      style: LandingType.mono(13, color: LandingColors.ink62),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      style: LandingType.body(13, color: LandingColors.ink55),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const LandingChip(label: '0 XP', dot: LandingColors.lavender),
            ],
          ),
          const SizedBox(height: 12),
          switch (step) {
            'guide' => FeaturedPreview(
              title: preview.guideTitle,
              host: preview.guideHost,
              made: preview.guideMade,
              known: preview.guideKnown,
            ),
            'banner' => PersonPreview(
              headline: view.headline,
              banner: (
                line: preview.bannerLine,
                loading: preview.bannerLoading,
              ),
            ),
            'about' => PersonPreview(
              headline: view.headline,
              about: preview.about,
            ),
            _ => PersonPreview(headline: preview.headline, counts: true),
          },
          const SizedBox(height: 12),
          _StepList(view: view, step: step),
        ],
      ),
    );
  }
}

/// The learner as LinkedIn shows them: banner, photo, name, headline — and,
/// per step, the counts or the About.
class PersonPreview extends ConsumerWidget {
  const PersonPreview({
    required this.headline,
    this.banner,
    this.counts = false,
    this.about,
    super.key,
  });

  final String? headline;

  /// The banner step's picked line: the indigo strip becomes the banner.
  final ({String? line, bool loading})? banner;
  final bool counts;
  final String? about;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AccountIdentity? me = ref.watch(accountSnapshotProvider).value?.user;
    final List<LinkedinAccount> accounts =
        ref.watch(linkedinAccountsControllerProvider).value ??
        const <LinkedinAccount>[];
    LinkedinAccount? personal;
    for (final LinkedinAccount a in accounts) {
      if (a.appType == 'personal') {
        personal = a;
        break;
      }
    }
    if (personal == null) {
      for (final LinkedinAccount a in accounts) {
        if (!a.isCompany) {
          personal = a;
          break;
        }
      }
    }
    final String? name = (personal?.profileName.trim().isNotEmpty ?? false)
        ? personal!.profileName.trim()
        : (me?.name.trim().isNotEmpty ?? false)
        ? me!.name.trim()
        : null;
    final String? image = (personal?.profileImage?.isNotEmpty ?? false)
        ? personal!.profileImage
        : me?.avatarUrl;

    final List<String> countParts = <String>[];
    if (counts) {
      final int? followers = ref
          .watch(personaControllerProvider)
          .value
          ?.followers
          ?.count;
      final int? connections = ref
          .watch(connectionSummaryProvider)
          .value
          ?.reading
          ?.count;
      if (followers != null) {
        countParts.add(
          '${_thousands(followers)} ${followers == 1 ? 'follower' : 'followers'}',
        );
      }
      if (connections != null) {
        countParts.add(
          '${_thousands(connections)} '
          '${connections == 1 ? 'connection' : 'connections'}',
        );
      }
    }
    final String? aboutLine = about?.trim().isNotEmpty ?? false
        ? about!.replaceAll(RegExp(r'\s*\n+\s*'), ' ').trim()
        : null;

    return LandingPanel(
      tone: PanelTone.ink,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(LandingSize.panelRadius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (banner != null)
              BannerArt(
                line: banner!.line,
                loading: banner!.loading,
                aside: true,
              )
            else
              Container(
                height: 96,
                decoration: const BoxDecoration(
                  color: LandingColors.indigo,
                  border: Border(
                    bottom: BorderSide(color: LandingColors.glassLine),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Transform.translate(
                    offset: const Offset(0, -36),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: LandingColors.black,
                          width: 3,
                        ),
                      ),
                      child: AvatarFace(size: 72, url: image, name: name),
                    ),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        if (name != null) ...<Widget>[
                          Text(
                            name,
                            style: LandingType.display(
                              22,
                              em: -0.035,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (headline?.trim().isNotEmpty ?? false) ...<Widget>[
                          Text(
                            headline!,
                            style: LandingType.body(
                              15,
                              height: 1.5,
                              color: LandingColors.ink88,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (countParts.isNotEmpty) ...<Widget>[
                          Text(
                            countParts.join(' · '),
                            style: LandingType.body(
                              13,
                              color: LandingColors.ink55,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (aboutLine != null)
                          Container(
                            padding: const EdgeInsets.only(top: 12),
                            decoration: const BoxDecoration(
                              border: Border(
                                top: BorderSide(color: LandingColors.hairline),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'About',
                                  style: LandingType.display(17, em: -0.02),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  aboutLine,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: LandingType.body(
                                    14,
                                    height: 1.5,
                                    color: LandingColors.ink88,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _thousands(int n) {
  final String s = n.abs().toString();
  final StringBuffer b = StringBuffer(n < 0 ? '-' : '');
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// A LinkedIn banner, as the banner boards draw it: the kit's indigo, the
/// left 36% dashed off where the profile photo sits, and the picked line at
/// the right in Manrope. One image to assistive tech, named with its line
/// (the web's BannerArt). [aside]: the top of the LinkedIn preview (square,
/// an edge at the foot only, taller); else the panel in the step.
class BannerArt extends StatelessWidget {
  const BannerArt({
    required this.line,
    this.loading = false,
    this.aside = false,
    super.key,
  });

  final String? line;
  final bool loading;
  final bool aside;

  @override
  Widget build(BuildContext context) {
    final String label = line != null && !loading
        ? 'Banner preview: $line. The left side is left clear for your photo.'
        : 'Banner preview. The left side is left clear for your photo.';
    final double size = (line?.length ?? 0) > 28 ? 16 : 20;
    return Semantics(
      image: true,
      label: label,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints c) {
            final double h = (c.maxWidth / 4).clamp(
              aside ? 120.0 : 96.0,
              double.infinity,
            );
            return Container(
              height: h,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: LandingColors.indigo,
                borderRadius: aside ? null : BorderRadius.circular(16),
                border: aside
                    ? const Border(
                        bottom: BorderSide(color: LandingColors.glassLine),
                      )
                    : Border.all(color: LandingColors.glassLine),
              ),
              child: Stack(
                children: <Widget>[
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: c.maxWidth * 0.36,
                    child: CustomPaint(
                      painter: const _DashedRightEdge(),
                      child: Container(color: LandingColors.glass),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    bottom: 8,
                    child: Text(
                      'Your photo covers this side',
                      style: LandingType.mono(
                        11,
                        height: 14 / 11,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FractionallySizedBox(
                        widthFactor: 0.6,
                        child: loading
                            ? const LandingSkeleton(height: 24, radius: 999)
                            : Text(
                                line ?? '',
                                style: LandingType.display(
                                  size,
                                  em: -0.03,
                                  height: 1.12,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The photo area's right edge: a 1px dashed white/35 line.
class _DashedRightEdge extends CustomPainter {
  const _DashedRightEdge();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint p = Paint()
      ..color = const Color(0x59FFFFFF)
      ..strokeWidth = 1;
    final double x = size.width - 0.5;
    for (double y = 0; y < size.height; y += 6) {
      canvas.drawLine(Offset(x, y), Offset(x, y + 3), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The guide step's preview: the Featured section with the guide in it (or
/// where it will go). [known]: whether it is on the learner's page is known;
/// until then the line under the title is left out rather than guessed.
class FeaturedPreview extends StatelessWidget {
  const FeaturedPreview({
    required this.title,
    required this.host,
    required this.made,
    required this.known,
    super.key,
  });

  final String? title;
  final String? host;
  final bool made;
  final bool known;

  @override
  Widget build(BuildContext context) {
    final String? sub = !made
        ? 'Not made yet'
        : host != null
        ? 'Link · $host'
        : known
        ? 'Not on your page yet'
        : null;
    final bool named = made && title != null;
    return LandingPanel(
      tone: PanelTone.ink,
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('Featured', style: LandingType.display(17, em: -0.02)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: LandingColors.glass,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: LandingColors.glassLine),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        LandingColors.lavenderTabTop,
                        LandingColors.lavenderTabBottom,
                      ],
                    ),
                  ),
                  child: const Center(
                    child: LandingIcon(
                      LandingIcons.document,
                      size: 24,
                      color: LandingColors.lavenderInk,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        named ? title! : 'Your free guide',
                        style: LandingType.body(
                          15,
                          weight: FontWeight.w700,
                          color: named
                              ? LandingColors.white
                              : LandingColors.ink62,
                        ),
                      ),
                      if (sub != null) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          sub,
                          style: LandingType.body(
                            13,
                            color: LandingColors.ink62,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Make your profile a landing page": each step's word from the server,
/// the step on screen in bold.
class _StepList extends StatelessWidget {
  const _StepList({required this.view, required this.step});

  final ProfileLevelsView view;
  final String step;

  @override
  Widget build(BuildContext context) {
    final Map<String, String> words = profileListWords(view);
    final TextStyle base = LandingType.body(
      14,
      height: 1.5,
      color: LandingColors.ink62,
    );
    final TextStyle bold = base.copyWith(
      color: LandingColors.white,
      fontWeight: FontWeight.w700,
    );
    return LandingPanel(
      tone: PanelTone.glass,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Make your profile a landing page',
            style: LandingType.mono(12, color: LandingColors.ink62),
          ),
          const SizedBox(height: 8),
          for (final String s in profileStepOrder) ...<Widget>[
            if (s != profileStepOrder.first) const SizedBox(height: 6),
            () {
              final String head = '${words[s]} · ${_listName[s]}.';
              if (s != step) return Text(head, style: base);
              final ({String text, bool bold})? tail = _listTail[s];
              return Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    TextSpan(text: head, style: bold),
                    if (tail != null)
                      TextSpan(
                        text: ' ${tail.text}',
                        style: tail.bold ? bold : base,
                      ),
                  ],
                ),
              );
            }(),
          ],
        ],
      ),
    );
  }
}
