import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/network/dio_client.dart';
import 'package:plexaverse/core/network/interceptors/error_interceptor.dart';
import 'package:plexaverse/features/compose/data/write_chat_repositories.dart';
import 'package:plexaverse/features/compose/domain/write_chat_models.dart';

/// What the chat Write puts on the wire for a topic of the audience bank —
/// the bodies of the web's `app/api/mobile/v1/write/**` and `/posts` routes.
class _Canned implements HttpClientAdapter {
  _Canned(this.data);
  final Object data;
  final List<RequestOptions> seen = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    seen.add(options);
    return ResponseBody.fromString(
      jsonEncode(<String, dynamic>{'data': data, 'error': null}),
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

(ApiWriteChatRepository, _Canned) _repo(Object data) {
  final _Canned adapter = _Canned(data);
  final Dio dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
    ..httpClientAdapter = adapter
    ..interceptors.add(ErrorInterceptor());
  return (ApiWriteChatRepository(DioClient(dio)), adapter);
}

void main() {
  test(
    'the card names its topic, and says nothing when there is none',
    () async {
      final (ApiWriteChatRepository repo, _Canned wire) = _repo(
        <String, dynamic>{'imageUrl': 'data:image/jpeg;base64,AA=='},
      );
      await repo.makeCard(content: 'x', ideaKey: 'bank:t1', variant: 1);
      expect(wire.seen.last.path, '/write/card');
      expect(wire.seen.last.data, <String, dynamic>{
        'content': 'x',
        'ideaKey': 'bank:t1',
        'variant': 1,
      });
      await repo.makeCard(content: 'x');
      expect(wire.seen.last.data, <String, dynamic>{'content': 'x'});
    },
  );

  test('a rewrite keeps the draft’s style', () async {
    final (ApiWriteChatRepository repo, _Canned wire) = _repo(<String, dynamic>{
      'content': 'y',
      'style': 'audience',
    });
    final RewriteResult r = await repo.rewrite(
      text: 'x',
      instruction: 'Shorter',
      ideaKey: 'bank:t1',
      style: PostStyle.audience,
    );
    expect(wire.seen.single.data, <String, dynamic>{
      'text': 'x',
      'instruction': 'Shorter',
      'ideaKey': 'bank:t1',
      'style': 'audience',
    });
    expect(r.style, PostStyle.audience);
  });

  test('the draft route’s answer: its style and its topic', () async {
    final (ApiWriteChatRepository repo, _) = _repo(<String, dynamic>{
      'kind': 'draft',
      'draft': <String, dynamic>{
        'content': 'x',
        'style': 'audience',
        'idea': <String, dynamic>{
          'key': 'bank:t1',
          'source': 'audience_bank',
          'label': 'T',
        },
        // The server adds the key here for builds that send nothing else.
        'substanceIds': <String>['bank:t1'],
      },
    });
    final DraftAnswer a = await repo.writeDraft(ideaKey: 'bank:t1');
    final WriteDraft d = (a as DraftWritten).draft;
    expect(d.style, PostStyle.audience);
    expect(d.idea?.source, IdeaSource.audienceBank);
  });

  test('the saved post names the topic it was written from', () async {
    final (ApiWriteChatRepository repo, _Canned wire) = _repo(<String, dynamic>{
      'id': 'p1',
    });
    await repo.savePost(
      const ChatPostToSave(content: 'x', status: 'draft', ideaKey: 'bank:t1'),
    );
    final Map<String, dynamic> sent =
        wire.seen.single.data as Map<String, dynamic>;
    expect(sent['ideaKey'], 'bank:t1');
    await repo.savePost(const ChatPostToSave(content: 'x', status: 'draft'));
    expect(
      (wire.seen.last.data as Map<String, dynamic>).containsKey('ideaKey'),
      isFalse,
    );
  });
}
