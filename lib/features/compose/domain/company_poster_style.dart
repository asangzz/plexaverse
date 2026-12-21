/// A company page's poster styles — the web's `lib/poster-style.ts`
/// (owner, 14 Dec 2026): each is the hero's art direction inside the page's
/// fixed frame. Ids are the wire values `/ai/poster` reads as `posterStyle`.
class CompanyPosterStyle {
  const CompanyPosterStyle(this.id, this.label, this.blurb);

  final String id;
  final String label;
  final String blurb;
}

const List<CompanyPosterStyle> companyPosterStyles = <CompanyPosterStyle>[
  CompanyPosterStyle(
    'professional',
    'Professional',
    'Real people at work, like a photo shoot.',
  ),
  CompanyPosterStyle(
    'product',
    'Product spotlight',
    'Your product in a clean studio shot.',
  ),
  CompanyPosterStyle(
    'offer',
    'Offer / Promo',
    'Bright and high-energy, like a sale ad.',
  ),
  CompanyPosterStyle(
    'launch',
    'Launch / News',
    'A dramatic reveal for big news.',
  ),
  CompanyPosterStyle(
    'minimal',
    'Minimal',
    'One simple object and lots of space.',
  ),
  CompanyPosterStyle('bold', 'Bold', 'Big shapes and strong colour.'),
  CompanyPosterStyle(
    'illustration',
    'Illustration',
    'A clean, friendly drawing.',
  ),
  CompanyPosterStyle('anime', 'Anime', 'Anime-style characters and scenes.'),
  CompanyPosterStyle('pixel', 'Pixel art', 'A retro video-game look.'),
];
