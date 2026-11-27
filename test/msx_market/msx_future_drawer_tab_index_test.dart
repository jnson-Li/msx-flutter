import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_future_drawer_tab_index.dart';

/// 合约弹层打开时的一级 Tab 下标。自选可以排在最前，默认仍停在「全部」。

MSXQuotaItemModel _tab(String? id) => MSXQuotaItemModel(id: id);

void main() {
  test('自选在最前时停在全部，不停在自选', () {
    final tabs = [
      _tab(MSXQuotaItemIdEnum.optional.value),
      _tab(MSXQuotaItemIdEnum.all.value),
      _tab('1'),
    ];

    expect(resolveFutureDrawerInitialTabIndex(tabs: tabs), 1);
  });

  test('全部在第一项或最后一项时返回它的下标', () {
    expect(
      resolveFutureDrawerInitialTabIndex(
        tabs: [
          _tab(MSXQuotaItemIdEnum.all.value),
          _tab('1'),
        ],
      ),
      0,
    );
    expect(
      resolveFutureDrawerInitialTabIndex(
        tabs: [
          _tab(MSXQuotaItemIdEnum.optional.value),
          _tab('1'),
          _tab(MSXQuotaItemIdEnum.all.value),
        ],
      ),
      2,
    );
  });

  test('没有全部时停在第一项，空列表也返回 0', () {
    expect(
      resolveFutureDrawerInitialTabIndex(
        tabs: [
          _tab(MSXQuotaItemIdEnum.optional.value),
          _tab('1'),
        ],
      ),
      0,
    );
    expect(resolveFutureDrawerInitialTabIndex(tabs: const []), 0);
  });

  test('只有 id 完全等于全部时才命中，重复全部取第一个', () {
    expect(
      resolveFutureDrawerInitialTabIndex(
        tabs: [
          _tab('all'),
          _tab(MSXQuotaItemIdEnum.all.value),
        ],
      ),
      1,
    );
    expect(
      resolveFutureDrawerInitialTabIndex(
        tabs: [
          _tab(MSXQuotaItemIdEnum.all.value),
          _tab(MSXQuotaItemIdEnum.all.value),
        ],
      ),
      0,
    );
  });
}
