import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_home/msx_model/msx_top_market_repository_new.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

void main() {
  test('现货批量添加成功后回拉自选', () async {
    final spot = _SpotQuota();
    final repo = _Repo(spot: spot, futures: _FuturesQuota());
    repo.multiAddFavorite(['btc_usdt', 'eth_usdt'], false);
    await _flush();
    expect(spot.symbols, ['btc_usdt', 'eth_usdt']);
    expect(repo.spotReloads, 1);
    expect(repo.futuresReloads, 0);
  });

  test('合约批量添加成功后回拉自选', () async {
    final futures = _FuturesQuota();
    final repo = _Repo(spot: _SpotQuota(), futures: futures);
    repo.multiAddFavorite(['btc_usdt'], true);
    await _flush();
    expect(futures.symbols, ['btc_usdt']);
    expect(futures.marketType, MSXKlineMarketType.uType);
    expect(repo.futuresReloads, 1);
    expect(repo.spotReloads, 0);
  });

  test('批量添加失败时不回拉自选', () async {
    final spot = _SpotQuota()..error = StateError('add failed');
    final repo = _Repo(spot: spot, futures: _FuturesQuota());
    final errors = <Object>[];
    await runZonedGuarded(() async {
      repo.multiAddFavorite(['btc_usdt'], false);
      await _flush();
    }, (error, stackTrace) {
      errors.add(error);
    });
    expect(errors.single, isA<StateError>());
    expect(repo.spotReloads, 0);
    expect(repo.futuresReloads, 0);
  });
}

Future<void> _flush() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

class _SpotQuota extends MSXQuotaRepo {
  List<String>? symbols;
  Object? error;

  @override
  Future<bool> add2SpotOptional(List<String> list) async {
    symbols = list;
    final failure = error;
    if (failure != null) {
      throw failure;
    }
    return true;
  }
}

class _FuturesQuota extends MSXFuturesQuotaRepo {
  List<String>? symbols;
  MSXKlineMarketType? marketType;

  @override
  Future<bool> add2FuturesOptional(
    List<String> list, {
    MSXKlineMarketType marketType = MSXKlineMarketType.uType,
  }) async {
    symbols = list;
    this.marketType = marketType;
    return true;
  }
}

class _Repo extends MSXTopMarketNewRepository {
  _Repo({required MSXQuotaRepo spot, required MSXFuturesQuotaRepo futures})
      : super(quotaRepository: spot, futuresQuotaRepository: futures);

  int spotReloads = 0;
  int futuresReloads = 0;

  @override
  Future<void> getSpotOptionSymbolList() async {
    spotReloads++;
  }

  @override
  Future<void> getFutureOptionSymbolList() async {
    futuresReloads++;
  }
}
