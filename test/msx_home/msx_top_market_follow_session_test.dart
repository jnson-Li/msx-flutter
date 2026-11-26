import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_model/msx_top_market_repository_new.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

void main() {
  group('首页榜单订阅代数', () {
    test('停止后的配置回包不发布，新一轮回包可以发布', () async {
      final requests = <Completer<MSXHomeTopConfig?>>[];
      final listener = _RankListener();
      final repository = _repository(requests, listener);

      repository.startTopMarketFollow();
      repository.stopTopMarketFollow();
      requests.single.complete(MSXHomeTopConfig());
      await _flush();

      expect(listener.publishes, 0);
      expect(listener.spotFailures, 0);
      expect(listener.futuresFailures, 0);

      // 上一代请求在新一轮开始后才返回，也不能发布。
      repository.startTopMarketFollow();
      final previous = requests.last;
      repository.stopTopMarketFollow();
      repository.startTopMarketFollow();
      previous.complete(MSXHomeTopConfig());
      await _flush();
      expect(listener.publishes, 0);

      requests.last.complete(MSXHomeTopConfig());
      await _flush();
      expect(listener.publishes, 1);
    });

    test('停止后的配置失败不通知榜单失败', () async {
      final requests = <Completer<MSXHomeTopConfig?>>[];
      final listener = _RankListener();
      final repository = _repository(requests, listener);

      repository.startTopMarketFollow();
      repository.stopTopMarketFollow();
      requests.single.completeError(StateError('stale'));
      await _flush();

      expect(listener.publishes, 0);
      expect(listener.spotFailures, 0);
      expect(listener.futuresFailures, 0);
    });
  });
}

MSXTopMarketNewRepository _repository(
  List<Completer<MSXHomeTopConfig?>> requests,
  _RankListener listener,
) {
  return MSXTopMarketNewRepository(
    delegate: listener,
    skipLiveFollowLoads: true,
    topConfigRequest: () {
      final request = Completer<MSXHomeTopConfig?>();
      requests.add(request);
      return request.future;
    },
  );
}

Future<void> _flush() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

class _RankListener implements MSXTopMarketNewListener {
  int publishes = 0;
  int spotFailures = 0;
  int futuresFailures = 0;

  @override
  void didReceiveTopMarketData({
    List<MSXHomeListWidgetModel>? up,
    List<MSXHomeListWidgetModel>? down,
    List<MSXHomeListWidgetModel>? hot,
    List<MSXHomeListWidgetModel>? newest,
    List<MSXHomeListWidgetModel>? hotFutures,
    List<MSXHomeListWidgetModel>? upFutures,
    List<MSXHomeListWidgetModel>? downFutures,
    List<MSXHomeListWidgetModel>? newestFutures,
  }) {
    publishes++;
  }

  @override
  void didFailHomeSpotRanks() {
    spotFailures++;
  }

  @override
  void didFailHomeFuturesRanks() {
    futuresFailures++;
  }

  @override
  void didReceiveHomeSpotFavorites(
    List<MSXSpotQuotaListModel> spotList,
    bool isSpotEmpty,
  ) {}

  @override
  void didReceiveHomeFutureFavorites(
    List<MSXFuturesQuotaListBean> futureList,
    bool isFuturesEmpty,
  ) {}

  @override
  void didFailHomeSpotFavorites() {}

  @override
  void didFailHomeFutureFavorites() {}
}
