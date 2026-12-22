/// The weekly article's markdown, as blocks — the web's lib/article-blocks.ts
/// and the plain-text half of components/planner/SundayArticlePanel.tsx.
///
/// Exactly what the article prompt asks the model for: `##` / `###`
/// headings, blank-line-separated paragraphs, and `-` / `*` / `+` bullet
/// runs. Anything else falls through as a paragraph rather than disappearing.
library;

/// One block of an article body.
sealed class ArticleBlock {
  const ArticleBlock();
}

/// A `##` heading (a section).
final class ArticleH2 extends ArticleBlock {
  const ArticleH2(this.text);
  final String text;
}

/// A `###` (or deeper) heading.
final class ArticleH3 extends ArticleBlock {
  const ArticleH3(this.text);
  final String text;
}

/// A paragraph.
final class ArticleParagraph extends ArticleBlock {
  const ArticleParagraph(this.text);
  final String text;
}

/// A run of bullets.
final class ArticleBullets extends ArticleBlock {
  const ArticleBullets(this.items);
  final List<String> items;
}

final RegExp _heading = RegExp(r'^(#{1,6})\s+(.*)$');
final RegExp _bullet = RegExp(r'^[-*+]\s+(.*)$');

/// Splits the generated markdown into blocks (the web's `parseArticleBlocks`).
List<ArticleBlock> parseArticleBlocks(String? markdown) {
  final List<ArticleBlock> blocks = <ArticleBlock>[];
  List<String> paragraph = <String>[];
  List<String> bullets = <String>[];

  void flushParagraph() {
    if (paragraph.isNotEmpty) {
      blocks.add(ArticleParagraph(paragraph.join(' ').trim()));
      paragraph = <String>[];
    }
  }

  void flushBullets() {
    if (bullets.isNotEmpty) {
      blocks.add(ArticleBullets(bullets));
      bullets = <String>[];
    }
  }

  for (final String raw
      in (markdown ?? '').replaceAll('\r\n', '\n').split('\n')) {
    final String line = raw.trim();
    if (line.isEmpty) {
      flushParagraph();
      flushBullets();
      continue;
    }
    final RegExpMatch? heading = _heading.firstMatch(line);
    if (heading != null) {
      flushParagraph();
      flushBullets();
      final String text = heading.group(2)!.trim();
      if (text.isNotEmpty) {
        blocks.add(
          heading.group(1)!.length >= 3 ? ArticleH3(text) : ArticleH2(text),
        );
      }
      continue;
    }
    final RegExpMatch? bullet = _bullet.firstMatch(line);
    if (bullet != null) {
      flushParagraph();
      bullets.add(bullet.group(1)!.trim());
      continue;
    }
    flushBullets();
    paragraph.add(line);
  }
  flushParagraph();
  flushBullets();
  return blocks;
}

/// A run of one line: bold, italic or plain (the web's `inlineRuns`).
typedef InlineRun = ({String text, bool bold, bool italic});

final RegExp _inline = RegExp(r'\*\*([^*]+)\*\*|\*([^*\n]+)\*|_([^_\n]+)_');

/// Splits a line into bold / italic / plain runs. `**bold**` wins over
/// `*italic*` / `_italic_` because its delimiter is longer.
List<InlineRun> inlineRuns(String text) {
  final List<InlineRun> runs = <InlineRun>[];
  int last = 0;
  for (final RegExpMatch m in _inline.allMatches(text)) {
    if (m.start > last) {
      runs.add((
        text: text.substring(last, m.start),
        bold: false,
        italic: false,
      ));
    }
    if (m.group(1) != null) {
      runs.add((text: m.group(1)!, bold: true, italic: false));
    } else {
      runs.add((text: m.group(2) ?? m.group(3)!, bold: false, italic: true));
    }
    last = m.end;
  }
  if (last < text.length) {
    runs.add((text: text.substring(last), bold: false, italic: false));
  }
  return runs.isEmpty
      ? <InlineRun>[(text: text, bold: false, italic: false)]
      : runs;
}

String _plain(String text) =>
    inlineRuns(text).map((InlineRun r) => r.text).join();

/// The text a paste carries: markers stripped, bullets as "• " lines,
/// blocks a blank line apart (the web's `blocksToPlain`).
String blocksToPlain(List<ArticleBlock> blocks) => blocks
    .map(
      (ArticleBlock b) => switch (b) {
        ArticleBullets(:final List<String> items) =>
          items.map((String i) => '• ${_plain(i)}').join('\n'),
        ArticleH2(:final String text) ||
        ArticleH3(:final String text) ||
        ArticleParagraph(:final String text) => _plain(text),
      },
    )
    .join('\n\n');

/// The article's word count, without the bullet glyphs (the web's
/// `countWords`).
int countArticleWords(List<ArticleBlock> blocks) {
  final String plain = blocksToPlain(
    blocks,
  ).replaceAll(RegExp(r'^•\s+', multiLine: true), '').trim();
  return plain.isEmpty ? 0 : plain.split(RegExp(r'\s+')).length;
}

/// How many sections (`##` headings) the article has.
int articleSections(List<ArticleBlock> blocks) =>
    blocks.whereType<ArticleH2>().length;
