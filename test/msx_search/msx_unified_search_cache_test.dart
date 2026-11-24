import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_unified_search.dart';

void main() {
  test('全部成功后所有分类包括空结果均已缓存，切分类不发请求', () async {
    final calls = <String>[];
    final session = MSXUnifiedSearchSession((keyword, tab) async {
      calls.add(tab);
      return MSXUnifiedSearchResult.fromJson({});
    });
    addTearDown(session.dispose);
    session.setKeyword('apple');
    expect(session.isLoaded('all'), isFalse);
    await session.ensure('all');
    for (final tab in msxSearchTabs) {
      expect(session.isLoaded(tab), isTrue);
      await session.ensure(tab);
    }
    expect(calls, ['all']);
    session.setKeyword('other');
    expect(session.isLoaded('all'), isFalse);
    session.setKeyword('apple');
    expect(session.isLoaded('spot_rwa'), isTrue);
  });

  test('在途及失败的请求不算缓存，失败后可重新请求', () async {
    final requests = <Completer<MSXUnifiedSearchResult>>[];
    final session = MSXUnifiedSearchSession((keyword, tab) {
      final result = Completer<MSXUnifiedSearchResult>();
      requests.add(result);
      return result.future;
    });
    addTearDown(session.dispose);
    session.setKeyword('apple');
    final first = session.ensure('spot_rwa');
    expect(session.isLoaded('spot_rwa'), isFalse);
    final failed = expectLater(first, throwsStateError);
    requests.single.completeError(StateError('mock failure'));
    await failed;
    expect(session.isLoaded('spot_rwa'), isFalse);
    final retry = session.ensure('spot_rwa');
    requests.last.complete(MSXUnifiedSearchResult.fromJson({}));
    await retry;
    expect(session.isLoaded('spot_rwa'), isTrue);
    expect(session.isLoaded('all'), isFalse);
    expect(session.isLoaded('mpoint'), isFalse);
    expect(requests, hasLength(2));
  });

  test('旧关键词的迟到响应不能将新关键词标记为已缓存', () async {
    final result = Completer<MSXUnifiedSearchResult>();
    final session = MSXUnifiedSearchSession((keyword, tab) => result.future);
    addTearDown(session.dispose);
    session.setKeyword('old');
    final pending = session.ensure('all');
    session.setKeyword('new');
    result.complete(MSXUnifiedSearchResult.fromJson({}));
    await pending;
    for (final tab in msxSearchTabs) {
      expect(session.isLoaded(tab), isFalse);
    }
  });
}
