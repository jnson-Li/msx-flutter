import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

/// 一次请求的参数快照。
class _Call {
  const _Call(this.version, this.includeHidden);

  final String? version;
  final bool includeHidden;

  @override
  bool operator ==(Object other) =>
      other is _Call &&
      other.version == version &&
      other.includeHidden == includeHidden;

  @override
  int get hashCode => Object.hash(version, includeHidden);

  @override
  String toString() => '_Call($version, $includeHidden)';
}

/// 记录每次请求的参数，并按顺序返回预置响应。
class _FakeLoader {
  _FakeLoader(this.responses);

  final List<dynamic> responses;
  final List<_Call> calls = [];

  Future<dynamic> call({String? version, bool includeHidden = false}) async {
    calls.add(_Call(version, includeHidden));
    final index = calls.length - 1;
    final response =
        responses[index < responses.length ? index : responses.length - 1];
    if (response is Exception) {
      throw response;
    }
    return response;
  }
}

Map<String, dynamic> _response({
  required String version,
  required List<Map<String, dynamic>> currencies,
}) =>
    {'version': version, 'currencies': currencies};

Map<String, dynamic> _coin(int id, String currency, {int? isListing}) => {
      'id': id,
      'currency': currency,
      'fullName': currency,
      if (isListing != null) 'isListing': isListing,
    };

void main() {
  late List<Map> saved;

  setUp(() {
    saved = [];
  });

  MSXCurrencyConfigRepository build(
    _FakeLoader loader, {
    List<MSXCurrencyConfig>? Function()? readCache,
  }) =>
      MSXCurrencyConfigRepository.forTest(
        loader: loader.call,
        saveCache: saved.add,
        readCache: readCache,
      );

  test('停用连接时读取和主动刷新币种配置只使用缓存', () async {
    final loader = _FakeLoader([
      _response(version: 'v1', currencies: [_coin(1, 'BTC')]),
    ]);
    final emptyRepo = build(loader);
    final cachedRepo = build(
      loader,
      readCache: () => [MSXCurrencyConfig(id: 2, currency: 'ETH')],
    )..getSPCurrencyConfig();
    final previousBlocked = MSXEnvironmentSwitchGate.blocked;
    addTearDown(() => MSXEnvironmentSwitchGate.blocked = previousBlocked);
    MSXEnvironmentSwitchGate.blocked = true;

    expect(emptyRepo.getCurrencyConfig(currency: 'BTC'), isNull);
    expect(cachedRepo.getCurrencyConfig(currency: 'ETH')?.id, 2);
    await emptyRepo.updateCurrencyConfig();
    cachedRepo.cleanUpdateCurrencyConfig();
    expect(await emptyRepo.getCurrencyConfigFromApi(), isEmpty);
    expect((await cachedRepo.getCurrencyConfigFromApi()).single.id, 2);
    expect(loader.calls, isEmpty);
    expect(saved, isEmpty);

    // 模拟新进程的门禁初始状态，当前生产进程不会恢复连接。
    MSXEnvironmentSwitchGate.blocked = false;
    expect(emptyRepo.getCurrencyConfig(currency: 'BTC'), isNull);
    expect(loader.calls, [const _Call(null, true)]);
    await Future<void>.delayed(Duration.zero);
    expect(emptyRepo.getCurrencyConfig(currency: 'BTC')?.id, 1);
  });

  group('updateCurrencyConfig', () {
    test('请求带 includeHidden=true，隐藏币种与上架状态原样进入缓存', () async {
      final loader = _FakeLoader([
        _response(version: 'v1', currencies: [
          _coin(1, 'BTC'),
          _coin(2, 'HID', isListing: 0),
          _coin(3, 'ETH'),
        ]),
      ]);
      final repo = build(loader);

      await repo.updateCurrencyConfig();

      expect(loader.calls, [const _Call(null, true)]);
      expect(repo.getAllCurrencyConfig()!.map((e) => e.currency),
          unorderedEquals(['BTC', 'HID', 'ETH']));
      expect(repo.getCurrencyConfig(currency: 'hid')?.isListing, 0);
      expect(repo.getCurrencyConfigById(currencyId: 3)?.currency, 'ETH');
      expect(saved, hasLength(1));
    });

    test('第二次请求携带上次版本且仍带 includeHidden', () async {
      final loader = _FakeLoader([
        _response(version: 'v1', currencies: [_coin(1, 'BTC')]),
        _response(
            version: 'v2', currencies: [_coin(1, 'BTC'), _coin(2, 'SOL')]),
      ]);
      final repo = build(loader);

      await repo.updateCurrencyConfig();
      await repo.updateCurrencyConfig();

      expect(loader.calls, [
        const _Call(null, true),
        const _Call('v1', true),
      ]);
      expect(repo.getCurrencyConfig(currency: 'sol')?.id, 2);
    });

    test('cleanUpdateCurrencyConfig 清空版本后重新全量请求', () async {
      final loader = _FakeLoader([
        _response(version: 'v1', currencies: [_coin(1, 'BTC')]),
      ]);
      final repo = build(loader);
      await repo.updateCurrencyConfig();

      repo.cleanUpdateCurrencyConfig();
      await Future<void>.delayed(Duration.zero);

      expect(loader.calls.last, const _Call(null, true));
    });

    test('响应没有 currencies 清单时不覆盖已有缓存也不落盘', () async {
      final loader = _FakeLoader([
        _response(version: 'v1', currencies: [_coin(1, 'BTC')]),
        {'version': 'v1'},
      ]);
      final repo = build(loader);

      await repo.updateCurrencyConfig();
      await repo.updateCurrencyConfig();

      expect(repo.getCurrencyConfig(currency: 'btc')?.id, 1);
      expect(saved, hasLength(1));
    });

    test('请求失败时保留旧缓存，不抛出，后续可重试', () async {
      final loader = _FakeLoader([
        _response(version: 'v1', currencies: [_coin(1, 'BTC')]),
        Exception('network down'),
        _response(version: 'v2', currencies: [_coin(2, 'ETH')]),
      ]);
      final repo = build(loader);
      await repo.updateCurrencyConfig();

      await repo.updateCurrencyConfig();
      expect(repo.getCurrencyConfig(currency: 'btc')?.id, 1);

      await repo.updateCurrencyConfig();
      expect(repo.getCurrencyConfig(currency: 'eth')?.id, 2);
      expect(loader.calls.every((c) => c.includeHidden), isTrue);
    });
  });

  group('getCurrencyConfigFromApi', () {
    test('强制请求不传版本但带 includeHidden，并返回含隐藏币的完整列表', () async {
      final loader = _FakeLoader([
        _response(version: 'v9', currencies: [
          _coin(1, 'BTC'),
          _coin(2, 'HID', isListing: 0),
        ]),
      ]);
      final repo = build(loader);

      final list = await repo.getCurrencyConfigFromApi();

      expect(loader.calls, [const _Call(null, true)]);
      expect(list.map((e) => e.currency), ['BTC', 'HID']);
      expect(repo.getCurrencyConfigById(currencyId: 2)?.isListing, 0);
      expect(saved, hasLength(1));
    });

    test('响应为空时返回空列表且不落盘', () async {
      final loader = _FakeLoader([null]);
      final repo = build(loader);

      expect(await repo.getCurrencyConfigFromApi(), isEmpty);
      expect(saved, isEmpty);
      expect(loader.calls.single.includeHidden, isTrue);
    });
  });

  group('缓存为空时的兜底请求', () {
    test('asynGetAllCurrencyConfig 的所有请求都带 includeHidden', () async {
      final loader = _FakeLoader([
        _response(version: 'v1', currencies: [
          _coin(1, 'BTC'),
          _coin(2, 'HID', isListing: 0),
        ]),
      ]);
      final repo = build(loader);

      final list = await repo.asynGetAllCurrencyConfig();

      expect(loader.calls, isNotEmpty);
      expect(loader.calls.every((c) => c.includeHidden), isTrue);
      expect(list!.map((e) => e.currency), contains('HID'));
    });

    test('读取方法在缓存为空时触发的后台刷新也带 includeHidden', () async {
      final loader = _FakeLoader([
        _response(version: 'v1', currencies: [_coin(1, 'BTC')]),
      ]);
      final repo = build(loader);

      expect(repo.getCurrencyConfig(currency: 'btc'), isNull);
      await Future<void>.delayed(Duration.zero);

      expect(loader.calls.single, const _Call(null, true));
      expect(repo.getCurrencyConfig(currency: 'btc')?.id, 1);
    });

    test('getSpotCoinList 按 id 取币，包含隐藏币种', () async {
      final loader = _FakeLoader([
        _response(version: 'v1', currencies: [
          _coin(1, 'BTC'),
          _coin(2, 'HID', isListing: 0),
        ]),
      ]);
      final repo = build(loader);
      await repo.updateCurrencyConfig();

      expect(repo.getSpotCoinList([2, 99]).map((e) => e.currency), ['HID']);
      expect(repo.getSpotCoinList(null), hasLength(2));
    });

    test('本地缓存可用时 Sync 方法不发请求', () async {
      final loader = _FakeLoader([
        _response(version: 'v1', currencies: [_coin(9, 'XRP')]),
      ]);
      final cached = [MSXCurrencyConfig.fromJson(_coin(9, 'XRP'))];
      final repo = build(loader, readCache: () => cached);

      expect((await repo.getCurrencyConfigSync(currency: 'xrp'))?.id, 9);
      expect((await repo.getCurrencyConfigByIdSync(currencyId: 9))?.currency,
          'XRP');
      expect(loader.calls, isEmpty);
    });

    test('getCurrencyConfigSync 无任何缓存时按接口响应解析并写入缓存', () async {
      final loader = _FakeLoader([
        _response(version: 'v1', currencies: [
          _coin(9, 'XRP'),
          _coin(10, 'HID', isListing: 0),
        ]),
      ]);
      final repo = build(loader);

      final config = await repo.getCurrencyConfigSync(currency: 'XRP');

      expect(config?.id, 9);
      expect(loader.calls, [const _Call(null, true)]);
      expect(saved, hasLength(1));
      // 隐藏币种同样可取，且之后命中内存缓存，不再请求
      expect((await repo.getCurrencyConfigSync(currency: 'hid'))?.isListing, 0);
      expect(loader.calls, hasLength(1));
    });

    test('getCurrencyConfigByIdSync 无任何缓存时按接口响应解析并写入缓存', () async {
      final loader = _FakeLoader([
        _response(version: 'v1', currencies: [_coin(9, 'XRP')]),
      ]);
      final repo = build(loader);

      final config = await repo.getCurrencyConfigByIdSync(currencyId: 9);

      expect(config?.currency, 'XRP');
      expect(loader.calls, [const _Call(null, true)]);
      expect(saved, hasLength(1));
      expect((await repo.getCurrencyConfigByIdSync(currencyId: 9))?.id, 9);
      expect(loader.calls, hasLength(1));
    });

    test('Sync 方法拉取成功后记录版本，下次刷新带上该版本', () async {
      final loader = _FakeLoader([
        _response(version: 'v7', currencies: [_coin(9, 'XRP')]),
        _response(version: 'v8', currencies: [_coin(9, 'XRP')]),
      ]);
      final repo = build(loader);

      await repo.getCurrencyConfigSync(currency: 'xrp');
      await repo.updateCurrencyConfig();

      expect(loader.calls.last, const _Call('v7', true));
    });

    test('Sync 方法在接口返回空或无清单时返回 null 且不落盘', () async {
      final emptyRepo = build(_FakeLoader([null]));
      expect(await emptyRepo.getCurrencyConfigSync(currency: 'xrp'), isNull);
      expect(await emptyRepo.getCurrencyConfigByIdSync(currencyId: 9), isNull);

      final noListRepo = build(_FakeLoader([
        {'version': 'v1'},
      ]));
      expect(await noListRepo.getCurrencyConfigSync(currency: 'xrp'), isNull);
      expect(await noListRepo.getCurrencyConfigByIdSync(currencyId: 9), isNull);
      expect(saved, isEmpty);
    });
  });
}
