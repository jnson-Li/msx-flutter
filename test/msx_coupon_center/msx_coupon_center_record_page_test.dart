import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_record_page.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_record_list_widgets.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

class _RecordRequest {
  _RecordRequest(this.page, this.startAt, this.endAt);

  final int page;
  final int startAt;
  final int endAt;
  final response = Completer<MSXCouponPageResult?>();

  void complete(List<MSXCouponModel> list, {bool hasMore = false}) {
    response.complete(MSXCouponPageResult(list: list, hasMore: hasMore));
  }
}

class _RecordRepository extends MSXCouponCenterRepository {
  final requests = <_RecordRequest>[];

  @override
  Future<MSXCouponPageResult?> getCouponRecords({
    int couponType = 0,
    int status = 0,
    required int startAt,
    required int endAt,
    int pageIndex = 0,
    int pageSize = 10,
  }) {
    final request = _RecordRequest(pageIndex, startAt, endAt);
    requests.add(request);
    return request.response.future;
  }
}

const _first = MSXCouponModel(recordId: 'first', rewardId: 'same-reward');
const _next = MSXCouponModel(recordId: 'next', rewardId: 'same-reward');
const _newRange = MSXCouponModel(recordId: 'new-range');

void main() {
  setUp(() async => Lokalise.initMock());

  Future<_RecordRepository> openPage(WidgetTester tester) async {
    final repository = _RecordRepository();
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXCouponCenterRecordPage(repository: repository),
        ),
      ),
    );
    await tester.pump();
    repository.requests.single.complete([_first], hasMore: true);
    await tester.pumpAndSettle();
    return repository;
  }

  SmartRefresher refresher(WidgetTester tester) =>
      tester.widget(find.byType(SmartRefresher));

  Iterable<String?> visibleIds(WidgetTester tester) => tester
      .widgetList<MSXCouponRecordListItem>(
        find.byType(MSXCouponRecordListItem),
      )
      .map((row) => row.item.recordId);

  testWidgets('切换日期从第 0 页加载，丢弃旧日期迟到的分页', (tester) async {
    final repository = await openPage(tester);
    final original = repository.requests.single;
    refresher(tester).onLoading!();
    final pending = repository.requests.last;
    expect(pending.page, 1);

    final context = tester.element(find.byType(MSXCouponCenterRecordPage));
    final l10n = Lt.of(context);
    await tester.tap(find.byKey(const ValueKey('coupon-record-date-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.last_30_days));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.confirm));
    await tester.pump();

    final changed = repository.requests.last;
    final end = DateTime.fromMillisecondsSinceEpoch(original.endAt);
    expect(changed.page, 0);
    expect(changed.endAt, original.endAt);
    expect(
      changed.startAt,
      DateTime(end.year, end.month, end.day - 29).millisecondsSinceEpoch,
    );
    changed.complete([_newRange]);
    await tester.pumpAndSettle();
    pending.complete([_next], hasMore: true);
    await tester.pumpAndSettle();

    expect(visibleIds(tester), ['new-range']);
    expect(refresher(tester).onLoading, isNull);
  });

  testWidgets('跨页按领取记录 ID 去重，保留同一奖励的不同领取记录', (tester) async {
    final repository = await openPage(tester);
    refresher(tester).onLoading!();
    repository.requests.last.complete([_first, _next, _next]);
    await tester.pumpAndSettle();

    expect(repository.requests.map((request) => request.page), [0, 1]);
    expect(visibleIds(tester), ['first', 'next']);
    expect(refresher(tester).onLoading, isNull);
  });

  testWidgets('分页失败保留已显示的记录，重试仍请求同一页', (tester) async {
    final repository = await openPage(tester);
    refresher(tester).onLoading!();
    repository.requests.last.response.completeError(StateError('offline'));
    await tester.pumpAndSettle();

    expect(visibleIds(tester), ['first']);
    expect(refresher(tester).controller.footerStatus, LoadStatus.failed);

    refresher(tester).onLoading!();
    repository.requests.last.complete([_next]);
    await tester.pumpAndSettle();

    expect(repository.requests.map((request) => request.page), [0, 1, 1]);
    expect(visibleIds(tester), ['first', 'next']);
    expect(refresher(tester).onLoading, isNull);
  });
}
