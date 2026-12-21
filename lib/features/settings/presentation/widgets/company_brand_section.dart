import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../preferences/domain/user_preferences.dart';
import '../../application/settings_write_controller.dart';
import '../../../onboarding/domain/onboarding_inputs.dart';
import 'poster_defaults_panels.dart';
import 'settings_page_kit.dart';
import 'settings_section.dart';

/// **Company brand details** — company-brand users only.
///
/// These five fields are what every company post is written *from*: without
/// them the generator has a page name and nothing else, and the output reads
/// like it. The web says so in its own sub-copy, reproduced here verbatim.
///
/// Then the web's sibling controls: the brand logo, the poster theme and
/// colours (typed, or matched from a poster), a company page's default AI
/// poster style, and the Studio design posters are filled into.
class CompanyBrandSection extends ConsumerStatefulWidget {
  const CompanyBrandSection({required this.preferences, super.key});

  final UserPreferences preferences;

  @override
  ConsumerState<CompanyBrandSection> createState() =>
      _CompanyBrandSectionState();
}

class _CompanyBrandSectionState extends ConsumerState<CompanyBrandSection> {
  late final TextEditingController _industry = TextEditingController(
    text: widget.preferences.companyIndustry ?? '',
  );
  late final TextEditingController _website = TextEditingController(
    text: widget.preferences.companyWebsite ?? '',
  );
  late final TextEditingController _tagline = TextEditingController(
    text: widget.preferences.companyTagline ?? '',
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.preferences.companyDescription ?? '',
  );

  /// One feature per line — the same shape the web's textarea uses, and the
  /// same shape the generator reads.
  late final TextEditingController _features = TextEditingController(
    text: widget.preferences.companyFeatures.join('\n'),
  );

  @override
  void dispose() {
    _industry.dispose();
    _website.dispose();
    _tagline.dispose();
    _description.dispose();
    _features.dispose();
    _primary.dispose();
    _secondary.dispose();
    super.dispose();
  }

  /// Seeded from what is saved, like every other field here — a style
  /// editor that opens blank reads as "nothing is set" rather than showing
  /// the user what their posters currently use.
  late String _posterTheme = widget.preferences.posterTheme;
  late final TextEditingController _primary = TextEditingController(
    text: widget.preferences.posterPrimaryColor ?? '',
  );
  late final TextEditingController _secondary = TextEditingController(
    text: widget.preferences.posterSecondaryColor ?? '',
  );

  /// `#RRGGBB`, upper-cased, `#` restored — or null for "leave it to the
  /// product default". Anything that is not six hex digits is treated as
  /// unset rather than sent, because the server composites with it and a
  /// malformed value would produce a poster nobody chose.
  static String? _hex(String raw) {
    final String v = raw.trim().replaceAll('#', '').toUpperCase();
    if (v.isEmpty) return null;
    return RegExp(r'^[0-9A-F]{6}$').hasMatch(v) ? '#$v' : null;
  }

  /// Picks a logo, uploads it, and saves the URL immediately.
  ///
  /// Saved on pick rather than folded into the Save button: the upload has
  /// already happened by then, and leaving the URL unsaved would mean a file
  /// sitting in storage that nothing references if the user backs out.
  ///
  /// The whole pick-upload-save sits on the controller. Half of it here was
  /// what let the saved URL exist in two places at once — the preferences row
  /// and a widget field — and the widget's copy is the one that can be stale.
  Future<void> _pickLogo() async {
    final String? note = await ref
        .read(settingsWriteControllerProvider.notifier)
        .pickAndSaveCompanyLogo();
    if (note == null || !mounted) return;
    showSettingsMessage(context, note);
  }

  /// "Match from a poster": fills the theme and colours from a poster the
  /// company already uses. Nothing is saved until Save brand details, as on
  /// the web.
  Future<void> _matchPoster() async {
    final PosterMatch? found = await ref
        .read(settingsWriteControllerProvider.notifier)
        .matchPosterStyle();
    if (found == null || !mounted) return;
    final PosterStyle? style = found.style;
    if (style == null) {
      showSettingsMessage(context, found.error ?? 'Failed to analyse poster.');
      return;
    }
    setState(() {
      if (style.theme == 'dark' || style.theme == 'light') {
        _posterTheme = style.theme!;
      }
      if (style.primaryColor != null) _primary.text = style.primaryColor!;
      if (style.secondaryColor != null) _secondary.text = style.secondaryColor!;
    });
    showSettingsMessage(
      context,
      'Poster style detected — review and Save to apply.',
    );
  }

  Future<void> _save() async {
    final String? failure = await ref
        .read(settingsWriteControllerProvider.notifier)
        .saveCompanyBrand(
          companyIndustry: _industry.text.trim(),
          companyWebsite: _website.text.trim(),
          companyTagline: _tagline.text.trim(),
          companyDescription: _description.text.trim(),
          companyFeatures: _features.text
              .split('\n')
              .map((String line) => line.trim())
              .where((String line) => line.isNotEmpty)
              .toList(growable: false),
          posterTheme: _posterTheme,
          posterPrimaryColor: _hex(_primary.text),
          posterSecondaryColor: _hex(_secondary.text),
        );
    if (!mounted) return;
    showSettingsMessage(
      context,
      failure ?? 'Company brand details saved — your posts will use them.',
    );
  }

  @override
  Widget build(BuildContext context) {
    // Read from the preferences row rather than mirrored onto this State: the
    // upload saves it, which republishes the row the whole section renders
    // from, so there is only ever one answer to "is there a logo".
    final String? logoUrl = widget.preferences.companyLogoUrl;
    final bool saving = ref.watch(
      settingsWriteControllerProvider.select(
        (Set<String> open) => open.contains(SettingsWrite.companyBrand),
      ),
    );
    final bool uploadingLogo = ref.watch(
      settingsWriteControllerProvider.select(
        (Set<String> open) => open.contains(SettingsWrite.companyLogo),
      ),
    );

    final bool matching = ref.watch(
      settingsWriteControllerProvider.select(
        (Set<String> open) => open.contains(SettingsWrite.posterMatch),
      ),
    );

    return SettingsSection(
      title: 'Company brand details',
      lead:
          'Used to write your company posts in the right voice. The more '
          'specific, the better your content.',
      boxed: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LandingField(
            controller: _industry,
            label: 'Industry',
            placeholder: 'e.g. DevOps tooling, B2B SaaS, FinTech',
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          LandingField(
            controller: _website,
            label: 'Website',
            placeholder: 'Shown on posters, e.g. www.yourcompany.com',
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          LandingField(
            controller: _tagline,
            label: 'Tagline',
            tag: LandingFieldTag.optional,
            placeholder: 'e.g. Ship reliable infrastructure faster',
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          LandingField(
            controller: _description,
            label: 'What does your company do?',
            placeholder:
                'Who do you serve, and what makes you different? '
                '(2–4 sentences)',
            multiline: true,
            minLines: 3,
            maxLines: 6,
          ),
          const SizedBox(height: 12),
          LandingField(
            controller: _features,
            label: 'Products & services (one per line)',
            placeholder:
                'PGP in Applied AI\n1:1 mentorship\nJob placement support',
            multiline: true,
            minLines: 3,
            maxLines: 8,
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: PrimaryButton(
              label: saving ? 'Saving…' : 'Save brand details',
              busy: saving,
              onPressed: saving ? null : _save,
            ),
          ),
          const SizedBox(height: 18),
          const SettingsRule(),
          const SizedBox(height: 12),
          SettingsActionRow(
            title: 'Brand logo',
            subtitle: logoUrl == null
                ? 'No brand logo yet — posters generate without one.'
                : 'Brand logo set. Posters will use it.',
            action: SettingsPillButton(
              label: logoUrl == null ? 'Add logo' : 'Replace',
              busy: uploadingLogo,
              onPressed: uploadingLogo ? null : _pickLogo,
            ),
          ),
          const SizedBox(height: 12),
          const SettingsRule(),
          const SizedBox(height: 18),
          Text(
            'Poster style',
            style: LandingType.mono(
              13,
              weight: FontWeight.w500,
              lineHeight: 19,
              color: LandingColors.ink62,
            ),
          ),
          SettingsSwitchRow(
            title: 'Dark posters',
            value: _posterTheme == 'dark',
            onChanged: (bool dark) =>
                setState(() => _posterTheme = dark ? 'dark' : 'light'),
          ),
          const SizedBox(height: 8),
          LandingField(
            controller: _primary,
            label: 'Primary colour',
            placeholder: '#7000FF',
          ),
          const SizedBox(height: 12),
          LandingField(
            controller: _secondary,
            label: 'Secondary colour',
            placeholder: '#0F172A',
          ),
          const SizedBox(height: 8),
          // Hex rather than a colour wheel, deliberately: a brand colour is
          // a value the user already has written down somewhere, and typing
          // it is more accurate than finding it on a gradient.
          const SettingsNote(
            'Six hex digits, with or without the #. Left blank, posters use '
            'the product default.',
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: GhostButton(
              label: matching ? 'Analysing…' : 'Match from a poster',
              icon: LandingIcons.image,
              busy: matching,
              onPressed: matching ? null : _matchPoster,
            ),
          ),
          if (widget.preferences.isCompanyPage) ...<Widget>[
            const SizedBox(height: 18),
            const SettingsRule(),
            const SizedBox(height: 18),
            DefaultPosterStylePanel(preferences: widget.preferences),
          ],
          const SizedBox(height: 18),
          const SettingsRule(),
          const SizedBox(height: 18),
          PosterTemplatePanel(preferences: widget.preferences),
        ],
      ),
    );
  }
}
