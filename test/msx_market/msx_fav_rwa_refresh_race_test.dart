import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_rwa_futures_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_rwa_spot_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_refresh_result.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

/// 自选 RWA 控制器的并发刷新：初始化、收藏事件、登录事件和下拉刷新可能同时发起，
/// 先发出的旧请求晚返回时，不能覆盖较新请求已经写入的结果。
///
/// 每次 `getSymbols` 调用拿到一个由测试控制的 Completer，
/// 这样可以让「先发的请求最后返回」。

/// 目录：按调用顺序依次交出 Completer，由测试决定各次请求何时、返回什么。
class _SpotCatalog extends MSXRwaSpotQuotaRepository {
  final List<Completer<List<MSXSpotQuotaListModel>>> calls = [];

  @override
  Future<List<MSXSpotQuotaListModel>> getSymbols({
    required String plateId,
    bool force = false,
  }) {
    final completer = Completer<List<MSXSpotQuotaListModel>>();
    calls.add(completer);
    return completer.future;
  }

  @override
  String? convertQuote(String quote, String amount) => null;
}

class _SpotStars extends MSXRwaSpotStarRepository {
  _SpotStars() : super(isLoggedIn: () => false);

  List<String> favorites = [];

  @override
  Future<List<String>> symbols() async => List<String>.of(favorites);
}

class _FuturesCatalog extends MSXRwaFuturesQuotaRepository {
  final List<Completer<List<MSXFuturesQuotaListBean>>> calls = [];

  @override
  Future<List<MSXFuturesQuotaListBean>> getSymbols({
    required String plateId,
    bool force = false,
  }) {
    final completer = Completer<List<MSXFuturesQuotaListBean>>();
    calls.add(completer);
    return completer.future;
  }

  @override
  String? convertQuote(String quote, String amount) => null;
}

class _FuturesStars extends MSXRwaFuturesStarRepository {
  _FuturesStars() : super(isLoggedIn: () => false);

  List<String> favorites = [];

  @override
  Future<List<String>> symbols() async => List<String>.of(favorites);
}

List<MSXSpotQuotaListModel> _spotCatalog() => [
      MSXSpotQuotaListModel()..symbol = 'aapl_usdt',
      MSXSpotQuotaListModel()..symbol = 'tsla_usdt',
    ];

List<MSXFuturesQuotaListBean> _futuresCatalog() => [
      MSXFuturesQuotaListBean(
          symbol: 'aapl_usdt', deliveryDate: 0, labels: const []),
      MSXFuturesQuotaListBean(
          symbol: 'tsla_usdt', deliveryDate: 0, labels: const []),
    ];

/// 让已完成的 Future 回调都跑完。
Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  setUp(() {
    Get.testMode = true;
  });
  tearDown(Get.reset);

  group('RWA 现货自选', () {
    late _SpotCatalog catalog;
    late _SpotStars stars;
    late MSXFavRwaSpotController controller;

    setUp(() async {
      catalog = _SpotCatalog();
      stars = _SpotStars();
      controller = MSXFavRwaSpotController(
        quotaRepository: catalog,
        starRepository: stars,
      );
      // onInit 会发出第一次刷新（calls[0]）。
      controller.onInit();
      await _flush();
    });

    tearDown(() => controller.onClose());

    test('旧请求晚于新请求返回时，不覆盖新结果', () async {
      expect(catalog.calls, hasLength(1));

      // 用户批量添加收藏后，收藏事件触发第二次刷新（calls[1]）。
      stars.favorites = ['tsla_usdt'];
      final second = controller.refreshData();
      await _flush();
      expect(catalog.calls, hasLength(2));

      // 新请求先返回：已有收藏，不再是推荐空态。
      catalog.calls[1].complete(_spotCatalog());
      await second;
      expect(controller.isOptionalEmpty, isFalse);
      expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);

      // 旧请求最后才返回，且读到的是旧收藏（空）。它不能把页面拉回推荐空态。
      stars.favorites = [];
      catalog.calls[0].complete(_spotCatalog());
      await _flush();

      expect(controller.isOptionalEmpty, isFalse);
      expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);
    });

    test('旧请求先返回、新请求后返回时，以新请求为准', () async {
      stars.favorites = ['aapl_usdt'];
      final second = controller.refreshData();
      await _flush();

      stars.favorites = ['tsla_usdt'];
      catalog.calls[0].complete(_spotCatalog());
      await _flush();
      // 旧请求不能结束等待态，否则会把最新请求未完成的页面当成已加载。
      expect(controller.isWaiting, isTrue);

      catalog.calls[1].complete(_spotCatalog());
      await second;

      expect(controller.isWaiting, isFalse);
      expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);
    });

    test('旧请求失败不会把已有最新结果标成失败', () async {
      stars.favorites = ['tsla_usdt'];
      final second = controller.refreshData();
      await _flush();

      catalog.calls[1].complete(_spotCatalog());
      await second;
      expect(controller.listData, isNotEmpty);

      catalog.calls[0].completeError(StateError('old request failed'));
      await _flush();

      expect(controller.loadFailed, isFalse);
      expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);
    });

    test('最新请求失败且没有旧列表时，显示失败态', () async {
      // setUp 里 onInit 发起的刷新拿不到返回值，这里另发一次来断言结果。
      final refresh = controller.refreshData();
      await _flush();
      catalog.calls[1].completeError(StateError('failed'));

      expect(await refresh, MSXRwaFuturesRefreshResult.failure);
      expect(controller.loadFailed, isTrue);
      expect(controller.isWaiting, isFalse);
    });

    test('有旧列表时刷新失败：保留列表，返回 failure', () async {
      stars.favorites = ['tsla_usdt'];
      catalog.calls[0].complete(_spotCatalog());
      await _flush();

      final refresh = controller.refreshData();
      await _flush();
      catalog.calls[1].completeError(StateError('network down'));

      expect(await refresh, MSXRwaFuturesRefreshResult.failure);
      expect(controller.loadFailed, isFalse);
      expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);
    });

    test('成功时返回 success', () async {
      final refresh = controller.refreshData();
      await _flush();
      catalog.calls[1].complete(_spotCatalog());

      expect(await refresh, MSXRwaFuturesRefreshResult.success);
    });

    test('失败后再次刷新成功，各次返回值互不影响', () async {
      final first = controller.refreshData();
      await _flush();
      catalog.calls[1].completeError(StateError('failed'));
      expect(await first, MSXRwaFuturesRefreshResult.failure);

      final retry = controller.refreshData();
      await _flush();
      catalog.calls[2].complete(_spotCatalog());

      expect(await retry, MSXRwaFuturesRefreshResult.success);
      expect(controller.loadFailed, isFalse);
    });

    test('被更新的刷新取代：旧请求无论成功或失败都返回 cancelled', () async {
      stars.favorites = ['tsla_usdt'];
      final older = controller.refreshData();
      await _flush();
      final newer = controller.refreshData();
      await _flush();
      // calls[0] 是 onInit 发起的，calls[1] 是 older，calls[2] 是 newer。
      catalog.calls[2].complete(_spotCatalog());
      expect(await newer, MSXRwaFuturesRefreshResult.success);

      catalog.calls[1].completeError(StateError('old request failed'));
      expect(await older, MSXRwaFuturesRefreshResult.cancelled);
      expect(controller.loadFailed, isFalse);
    });

    test('被更新的刷新取代：旧请求返回成功也是 cancelled，不写状态', () async {
      stars.favorites = ['tsla_usdt'];
      final older = controller.refreshData();
      await _flush();
      final newer = controller.refreshData();
      await _flush();
      catalog.calls[2].complete(_spotCatalog());
      await newer;

      stars.favorites = [];
      catalog.calls[1].complete(_spotCatalog());

      expect(await older, MSXRwaFuturesRefreshResult.cancelled);
      expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);
    });

    test('更新的刷新也失败时，旧请求仍返回 cancelled 而不是 failure', () async {
      final older = controller.refreshData();
      await _flush();
      final newer = controller.refreshData();
      await _flush();

      catalog.calls[2].completeError(StateError('newer failed'));
      expect(await newer, MSXRwaFuturesRefreshResult.failure);

      catalog.calls[1].completeError(StateError('older failed'));
      expect(await older, MSXRwaFuturesRefreshResult.cancelled);
    });

    test('收藏事件会触发新的刷新，并以其结果为准', () async {
      catalog.calls[0].complete(_spotCatalog());
      await _flush();
      expect(controller.isOptionalEmpty, isTrue);

      stars.favorites = ['tsla_usdt'];
      eventBus.fire(MSXCollectEvent(page: MSXRwaSpotStarRepository.eventPage));
      await _flush();
      expect(catalog.calls, hasLength(2));
      catalog.calls[1].complete(_spotCatalog());
      await _flush();

      expect(controller.isOptionalEmpty, isFalse);
      expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);
    });

    test('控制器销毁后，在途请求返回不再写入状态', () async {
      stars.favorites = ['tsla_usdt'];
      controller.onClose();

      catalog.calls[0].complete(_spotCatalog());
      await _flush();

      expect(controller.listData, isEmpty);
      expect(controller.isWaiting, isTrue);
    });
  });

  group('RWA 合约自选', () {
    late _FuturesCatalog catalog;
    late _FuturesStars stars;
    late MSXFavRwaFuturesController controller;

    setUp(() async {
      catalog = _FuturesCatalog();
      stars = _FuturesStars();
      controller = MSXFavRwaFuturesController(
        quotaRepository: catalog,
        starRepository: stars,
      );
      controller.onInit();
      await _flush();
    });

    tearDown(() => controller.onClose());

    test('旧请求晚于新请求返回时，不覆盖新结果', () async {
      expect(catalog.calls, hasLength(1));

      stars.favorites = ['tsla_usdt'];
      final second = controller.refreshData();
      await _flush();
      expect(catalog.calls, hasLength(2));

      catalog.calls[1].complete(_futuresCatalog());
      await second;
      expect(controller.isOptionalEmpty, isFalse);
      expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);

      stars.favorites = [];
      catalog.calls[0].complete(_futuresCatalog());
      await _flush();

      expect(controller.isOptionalEmpty, isFalse);
      expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);
    });

    test('旧请求先返回、新请求后返回时，以新请求为准', () async {
      stars.favorites = ['aapl_usdt'];
      final second = controller.refreshData();
      await _flush();

      stars.favorites = ['tsla_usdt'];
      catalog.calls[0].complete(_futuresCatalog());
      await _flush();
      expect(controller.isWaiting, isTrue);

      catalog.calls[1].complete(_futuresCatalog());
      await second;

      expect(controller.isWaiting, isFalse);
      expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);
    });

    test('旧请求失败不会把已有最新结果标成失败', () async {
      stars.favorites = ['tsla_usdt'];
      final second = controller.refreshData();
      await _flush();

      catalog.calls[1].complete(_futuresCatalog());
      await second;

      catalog.calls[0].completeError(StateError('old request failed'));
      await _flush();

      expect(controller.loadFailed, isFalse);
      expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);
    });

    test('最新请求失败且没有旧列表时，显示失败态', () async {
      // setUp 里 onInit 发起的刷新拿不到返回值，这里另发一次来断言结果。
      final refresh = controller.refreshData();
      await _flush();
      catalog.calls[1].completeError(StateError('failed'));

      expect(await refresh, MSXRwaFuturesRefreshResult.failure);
      expect(controller.loadFailed, isTrue);
      expect(controller.isWaiting, isFalse);
    });

    test('有旧列表时刷新失败：保留列表，返回 failure', () async {
      stars.favorites = ['tsla_usdt'];
      catalog.calls[0].complete(_futuresCatalog());
      await _flush();

      final refresh = controller.refreshData();
      await _flush();
      catalog.calls[1].completeError(StateError('network down'));

      expect(await refresh, MSXRwaFuturesRefreshResult.failure);
      expect(controller.loadFailed, isFalse);
      expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);
    });

    test('成功时返回 success', () async {
      final refresh = controller.refreshData();
      await _flush();
      catalog.calls[1].complete(_futuresCatalog());

      expect(await refresh, MSXRwaFuturesRefreshResult.success);
    });

    test('失败后再次刷新成功，各次返回值互不影响', () async {
      final first = controller.refreshData();
      await _flush();
      catalog.calls[1].completeError(StateError('failed'));
      expect(await first, MSXRwaFuturesRefreshResult.failure);

      final retry = controller.refreshData();
      await _flush();
      catalog.calls[2].complete(_futuresCatalog());

      expect(await retry, MSXRwaFuturesRefreshResult.success);
      expect(controller.loadFailed, isFalse);
    });

    test('被更新的刷新取代：旧请求失败返回 cancelled', () async {
      stars.favorites = ['tsla_usdt'];
      final older = controller.refreshData();
      await _flush();
      final newer = controller.refreshData();
      await _flush();
      // calls[0] 是 onInit 发起的，calls[1] 是 older，calls[2] 是 newer。
      catalog.calls[2].complete(_futuresCatalog());
      expect(await newer, MSXRwaFuturesRefreshResult.success);

      catalog.calls[1].completeError(StateError('old request failed'));
      expect(await older, MSXRwaFuturesRefreshResult.cancelled);
      expect(controller.loadFailed, isFalse);
    });

    test('被更新的刷新取代：旧请求返回成功也是 cancelled，不写状态', () async {
      stars.favorites = ['tsla_usdt'];
      final older = controller.refreshData();
      await _flush();
      final newer = controller.refreshData();
      await _flush();
      catalog.calls[2].complete(_futuresCatalog());
      await newer;

      stars.favorites = [];
      catalog.calls[1].complete(_futuresCatalog());

      expect(await older, MSXRwaFuturesRefreshResult.cancelled);
      expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);
    });

    test('更新的刷新也失败时，旧请求仍返回 cancelled 而不是 failure', () async {
      final older = controller.refreshData();
      await _flush();
      final newer = controller.refreshData();
      await _flush();

      catalog.calls[2].completeError(StateError('newer failed'));
      expect(await newer, MSXRwaFuturesRefreshResult.failure);

      catalog.calls[1].completeError(StateError('older failed'));
      expect(await older, MSXRwaFuturesRefreshResult.cancelled);
    });

    test('控制器销毁后，在途请求返回不再写入状态', () async {
      stars.favorites = ['tsla_usdt'];
      controller.onClose();

      catalog.calls[0].complete(_futuresCatalog());
      await _flush();

      expect(controller.listData, isEmpty);
      expect(controller.isWaiting, isTrue);
    });
  });
}
