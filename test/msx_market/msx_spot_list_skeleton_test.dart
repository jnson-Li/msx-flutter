import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_list_skeletion.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  final theme = MSXAppThemeData.dark();

  Widget host(Widget child) {
    return MSXAppTheme(
      theme: theme,
      child: MaterialApp(home: Scaffold(body: child)),
    );
  }

  Color? itemColor(WidgetTester tester) {
    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(MSX_JuSpotListSkeletonItem).first,
            matching: find.byType(Container),
          )
          .first,
    );
    return container.color;
  }

  testWidgets('弹层列表骨架铺在浮层底色上，页面骨架铺在页面底色上', (tester) async {
    await tester.pumpWidget(host(const MSXSpotListSkeleton(
      itemCount: 1,
      showTabHeader: false,
      isPopup: true,
    )));
    await tester.pump();
    expect(itemColor(tester), theme.colors.layerModel);

    await tester.pumpWidget(host(const MSXSpotListSkeleton(
      itemCount: 1,
      showTabHeader: false,
    )));
    await tester.pump();
    expect(itemColor(tester), theme.colors.bgFirst);
  });

  testWidgets('列表区域比表头矮时不把骨架撑出底部', (tester) async {
    await tester.pumpWidget(host(const SizedBox(
      width: 402,
      height: 8,
      child: MSXSpotListSkeleton(itemCount: 1),
    )));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(MSX_JuSpotTabHeaderSkeleton), findsNothing);

    await tester.pumpWidget(host(const SizedBox(
      width: 402,
      height: 400,
      child: MSXSpotListSkeleton(itemCount: 1),
    )));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(MSX_JuSpotTabHeaderSkeleton), findsOneWidget);
  });
}
