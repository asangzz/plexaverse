import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../domain/post_counts.dart';
import '../domain/post_library_repository.dart';
import 'post_library_repositories.dart';

/// Reads the library's figures (`GET /posts/counts`).
///
/// Its own seam rather than a method on [PostLibraryRepository], so the
/// fakes other features' tests write of that interface keep compiling.
abstract class PostCountsReader {
  Future<PostCounts> fetchCounts();
}

class ApiPostCountsReader implements PostCountsReader {
  const ApiPostCountsReader(this._client);

  final DioClient _client;

  @override
  Future<PostCounts> fetchCounts() async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiPaths.postsCounts,
    );
    final Map<String, dynamic>? data = response.data;
    if (data == null) throw StateError('posts/counts returned no body');
    return PostCounts.fromJson(data);
  }
}

/// The mock flavor's figures, counted off the mock library itself so the
/// kicker and the tabs always agree with the list underneath.
class FakePostCountsReader implements PostCountsReader {
  const FakePostCountsReader(this._library);

  final PostLibraryRepository _library;

  @override
  Future<PostCounts> fetchCounts() async {
    final List<LibraryPost> all = (await _library.fetchPage(limit: 1000)).posts;
    final DateTime now = DateTime.now();
    int of(PostLibraryStatus s) =>
        all.where((LibraryPost p) => p.status == s).length;
    return PostCounts(
      total: all.length,
      published: of(PostLibraryStatus.published),
      scheduled: all
          .where(
            (LibraryPost p) =>
                p.status == PostLibraryStatus.approved &&
                (p.scheduledFor?.isAfter(now) ?? false),
          )
          .length,
      pendingApproval: of(PostLibraryStatus.pendingApproval),
      failed: of(PostLibraryStatus.failed),
    );
  }
}

final Provider<PostCountsReader> postCountsReaderProvider =
    Provider<PostCountsReader>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      if (useFake && !kReleaseMode) {
        return FakePostCountsReader(ref.watch(postLibraryRepositoryProvider));
      }
      return ApiPostCountsReader(ref.watch(dioClientProvider));
    });
