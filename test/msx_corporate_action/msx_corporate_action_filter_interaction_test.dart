import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsData;
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_page.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_filter_sheet.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_tabs.dart';
import 'msx_corporate_action_fake_repository.dart';

/// 用一个按钮弹出筛选弹层并记录返回值，便于验证确认 / 关闭 / 遮罩的返回结果。
class _Host extends StatefulWidget {
  const _Host({required this.initial, required this.onResult});

  final MSXCorporateActionFilter initial;
  final ValueChanged<MSXCorporateActionFilter?> onResult;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          key: const Key('host_open'),
          onPressed: () async {
            final result = await showMSXCorporateActionFilterSheet(
              context,
              initial: widget.initial,
            );
            widget.onResult(result);
          },
          child: const Text('open'),
        ),
      ),
    );
  }
}

void main() {
  setUp(() async {
    isolateCompanyLogoDirectory(addTearDown);
    await Lokalise.initMock();
  });

  Widget app(Widget home, {Locale locale = const Locale('zh', 'CN')}) {
    return MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: home,
      ),
    );
  }

  void canvas(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  const eventKey = MSXCorporateActionFilterSheet.eventKey;
  const timeKey = MSXCorporateActionFilterSheet.timeKey;

  Finder badge(Key key) => find.descendant(
        of: find.byKey(key),
        matching: find.byWidgetPredicate((w) =>
            w is CustomPaint &&
            w.painter.runtimeType.toString() == 'MSXSelectorCheckPainter'),
      );

  /// 当前被选中（带角标）的芯片 key 列表
  List<Key> selectedKeys(WidgetTester tester) {
    final all = <Key>[
      for (final v in MSXCorporateActionEventFilter.values) eventKey(v),
      for (final v in MSXCorporateActionTimeFilter.values) timeKey(v),
    ];
    return all.where((k) => badge(k).evaluate().isNotEmpty).toList();
  }

  Future<void> openFromHost(
    WidgetTester tester, {
    MSXCorporateActionFilter initial = const MSXCorporateActionFilter(),
    required ValueChanged<MSXCorporateActionFilter?> onResult,
  }) async {
    canvas(tester);
    await tester.pumpWidget(app(_Host(initial: initial, onResult: onResult)));
    // 本地化代理异步加载，先等页面稳定再点击
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('host_open')));
    await tester.pumpAndSettle();
  }

  group('选择行为', () {
    testWidgets('默认两组都选中「全部」', (tester) async {
      await openFromHost(tester, onResult: (_) {});
      expect(selectedKeys(tester), [
        eventKey(MSXCorporateActionEventFilter.all),
        timeKey(MSXCorporateActionTimeFilter.all),
      ]);
    });

    testWidgets('每组单选，两个分组互不影响', (tester) async {
      await openFromHost(tester, onResult: (_) {});
      await tester
          .tap(find.byKey(eventKey(MSXCorporateActionEventFilter.split)));
      await tester.pump();
      expect(selectedKeys(tester), [
        eventKey(MSXCorporateActionEventFilter.split),
        timeKey(MSXCorporateActionTimeFilter.all),
      ]);
      await tester
          .tap(find.byKey(timeKey(MSXCorporateActionTimeFilter.last30Days)));
      await tester.pump();
      expect(selectedKeys(tester), [
        eventKey(MSXCorporateActionEventFilter.split),
        timeKey(MSXCorporateActionTimeFilter.last30Days),
      ]);
      // 同组换选：原选中项取消
      await tester
          .tap(find.byKey(eventKey(MSXCorporateActionEventFilter.dividend)));
      await tester.pump();
      expect(selectedKeys(tester), [
        eventKey(MSXCorporateActionEventFilter.dividend),
        timeKey(MSXCorporateActionTimeFilter.last30Days),
      ]);
    });

    testWidgets('按传入的初始条件回显', (tester) async {
      await openFromHost(
        tester,
        initial: const MSXCorporateActionFilter(
          event: MSXCorporateActionEventFilter.reverseSplit,
          time: MSXCorporateActionTimeFilter.last90Days,
        ),
        onResult: (_) {},
      );
      expect(selectedKeys(tester), [
        eventKey(MSXCorporateActionEventFilter.reverseSplit),
        timeKey(MSXCorporateActionTimeFilter.last90Days),
      ]);
    });

    testWidgets('重置：两组恢复为「全部」，弹层不关闭、不返回结果', (tester) async {
      MSXCorporateActionFilter? result;
      var called = false;
      await openFromHost(
        tester,
        initial: const MSXCorporateActionFilter(
          event: MSXCorporateActionEventFilter.split,
          time: MSXCorporateActionTimeFilter.last7Days,
        ),
        onResult: (r) {
          called = true;
          result = r;
        },
      );
      await tester.tap(find.byKey(MSXCorporateActionFilterSheet.resetKey));
      await tester.pumpAndSettle();
      expect(find.byType(MSXCorporateActionFilterSheet), findsOneWidget);
      expect(called, isFalse);
      expect(selectedKeys(tester), [
        eventKey(MSXCorporateActionEventFilter.all),
        timeKey(MSXCorporateActionTimeFilter.all),
      ]);
      // 重置后再确认，返回的才是「全部/全部」
      await tester.tap(find.byKey(MSXCorporateActionFilterSheet.confirmKey));
      await tester.pumpAndSettle();
      expect(result, const MSXCorporateActionFilter());
      expect(result!.isActive, isFalse);
    });
  });

  group('矮屏幕与无障碍', () {
    /// 与 [openFromHost] 相同，但视口高度只有 320，模拟小屏或横屏。
    Future<void> openOnShortViewport(
      WidgetTester tester, {
      required ValueChanged<MSXCorporateActionFilter?> onResult,
    }) async {
      tester.view.physicalSize = const Size(390, 320);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(_Host(
        initial: const MSXCorporateActionFilter(),
        onResult: onResult,
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('host_open')));
      await tester.pumpAndSettle();
    }

    testWidgets('320 高度下内容不溢出，且可以滚动到确认按钮并点击', (tester) async {
      MSXCorporateActionFilter? result;
      await openOnShortViewport(tester, onResult: (r) => result = r);

      // 内容不能溢出视口，否则会出现 RenderFlex overflow 异常
      expect(tester.takeException(), isNull);

      // 弹层整体不能比视口高
      final sheetSize =
          tester.getSize(find.byType(MSXCorporateActionFilterSheet));
      expect(sheetSize.height, lessThanOrEqualTo(320));

      // 内容在 320 高度下放不下，必须有可滚动的剩余空间，最后一组芯片才够得着；
      // 如果只是把按钮固定而内容不能滚，最后一组选项就永远点不到。
      final scrollable = find.descendant(
        of: find.byType(MSXCorporateActionFilterSheet),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scrollable).position;
      expect(position.maxScrollExtent, greaterThan(0), reason: '矮屏下筛选内容应当可滚动');

      // 内容放不下的部分必须真的能被手指拖出来：向上拖动后滚动偏移要增加。
      // 只设置了可滚动区域却禁用滚动（或内容被裁掉）时，这一步会失败。
      expect(position.pixels, 0);
      await tester.drag(
        find.byKey(eventKey(MSXCorporateActionEventFilter.all)),
        const Offset(0, -60),
      );
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(0), reason: '手指拖动后筛选内容应当滚动');
      // 滚到底之后，最后一组的最后一个选项仍然可点并被选中
      final lastTime =
          find.byKey(timeKey(MSXCorporateActionTimeFilter.last90Days));
      expect(tester.getRect(lastTime).bottom, lessThanOrEqualTo(320));
      await tester.tap(lastTime);
      await tester.pump();
      expect(selectedKeys(tester),
          contains(timeKey(MSXCorporateActionTimeFilter.last90Days)));
      await tester.drag(
        find.byKey(eventKey(MSXCorporateActionEventFilter.all)),
        const Offset(0, 80),
      );
      await tester.pumpAndSettle();

      // 再选一个事件条件，再滚到确认按钮并点击，返回值要带上这两个选择
      await tester.ensureVisible(
          find.byKey(eventKey(MSXCorporateActionEventFilter.dividend)));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(eventKey(MSXCorporateActionEventFilter.dividend)));
      await tester.pump();

      final confirm = find.byKey(MSXCorporateActionFilterSheet.confirmKey);
      await tester.ensureVisible(confirm);
      await tester.pumpAndSettle();
      // 确认按钮必须落在视口内，才算真的"可达"
      final confirmRect = tester.getRect(confirm);
      expect(confirmRect.bottom, lessThanOrEqualTo(320));
      expect(confirmRect.top, greaterThanOrEqualTo(0));

      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.byType(MSXCorporateActionFilterSheet), findsNothing);
      expect(
        result,
        const MSXCorporateActionFilter(
          event: MSXCorporateActionEventFilter.dividend,
          time: MSXCorporateActionTimeFilter.last90Days,
        ),
      );
    });

    testWidgets('高屏幕布局保持不变：内容不滚动，弹层高度等于内容高度', (tester) async {
      await openFromHost(tester, onResult: (_) {});
      // 844 高度下全部内容放得下，弹层高度应小于视口，没有可滚动的剩余内容
      final sheetSize =
          tester.getSize(find.byType(MSXCorporateActionFilterSheet));
      expect(sheetSize.height, lessThan(500));
      final scrollable = find.descendant(
        of: find.byType(MSXCorporateActionFilterSheet),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scrollable).position;
      expect(position.maxScrollExtent, 0);
    });

    testWidgets('芯片向无障碍服务暴露选中状态与互斥分组，点选后随之更新', (tester) async {
      final handle = tester.ensureSemantics();
      await openFromHost(tester, onResult: (_) {});

      SemanticsData data(Key key) =>
          tester.getSemantics(find.byKey(key)).getSemanticsData();

      final all = eventKey(MSXCorporateActionEventFilter.all);
      final split = eventKey(MSXCorporateActionEventFilter.split);
      // 默认：「全部」选中，「拆股」未选中；两者都是可选中的互斥分组成员
      expect(data(all).flagsCollection.isSelected, Tristate.isTrue);
      expect(data(split).flagsCollection.isSelected, Tristate.isFalse);
      expect(data(all).flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      expect(data(split).flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      // 本地化标签保留
      expect(data(split).label, '拆股');

      await tester.tap(find.byKey(split));
      await tester.pump();
      expect(data(split).flagsCollection.isSelected, Tristate.isTrue);
      expect(data(all).flagsCollection.isSelected, Tristate.isFalse);

      // 时间范围分组同样暴露
      final last7 = timeKey(MSXCorporateActionTimeFilter.last7Days);
      expect(data(last7).flagsCollection.isSelected, Tristate.isFalse);
      await tester.tap(find.byKey(last7));
      await tester.pump();
      expect(data(last7).flagsCollection.isSelected, Tristate.isTrue);
      handle.dispose();
    });
  });

  group('返回结果', () {
    testWidgets('确认：返回当前选择并关闭弹层', (tester) async {
      MSXCorporateActionFilter? result;
      await openFromHost(tester, onResult: (r) => result = r);
      await tester
          .tap(find.byKey(eventKey(MSXCorporateActionEventFilter.dividend)));
      await tester
          .tap(find.byKey(timeKey(MSXCorporateActionTimeFilter.last7Days)));
      await tester.pump();
      await tester.tap(find.byKey(MSXCorporateActionFilterSheet.confirmKey));
      await tester.pumpAndSettle();
      expect(find.byType(MSXCorporateActionFilterSheet), findsNothing);
      expect(
        result,
        const MSXCorporateActionFilter(
          event: MSXCorporateActionEventFilter.dividend,
          time: MSXCorporateActionTimeFilter.last7Days,
        ),
      );
      expect(result!.isActive, isTrue);
    });

    testWidgets('关闭按钮：放弃修改，返回 null', (tester) async {
      var called = false;
      MSXCorporateActionFilter? result = const MSXCorporateActionFilter();
      await openFromHost(tester, onResult: (r) {
        called = true;
        result = r;
      });
      await tester
          .tap(find.byKey(eventKey(MSXCorporateActionEventFilter.split)));
      await tester.pump();
      await tester.tap(find.byKey(MSXCorporateActionFilterSheet.closeKey));
      await tester.pumpAndSettle();
      expect(find.byType(MSXCorporateActionFilterSheet), findsNothing);
      expect(called, isTrue);
      expect(result, isNull);
    });

    testWidgets('点击遮罩：放弃修改，返回 null', (tester) async {
      var called = false;
      MSXCorporateActionFilter? result = const MSXCorporateActionFilter();
      await openFromHost(tester, onResult: (r) {
        called = true;
        result = r;
      });
      await tester.tapAt(const Offset(195, 100));
      await tester.pumpAndSettle();
      expect(find.byType(MSXCorporateActionFilterSheet), findsNothing);
      expect(called, isTrue);
      expect(result, isNull);
    });
  });

  group('接入公司行动主页', () {
    Future<void> mountPage(WidgetTester tester) async {
      canvas(tester);
      await tester.pumpWidget(app(MSXCorporateActionPage(
          repository: MSXCorporateActionFakeRepository())));
      await tester.pumpAndSettle();
    }

    Future<void> tapFilterIcon(WidgetTester tester) async {
      await tester.tap(find.byKey(MSXTabs.suffixKey));
      await tester.pumpAndSettle();
    }

    testWidgets('点击右上角筛选图标弹出筛选弹层', (tester) async {
      await mountPage(tester);
      expect(find.byType(MSXCorporateActionFilterSheet), findsNothing);
      await tapFilterIcon(tester);
      expect(find.byType(MSXCorporateActionFilterSheet), findsOneWidget);
      expect(find.text('筛选'), findsOneWidget);
    });

    testWidgets('确认后保存条件，再次打开时回显；关闭则不改变已保存的条件', (tester) async {
      await mountPage(tester);
      await tapFilterIcon(tester);
      await tester
          .tap(find.byKey(eventKey(MSXCorporateActionEventFilter.split)));
      await tester
          .tap(find.byKey(timeKey(MSXCorporateActionTimeFilter.last30Days)));
      await tester.pump();
      await tester.tap(find.byKey(MSXCorporateActionFilterSheet.confirmKey));
      await tester.pumpAndSettle();

      // 再次打开：回显上次确认的条件
      await tapFilterIcon(tester);
      expect(selectedKeys(tester), [
        eventKey(MSXCorporateActionEventFilter.split),
        timeKey(MSXCorporateActionTimeFilter.last30Days),
      ]);
      // 修改但点关闭：已保存的条件不变
      await tester
          .tap(find.byKey(eventKey(MSXCorporateActionEventFilter.dividend)));
      await tester.pump();
      await tester.tap(find.byKey(MSXCorporateActionFilterSheet.closeKey));
      await tester.pumpAndSettle();
      await tapFilterIcon(tester);
      expect(selectedKeys(tester), [
        eventKey(MSXCorporateActionEventFilter.split),
        timeKey(MSXCorporateActionTimeFilter.last30Days),
      ]);
    });

    testWidgets('切换到「已结束」后筛选条件仍保留，弹层可再次打开', (tester) async {
      await mountPage(tester);
      await tapFilterIcon(tester);
      await tester
          .tap(find.byKey(eventKey(MSXCorporateActionEventFilter.dividend)));
      await tester.pump();
      await tester.tap(find.byKey(MSXCorporateActionFilterSheet.confirmKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('已结束'));
      await tester.pumpAndSettle();
      await tapFilterIcon(tester);
      expect(find.byType(MSXCorporateActionFilterSheet), findsOneWidget);
      expect(selectedKeys(tester).first,
          eventKey(MSXCorporateActionEventFilter.dividend));
    });

    testWidgets('快速连点筛选图标只弹出一个弹层', (tester) async {
      await mountPage(tester);
      await tester.tap(find.byKey(MSXTabs.suffixKey));
      await tester.tap(find.byKey(MSXTabs.suffixKey), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(MSXCorporateActionFilterSheet), findsOneWidget);
    });
  });

  group('多语言', () {
    testWidgets('英文：标题、分组、选项与按钮', (tester) async {
      canvas(tester);
      await tester.pumpWidget(app(
        const Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: MSXCorporateActionFilterSheet(
                initial: MSXCorporateActionFilter()),
          ),
        ),
        locale: const Locale('en'),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Filter'), findsOneWidget);
      expect(find.text('Event type'), findsOneWidget);
      expect(find.text('Time range'), findsOneWidget);
      expect(find.text('Split'), findsOneWidget);
      expect(find.text('Reverse split'), findsOneWidget);
      expect(find.text('Dividend'), findsOneWidget);
      expect(find.text('Last 7D'), findsOneWidget);
      expect(find.text('Reset'), findsOneWidget);
      expect(find.text('Confirm'), findsOneWidget);
    });

    testWidgets('所有支持语言：文案非空、同组选项互不重复、不溢出', (tester) async {
      for (final locale in Lt.supportedLocales) {
        await tester.pumpWidget(const SizedBox());
        canvas(tester);
        await tester.pumpWidget(app(
          const Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: MSXCorporateActionFilterSheet(
                  initial: MSXCorporateActionFilter()),
            ),
          ),
          locale: locale,
        ));
        await tester.pumpAndSettle();
        String textOf(Key key) => tester
            .widget<Text>(find.descendant(
                of: find.byKey(key), matching: find.byType(Text)))
            .data!;
        final events = [
          for (final v in MSXCorporateActionEventFilter.values)
            textOf(eventKey(v)),
        ];
        final times = [
          for (final v in MSXCorporateActionTimeFilter.values)
            textOf(timeKey(v)),
        ];
        for (final text in [...events, ...times]) {
          expect(text, isNotEmpty, reason: '$locale');
          expect(text.contains('{'), isFalse, reason: '$locale $text');
        }
        expect(events.toSet().length, events.length, reason: '$locale $events');
        expect(times.toSet().length, times.length, reason: '$locale $times');
        expect(tester.takeException(), isNull, reason: '$locale');
      }
    });
  });
}
