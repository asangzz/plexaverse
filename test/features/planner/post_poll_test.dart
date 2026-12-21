import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/posts/domain/library_post.dart';

void main() {
  Map<String, dynamic> post(Object? pollData) => <String, dynamic>{
    'id': 'p1',
    'content': 'Which one?',
    'createdAt': '2026-12-01T09:00:00.000Z',
    'pollData': pollData,
  };

  test('reads a stored poll: question, options and days', () {
    final LibraryPost p = LibraryPost.fromJson(
      post(<String, dynamic>{
        'question': 'Which do you ship first?',
        'options': <String>['Tests', 'Docs', 'Both'],
        'duration': 7,
      }),
    );
    expect(p.poll?.question, 'Which do you ship first?');
    expect(p.poll?.options, <String>['Tests', 'Docs', 'Both']);
    expect(p.poll?.duration, 7);
  });

  test('no poll when the row has none, or one the web would not draw', () {
    expect(LibraryPost.fromJson(post(null)).poll, isNull);
    expect(
      LibraryPost.fromJson(
        post(<String, dynamic>{
          'question': 'Only one?',
          'options': <String>['Yes'],
        }),
      ).poll,
      isNull,
    );
    expect(LibraryPost.fromJson(post('not a poll')).poll, isNull);
  });
}
