import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';

void main() {
  test('没有收藏时按默认推荐顺序展示目录里存在的交易对', () {
    final view = resolveRwaFavoriteView<String>(
      favoriteSymbols: const [],
      catalog: const [
        'tsla_usdt',
        'jpm_usdt',
        'AAPL-USDT',
        'nvda_usdt',
        'meta_usdt',
      ],
      symbolOf: (item) => item.replaceAll('-', '_').toLowerCase(),
      sortType: MSXQuotaSortTypeEnum.none,
      sort: (items, _) => items,
      recommendSymbols: MSXConstants.defaultRwaCoinList,
    );

    expect(view.isOptionalEmpty, isTrue);
    expect(view.items, ['AAPL-USDT', 'meta_usdt', 'nvda_usdt', 'tsla_usdt']);
  });

  test('目录缺少部分推荐交易对时跳过，不补其他币对', () {
    final view = resolveRwaFavoriteView<String>(
      favoriteSymbols: const [],
      catalog: const ['amzn_usdt', 'btc_usdt'],
      symbolOf: (item) => item,
      sortType: MSXQuotaSortTypeEnum.none,
      sort: (items, _) => items,
      recommendSymbols: MSXConstants.defaultRwaCoinList,
    );

    expect(view.items, ['amzn_usdt']);
  });

  test('已有收藏时按收藏顺序展示，不使用推荐名单', () {
    final view = resolveRwaFavoriteView<String>(
      favoriteSymbols: const ['tsla_usdt', 'aapl_usdt'],
      catalog: const ['aapl_usdt', 'tsla_usdt', 'nvda_usdt'],
      symbolOf: (item) => item,
      sortType: MSXQuotaSortTypeEnum.none,
      sort: (items, _) => items,
      recommendSymbols: MSXConstants.defaultRwaCoinList,
    );

    expect(view.isOptionalEmpty, isFalse);
    expect(view.items, ['tsla_usdt', 'aapl_usdt']);
  });

  test('未传推荐名单时，空收藏仍展示整个目录', () {
    final view = resolveRwaFavoriteView<String>(
      favoriteSymbols: const [],
      catalog: const ['jpm_usdt', 'msft_usdt'],
      symbolOf: (item) => item,
      sortType: MSXQuotaSortTypeEnum.none,
      sort: (items, _) => items,
    );

    expect(view.isOptionalEmpty, isTrue);
    expect(view.items, ['jpm_usdt', 'msft_usdt']);
  });
}
