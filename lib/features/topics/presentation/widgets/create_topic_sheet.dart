import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// What the user typed into the Create Topic form.
///
/// Returned from the sheet rather than written from inside it: the sheet is a
/// form, the page owns the network call, and keeping the split means the sheet
/// renders in a test without a repository.
class NewTopicDraft {
  const NewTopicDraft({
    required this.name,
    required this.keywords,
    this.description,
  });

  final String name;

  /// Already split on commas, trimmed, and stripped of empties — exactly what
  /// the web does before it POSTs.
  final List<String> keywords;

  /// Null when the box was left empty. The column is nullable and the web
  /// posts `description || null`, so an empty string is never stored.
  final String? description;
}

/// The Create Topic form, as a sheet.
///
/// The web opens a centred modal over a `bg-black/60 backdrop-blur-sm`
/// scrim. A phone's equivalent is a sheet on the app's own ground — a
/// centred dialog on a 390pt screen is a modal that has to fight the
/// keyboard for the same space.
///
/// Returns a [NewTopicDraft] on submit, or null if dismissed.
Future<NewTopicDraft?> showCreateTopicSheet(BuildContext context) {
  return LandingSheet.show<NewTopicDraft>(
    context,
    builder: (BuildContext _) => const _CreateTopicSheet(),
  );
}

class _CreateTopicSheet extends StatefulWidget {
  const _CreateTopicSheet();

  @override
  State<_CreateTopicSheet> createState() => _CreateTopicSheetState();
}

class _CreateTopicSheetState extends State<_CreateTopicSheet> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _keywords = TextEditingController();

  /// Null until the user has tried to submit once. Showing "Topic Name is
  /// required" on an untouched form scolds someone who has not done anything
  /// wrong yet.
  String? _nameError;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _keywords.dispose();
    super.dispose();
  }

  void _submit() {
    final String name = _name.text.trim();
    if (name.isEmpty) {
      // Amber, via ZaveField's error state — Zave has no red.
      setState(() => _nameError = 'A topic needs a name.');
      return;
    }

    final String description = _description.text.trim();

    Navigator.of(context).pop(
      NewTopicDraft(
        name: name,
        description: description.isEmpty ? null : description,
        keywords: _keywords.text
            .split(',')
            .map((String k) => k.trim())
            .where((String k) => k.isNotEmpty)
            .toList(growable: false),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LandingSheet(
      title: 'Create Topic',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LandingField(
            controller: _name,
            label: 'Topic name',
            placeholder: 'e.g., Tech Leadership',
            error: _nameError,
            textInputAction: TextInputAction.next,
            onChanged: (String _) {
              if (_nameError != null) setState(() => _nameError = null);
            },
          ),
          const SizedBox(height: 16),
          LandingField(
            controller: _description,
            label: 'Description',
            placeholder: 'What should the AI write about?',
            multiline: true,
            minLines: 3,
            maxLines: 4,
          ),
          const SizedBox(height: 16),
          LandingField(
            controller: _keywords,
            label: 'Keywords',
            placeholder: 'e.g., AI, productivity, startups',
            hint: 'Comma-separated.',
            textInputAction: TextInputAction.done,
            onSubmitted: (String _) => _submit(),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Create Topic',
            expand: true,
            onPressed: _submit,
          ),
          const SizedBox(height: 10),
          GhostButton(
            label: 'Cancel',
            expand: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
