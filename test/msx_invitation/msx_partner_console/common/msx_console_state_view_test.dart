import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_state_view.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

import '../msx_console_test_app.dart';

void main() {
  testWidgets('加载中展示 Logo loading，不使用蓝色转圈', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleFrames(
      tester,
      const Scaffold(
        body: MSXConsoleStateView(status: MSXConsoleLoadStatus.loading),
      ),
    );

    expect(find.byKey(MSXConsoleStateView.loadingKey), findsOneWidget);
    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
