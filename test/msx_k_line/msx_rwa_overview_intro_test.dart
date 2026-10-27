import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_tabs.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_symbol.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });

  test('listing date keeps a date string and formats timestamps', () {
    expect(msxRwaListingDateText('1980-12-12'), '1980-12-12');
    expect(msxRwaListingDateText(''), isNull);
    expect(msxRwaListingDateText(19801212), '1980-12-12');
    const millis = 915148800000;
    expect(
      msxRwaListingDateText(millis),
      DateFormat('yyyy-MM-dd')
          .format(DateTime.fromMillisecondsSinceEpoch(millis)),
    );
    expect(
      msxRwaListingDateText(915148800),
      DateFormat('yyyy-MM-dd')
          .format(DateTime.fromMillisecondsSinceEpoch(millis)),
    );
  });

  testWidgets('overview intro follows language and toggles four lines',
      (tester) async {
    final previous = MSXAppInfoManager().appInfo;
    addTearDown(() => MSXAppInfoManager().appInfo = previous);
    const introEn = 'English introduction line that stays available for toggle';
    const introZh = '中文简介会在简体和繁体下展示';
    const ext = MSXRwaSpotExtInfo(
      isValid: true,
      introductionZh: introZh,
      introductionEn: introEn,
      listingDate: '1980-12-12',
    );

    Future<void> pump(String? lang) async {
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: lang);
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: const MaterialApp(
          locale: Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSXRwaKlineOverviewPage(
              symbol: 'aapl_usdt',
              ext: ext,
              live: true,
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    await pump('en');
    expect(find.text(introEn), findsOneWidget);
    expect(tester.widget<Text>(find.text(introEn)).maxLines, 4);
    expect(find.text('1980-12-12'), findsOneWidget);

    await tester.tap(find.text(introEn));
    await tester.pump();
    expect(tester.widget<Text>(find.text(introEn)).maxLines, isNull);

    await tester.tap(find.text(introEn));
    await tester.pump();
    expect(tester.widget<Text>(find.text(introEn)).maxLines, 4);

    await pump('zh_TW');
    expect(find.text(introZh), findsOneWidget);
    expect(find.text(introEn), findsNothing);
  });
}
