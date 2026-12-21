import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/public_page_controllers.dart';
import '../../domain/public_profile.dart';
import 'profile_kit.dart';

/// The consent words for the extras, with the page's handle filled in — the
/// web's `PUBLIC_PROFILE_EXTRAS_CONSENT_TEXT`, word for word.
String extrasConsentWords(String? handle) =>
    'Also show on my public page at plexaverse.com/${handle ?? 'your-handle'}, '
    'for anyone on the internet: the results I add to it, the reactions and '
    'comments I logged for my posts, and my LinkedIn profile link.';

const String extrasToggleLabel =
    'Show my results, logged reactions and LinkedIn link';

const String extrasWithdrawLine =
    'Switch it off here or in Settings → Your data & consent at any time: '
    'they leave your page at once, and the results and the link you gave for '
    'it are deleted.';

/// Which buttons the card draws — the web's `extrasActions`.
enum ExtrasAction { save, remove, removeStale }

List<ExtrasAction> extrasActions({
  required bool ticked,
  required bool published,
  required PageExtrasSettings extras,
}) => <ExtrasAction>[
  if (ticked && published) ExtrasAction.save,
  if (extras.on && (!ticked || !published)) ExtrasAction.remove,
  if (extras.stale && !extras.on) ExtrasAction.removeStale,
];

/// The card shows while the page is published, and while it is offline but
/// a yes (current or under old words) still holds results and a link.
bool showExtrasCard(bool published, PageExtrasSettings? extras) =>
    published || (extras?.on ?? false) || (extras?.stale ?? false);

/// Edit my page → "More on your page" (the web's `PageExtrasCard`): the
/// `public_profile_extras` consent, granted only here, with up to three
/// results and the LinkedIn link written with it. Unticked until the owner
/// ticks it; "Remove them from my page" withdraws it and deletes both.
class PageExtrasCard extends ConsumerStatefulWidget {
  const PageExtrasCard({
    required this.handle,
    required this.published,
    super.key,
  });

  final String? handle;
  final bool published;

  @override
  ConsumerState<PageExtrasCard> createState() => _PageExtrasCardState();
}

class _PageExtrasCardState extends ConsumerState<PageExtrasCard> {
  final List<
    ({
      TextEditingController figure,
      TextEditingController line,
      TextEditingController label,
    })
  >
  _rows =
      <
        ({
          TextEditingController figure,
          TextEditingController line,
          TextEditingController label,
        })
      >[
        for (int i = 0; i < pageResultItemsMax; i++)
          (
            figure: TextEditingController(),
            line: TextEditingController(),
            label: TextEditingController(),
          ),
      ];
  final TextEditingController _link = TextEditingController();
  bool _ticked = false;
  String? _done;
  PageExtrasSettings? _seen;

  @override
  void dispose() {
    for (final row in _rows) {
      row.figure.dispose();
      row.line.dispose();
      row.label.dispose();
    }
    _link.dispose();
    super.dispose();
  }

  /// The form follows the record until the owner edits it.
  void _follow(PageExtrasSettings data) {
    if (identical(data, _seen)) return;
    _seen = data;
    _ticked = data.on;
    for (int i = 0; i < _rows.length; i++) {
      final PageResult? r = i < data.results.length ? data.results[i] : null;
      _rows[i].figure.text = r?.figure ?? '';
      _rows[i].line.text = r?.line ?? '';
      _rows[i].label.text = r?.label ?? '';
    }
    _link.text = data.linkedinUrl ?? '';
  }

  bool _half(int i) =>
      _rows[i].figure.text.trim().isNotEmpty !=
      _rows[i].line.text.trim().isNotEmpty;

  List<PageResult> get _payload => <PageResult>[
    for (final row in _rows)
      if (row.figure.text.trim().isNotEmpty && row.line.text.trim().isNotEmpty)
        PageResult(
          figure: row.figure.text.trim(),
          line: row.line.text.trim(),
          label: row.label.text.trim(),
        ),
  ];

  Future<void> _submit(bool show) async {
    setState(() => _done = null);
    final bool ok = await ref
        .read(pageExtrasActionsProvider.notifier)
        .save(
          show: show,
          results: show ? _payload : const <PageResult>[],
          linkedinUrl: show ? _link.text.trim() : null,
        );
    if (!mounted || !ok) return;
    setState(
      () => _done = show
          ? 'Saved. Your page shows them now.'
          : 'Removed from your page. Your results and link are deleted.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<PageExtrasSettings> read = ref.watch(pageExtrasProvider);
    final PageExtrasSave save = ref.watch(pageExtrasActionsProvider);
    final PageExtrasSettings? data = read.value;
    final bool published = widget.published;
    final TextStyle quiet = LandingType.body(
      13,
      height: 1.6,
      color: LandingColors.ink62,
    );

    if (data == null) {
      if (!published) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const ProfileMonoLabel('More on your page', size: 14, header: true),
          const SizedBox(height: 10),
          Semantics(
            liveRegion: true,
            child: Text(
              read.hasError
                  ? 'Couldn’t load this part. Go back and open it again to try again.'
                  : 'Loading…',
              style: quiet,
            ),
          ),
        ],
      );
    }
    if (!showExtrasCard(published, data)) return const SizedBox.shrink();
    _follow(data);
    final List<ExtrasAction> actions = extrasActions(
      ticked: _ticked,
      published: published,
      extras: data,
    );
    final bool anyHalf = <int>[
      for (int i = 0; i < _rows.length; i++) i,
    ].any(_half);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const ProfileMonoLabel('More on your page', size: 14, header: true),
        const SizedBox(height: 10),
        if (data.stale && !data.on) ...<Widget>[
          Text(
            'These are off: the words below changed since you said yes. We '
            'still hold the results and link you gave then. '
            '${published ? 'Tick the box to show them again, or remove your earlier yes.' : 'You can remove your earlier yes.'}',
            style: quiet,
          ),
          const SizedBox(height: 10),
        ],
        if (!published && data.on) ...<Widget>[
          Text(
            'On, but hidden while your page is offline. They come back when '
            'you put it online — or remove them now.',
            style: quiet,
          ),
          const SizedBox(height: 10),
        ],
        LandingCheckRow(
          label: extrasToggleLabel,
          description:
              '${extrasConsentWords(widget.handle)} $extrasWithdrawLine',
          value: _ticked,
          onChanged: save.busy || (!published && !_ticked)
              ? null
              : (bool v) => setState(() {
                  _done = null;
                  _ticked = v;
                }),
        ),
        if (_ticked && published) ...<Widget>[
          const SizedBox(height: 16),
          Text(
            'Your results (up to $pageResultItemsMax, optional)',
            style: LandingType.body(15, weight: FontWeight.w600),
          ),
          for (int i = 0; i < _rows.length; i++) ...<Widget>[
            const SizedBox(height: 12),
            Semantics(
              container: true,
              label: 'Result ${i + 1}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  LandingField(
                    label: 'Result ${i + 1} figure',
                    placeholder: 'Figure',
                    controller: _rows[i].figure,
                    maxLength: pageResultFigureMax,
                    enabled: !save.busy,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  LandingField(
                    label: 'Result ${i + 1} line',
                    placeholder: 'What it was',
                    controller: _rows[i].line,
                    maxLength: pageResultLineMax,
                    enabled: !save.busy,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  LandingField(
                    label: 'Result ${i + 1} label (optional)',
                    placeholder: 'Where it came from (optional)',
                    controller: _rows[i].label,
                    maxLength: pageResultLabelMax,
                    enabled: !save.busy,
                  ),
                  if (_half(i)) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      'A result needs both a figure and a line, or it is left out.',
                      style: LandingType.body(13, color: LandingColors.error),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Only results that are true and your own. Your page shows them '
            'as you type them.',
            style: quiet,
          ),
          const SizedBox(height: 16),
          LandingField(
            label: 'Your LinkedIn profile link (optional)',
            placeholder: 'https://www.linkedin.com/in/your-name',
            controller: _link,
            keyboardType: TextInputType.url,
            enabled: !save.busy,
          ),
        ],
        Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (save.error != null) ...<Widget>[
                const SizedBox(height: 12),
                ProfileAlert(
                  title: 'We couldn’t save that',
                  detail: save.error!,
                ),
              ],
              if (_done != null) ...<Widget>[
                const SizedBox(height: 12),
                SavedLine(_done!),
              ],
            ],
          ),
        ),
        if (actions.contains(ExtrasAction.save)) ...<Widget>[
          const SizedBox(height: 16),
          PrimaryButton(
            label: save.busy
                ? 'Saving…'
                : data.on
                ? 'Save these'
                : 'Show them on my page',
            size: LandingButtonSize.lg,
            expand: true,
            busy: save.busy,
            onPressed: anyHalf ? null : () => _submit(true),
          ),
        ],
        if (actions.contains(ExtrasAction.remove)) ...<Widget>[
          const SizedBox(height: 10),
          GhostButton(
            label: save.busy ? 'Removing…' : 'Remove them from my page',
            size: LandingButtonSize.lg,
            expand: true,
            busy: save.busy,
            onPressed: () => _submit(false),
          ),
        ],
        if (actions.contains(ExtrasAction.removeStale)) ...<Widget>[
          const SizedBox(height: 10),
          GhostButton(
            label: save.busy
                ? 'Removing…'
                : 'Remove my earlier yes, my results and my link',
            size: LandingButtonSize.lg,
            expand: true,
            busy: save.busy,
            onPressed: () => _submit(false),
          ),
        ],
      ],
    );
  }
}
