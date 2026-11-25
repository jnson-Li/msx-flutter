import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_mode_selection_dialog.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_bar.dart';

// 仅替换会初始化缓存/客服/网络的 State；保留正式导航的 preferredSize 和安全区布局。
class _OfflineHomeNavigation extends MSXHomeNavigationBar {
  const _OfflineHomeNavigation()
      : super(currentModeType: MSXHomeModeSelectionType.exchange);

  @override
  State<MSXHomeNavigationBar> createState() => _OfflineHomeNavigationState();
}

class _OfflineHomeNavigationState extends State<MSXHomeNavigationBar> {
  @override
  Widget build(BuildContext context) => const Column(children: [
        MSXHomeNavigationLayout(
          height: 44,
          children: [SizedBox(width: 44, height: 44)],
        ),
      ]);
}

void main() {
  test('首页Scaffold直接使用正式导航，不能冻结preferredSize高度', () {
    // 防止生命周期测试使用正确宿主、实际首页却再次接入固定高度包装层。
    final source =
        File('lib/msx_home/msx_new/msx_home_view.dart').readAsStringSync();
    expect(source, contains('appBar: MSXHomeNavigationBar('));
    expect(source, isNot(contains('appBar: PreferredSize(')));
  });

  testWidgets('同一首页导航反复折叠展开时正文高度同步且无16像素溢出', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(466, 840);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        appBar: _OfflineHomeNavigation(),
        body: SizedBox.expand(key: ValueKey('home-body')),
      ),
    ));
    await tester.pumpAndSettle();
    final navState = tester.state(find.byType(_OfflineHomeNavigation));
    for (final size in [
      const Size(1100, 700),
      const Size(466, 840),
      const Size(1100, 700),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byKey(const ValueKey('home-body'))).dy,
          size.width >= 840 ? 60 : 44);
      expect(
          identical(
              tester.state(find.byType(_OfflineHomeNavigation)), navState),
          isTrue);
      expect(tester.takeException(), isNull);
    }
  });
}
