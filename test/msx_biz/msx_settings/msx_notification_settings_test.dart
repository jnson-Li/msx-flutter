import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_settings/msx_model/msx_settings_model.dart';
import 'package:msx/msx_biz/msx_settings/msx_notification_settings/msx_notification_settings.dart';
import 'package:msx/msx_biz/msx_settings/msx_settings_repository.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

class _FakeSettingsRepository extends MSXSettingsRepository {
  @override
  Future<List<MSXUserNoticeConfig>?> getUserNoticeConfigList() async => [];
}

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('通知设置页不展示已废弃的通知语言入口并保留设计稿四项设置', (tester) async {
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          navigatorObservers: [defaultLifecycleObserver],
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXNotificationsSettingsPage(
            repository: _FakeSettingsRepository(),
            permissionLoader: () async => true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final l10n =
        Lt.of(tester.element(find.byType(MSXNotificationsSettingsPage)));
    expect(find.text(l10n.settings_notification_language), findsNothing);
    expect(find.text(l10n.marketing_email), findsOneWidget);
    expect(find.text(l10n.device_permissions), findsOneWidget);
    expect(find.text(l10n.system_messages), findsOneWidget);
    expect(find.text(l10n.operational_messages), findsOneWidget);
  });
}
