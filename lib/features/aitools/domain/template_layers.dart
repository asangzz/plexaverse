/// The named layers of a Studio template that the customizer can fill — the
/// web's `TemplateCustomizer` scan, ported rule for rule.
///
/// A template is editable through three layer names: a text layer `title`, a
/// text layer `subtitle` and an image layer `image`, looked for inside a group
/// named `poster` when there is one, else anywhere in the design. Names are
/// compared without case, exactly as the web does.
class TemplateLayers {
  const TemplateLayers({
    this.hasTitle = false,
    this.hasSubtitle = false,
    this.hasImage = false,
    this.title = '',
    this.subtitle = '',
    this.foundDesign = true,
  });

  /// Reads `template.data` from `GET /studio/templates/[id]`.
  factory TemplateLayers.fromDesign(Object? data) {
    final Object? elements = data is Map ? data['elements'] : null;
    if (elements is! List) return const TemplateLayers(foundDesign: false);

    final List<Object?> roots = elements.cast<Object?>();
    final Map<Object?, Object?>? poster = _findPoster(roots);
    final Object? posterChildren = poster?['children'];
    final List<Object?> scope = posterChildren is List
        ? posterChildren.cast<Object?>()
        : roots;

    bool hasTitle = false, hasSubtitle = false, hasImage = false;
    String title = '', subtitle = '';
    void scan(List<Object?> list) {
      for (final Object? el in list) {
        if (el is! Map) continue;
        final String name = (el['name'] as Object? ?? '')
            .toString()
            .toLowerCase();
        final Object? type = el['type'];
        if (name == 'title' && type == 'text') {
          hasTitle = true;
          title = (el['text'] as Object? ?? '').toString();
        } else if (name == 'subtitle' && type == 'text') {
          hasSubtitle = true;
          subtitle = (el['text'] as Object? ?? '').toString();
        } else if (name == 'image' && type == 'image') {
          hasImage = true;
        }
        final Object? children = el['children'];
        if (children is List && children.isNotEmpty) {
          scan(children.cast<Object?>());
        }
      }
    }

    scan(scope);
    return TemplateLayers(
      hasTitle: hasTitle,
      hasSubtitle: hasSubtitle,
      hasImage: hasImage,
      title: title,
      subtitle: subtitle,
    );
  }

  final bool hasTitle;
  final bool hasSubtitle;
  final bool hasImage;

  /// The layers' current text, pre-filled into the fields.
  final String title;
  final String subtitle;

  /// False when the template carried no design at all.
  final bool foundDesign;

  bool get isEditable => hasTitle || hasSubtitle || hasImage;

  static Map<Object?, Object?>? _findPoster(List<Object?> list) {
    for (final Object? el in list) {
      if (el is! Map) continue;
      if ((el['name'] as Object? ?? '').toString().toLowerCase() == 'poster') {
        return el;
      }
      final Object? children = el['children'];
      if (children is List) {
        final Map<Object?, Object?>? found = _findPoster(
          children.cast<Object?>(),
        );
        if (found != null) return found;
      }
    }
    return null;
  }
}
