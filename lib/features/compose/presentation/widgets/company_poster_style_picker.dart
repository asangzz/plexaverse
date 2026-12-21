import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/company_poster_style.dart';

/// "Poster style" — a company page's nine looks (the web's
/// PosterStylePicker). None picked = the page's saved style.
class CompanyPosterStylePicker extends StatelessWidget {
  const CompanyPosterStylePicker({
    required this.value,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final String? value;
  final ValueChanged<String?> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    CompanyPosterStyle? chosen;
    for (final CompanyPosterStyle s in companyPosterStyles) {
      if (s.id == value) chosen = s;
    }
    return LandingPanel(
      tone: PanelTone.glass,
      radius: 24,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              'Poster style',
              style: LandingType.body(15, weight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            chosen?.blurb ??
                'Your page’s saved style. Pick another for this poster.',
            style: LandingType.body(
              13,
              lineHeight: 19,
              color: LandingColors.ink55,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final CompanyPosterStyle s in companyPosterStyles)
                ChipToggle(
                  label: s.label,
                  pressed: s.id == value,
                  onPressed: enabled
                      ? () => onChanged(s.id == value ? null : s.id)
                      : null,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
