/// A company page's AI poster styles (the web's lib/poster-style.ts, owner
/// 14 Dec 2026): the art direction of the poster's picture; the brand frame
/// around it never changes. Ids are stored server-side — never rename one.
class PosterStyleOption {
  const PosterStyleOption(this.id, this.label, this.blurb);

  final String id;
  final String label;
  final String blurb;
}

const List<PosterStyleOption> kPosterStyles = <PosterStyleOption>[
  PosterStyleOption(
    'professional',
    'Professional',
    'Real people at work, like a photo shoot.',
  ),
  PosterStyleOption(
    'product',
    'Product spotlight',
    'Your product in a clean studio shot.',
  ),
  PosterStyleOption(
    'offer',
    'Offer / Promo',
    'Bright and high-energy, like a sale ad.',
  ),
  PosterStyleOption(
    'launch',
    'Launch / News',
    'A dramatic reveal for big news.',
  ),
  PosterStyleOption(
    'minimal',
    'Minimal',
    'One simple object and lots of space.',
  ),
  PosterStyleOption('bold', 'Bold', 'Big shapes and strong colour.'),
  PosterStyleOption(
    'illustration',
    'Illustration',
    'A clean, friendly drawing.',
  ),
  PosterStyleOption('anime', 'Anime', 'Anime-style characters and scenes.'),
  PosterStyleOption('pixel', 'Pixel art', 'A retro video-game look.'),
];

/// The request's pick, then the day's, then the company's default — the
/// web's `resolvePosterStyle`; an id that no longer parses is skipped.
String resolvePosterStyle(String? picked, String? day, String fallback) {
  bool known(String? id) =>
      id != null && kPosterStyles.any((PosterStyleOption s) => s.id == id);
  if (known(picked)) return picked!;
  if (known(day)) return day!;
  if (known(fallback)) return fallback;
  return 'professional';
}
