import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';

import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  testWidgets('筛选行宽度够时按文案撑开，超出时先压缩更长的胶囊', (tester) async {
    const shortKey = Key('short_chip');
    const longKey = Key('long_chip');
    const longLabel = '发布时间发布时间发布时间';

    Future<void> pumpRow(double width, {bool trailing = false}) {
      return tester.pumpWidget(
        earningsTestHost(
          Center(
            child: SizedBox(
              width: width,
              child: MSXQuotaEarningsFilterRow(
                trailing: trailing
                    ? MSXQuotaEarningsClearButton(onPressed: () {})
                    : null,
                chips: const [
                  MSXQuotaEarningsFilterChip(
                    key: shortKey,
                    label: 'A',
                    expanded: false,
                    onTap: _noop,
                  ),
                  MSXQuotaEarningsFilterChip(
                    key: longKey,
                    label: longLabel,
                    expanded: false,
                    onTap: _noop,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    await pumpRow(800);
    await tester.pumpAndSettle();
    final context = tester.element(find.byKey(shortKey));
    final shortWidth = MSXQuotaEarningsFilterChip.preferredWidth(context, 'A');
    final longWidth =
        MSXQuotaEarningsFilterChip.preferredWidth(context, longLabel);
    expect(_chipWidth(tester, shortKey), shortWidth);
    expect(_chipWidth(tester, longKey), longWidth);

    const shortage = 40.0;
    await pumpRow(shortWidth + longWidth + 8 + 1 - shortage);
    await tester.pumpAndSettle();
    expect(_chipWidth(tester, shortKey), shortWidth);
    expect(_chipWidth(tester, longKey), longWidth - shortage);

    await pumpRow(0);
    await tester.pump();
    expect(_chipWidth(tester, shortKey), MSXQuotaEarningsFilterChip.minWidth);
    expect(_chipWidth(tester, longKey), MSXQuotaEarningsFilterChip.minWidth);

    await pumpRow(800, trailing: true);
    await tester.pumpAndSettle();
    final clearWidth = MSXQuotaEarningsClearButton.preferredWidth(context);
    expect(_chipWidth(tester, shortKey), shortWidth);
    expect(_chipWidth(tester, longKey), longWidth);
    expect(
      tester.getTopLeft(find.byKey(MSXQuotaEarningsClearButton.buttonKey)).dx,
      greaterThan(tester.getTopRight(find.byKey(longKey)).dx),
    );
    expect(clearWidth, greaterThan(0));
  });

  testWidgets('单个胶囊按内容宽度，空行不占胶囊', (tester) async {
    const onlyKey = Key('only_chip');
    await tester.pumpWidget(
      earningsTestHost(
        const Center(
          child: SizedBox(
            width: 400,
            child: MSXQuotaEarningsFilterRow(
              chips: [
                MSXQuotaEarningsFilterChip(
                  key: onlyKey,
                  label: '范围',
                  expanded: false,
                  onTap: _noop,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byKey(onlyKey));
    expect(
      _chipWidth(tester, onlyKey),
      MSXQuotaEarningsFilterChip.preferredWidth(context, '范围'),
    );

    await tester.pumpWidget(
      earningsTestHost(
        const SizedBox(
          width: 200,
          child: MSXQuotaEarningsFilterRow(chips: []),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MSXQuotaEarningsFilterChip), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('详情筛选隐藏项不参与清除，清除同时重置两项', (tester) async {
    final changes = <String>[];

    Widget bar({
      required bool showScope,
      required bool showRelease,
      MSXQuotaEarningsScope scope = MSXQuotaEarningsScope.all,
      MSXQuotaEarningsRelease release = MSXQuotaEarningsRelease.all,
    }) {
      return earningsTestHost(
        MSXQuotaEarningsFilterBar(
          scope: scope,
          release: release,
          showScope: showScope,
          showRelease: showRelease,
          onChanged: (nextScope, nextRelease) {
            changes.add('${nextScope.name}/${nextRelease.name}');
          },
        ),
      );
    }

    await tester.pumpWidget(bar(showScope: false, showRelease: false));
    await tester.pumpAndSettle();
    expect(find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey), findsNothing);
    expect(
      find.byKey(MSXQuotaEarningsFilterBar.defaultReleaseKey),
      findsNothing,
    );
    expect(tester.getSize(find.byType(MSXQuotaEarningsFilterBar)).height, 0);

    await tester.pumpWidget(
      bar(
        showScope: true,
        showRelease: false,
        release: MSXQuotaEarningsRelease.preMarket,
      ),
    );
    await tester.pumpAndSettle();
    expect(
        find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey), findsOneWidget);
    expect(
        find.byKey(MSXQuotaEarningsFilterBar.defaultReleaseKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);

    await tester.pumpWidget(
      bar(
        showScope: false,
        showRelease: true,
        scope: MSXQuotaEarningsScope.favorite,
        release: MSXQuotaEarningsRelease.preMarket,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsOneWidget);
    await tester.tap(find.byKey(MSXQuotaEarningsClearButton.buttonKey));
    expect(changes, ['all/all']);
  });
}

void _noop() {}

double _chipWidth(WidgetTester tester, Key key) {
  return tester
      .widget<SizedBox>(
        find
            .ancestor(
              of: find.byKey(key),
              matching: find.byType(SizedBox),
            )
            .first,
      )
      .width!;
}
