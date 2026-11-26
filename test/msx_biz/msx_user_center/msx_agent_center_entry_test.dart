import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_user_center/msx_personal_center_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_center_config.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_routers_host.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  group('代理商中心入口测试', () {
    test('各环境返回当前配置的代理商 H5 联调地址', () {
      const expected = {
        MSXEnv.develop: 'https://xcard-dev.msxzcun.click/agent-h5/',
        MSXEnv.test: 'https://xcard-qa.msxzcun.click/agent-h5/',
        MSXEnv.pre: 'https://xcard-stg.msxzcun.click/agent-h5/',
        MSXEnv.prd: 'https://xcard.msxzcun.click/agent-h5/',
      };
      for (final env in MSXEnv.values) {
        expect(MSXAgentCenterConfig.h5BaseUrl(env), expected[env],
            reason: env.name);
      }
    });

    test('入口图片资源路径配置正确', () {
      expect(
        ImagesPersonalCenterAsset.assetSvgEntryXcardBackend,
        'assets/images/personal_center/entry_xcard_backend.svg',
      );
    });

    testWidgets('MSXUserCenterRowType.xcard_agentCenter 界面渲染文案与图标路径正确',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MSXAppTheme(
            theme: MSXAppThemeData.light(),
            child: MaterialApp(
              locale: const Locale('zh', 'CN'),
              localizationsDelegates: Lt.localizationsDelegates,
              supportedLocales: Lt.supportedLocales,
              home: Scaffold(
                body: Builder(
                  builder: (context) {
                    return Text(
                      MSXUserCenterRowType.xcard_agentCenter.getTitle(context),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Xcard后台'), findsOneWidget);
      final context = tester.element(find.byType(Scaffold));
      expect(
        MSXUserCenterRowType.xcard_agentCenter.getIconPath(context),
        'assets/images/personal_center/entry_xcard_backend.svg',
      );
    });

    test('全语系 ARB 多语言资源映射验证', () async {
      final localesExpected = {
        const Locale('zh', 'CN'): '代理商中心',
        const Locale('zh', 'TW'): '代理商中心',
        const Locale('en'): 'Agent Center',
        const Locale('ko'): '에이전트 센터',
        const Locale('es'): 'Centro de agentes',
        const Locale('id'): 'Pusat Agen',
        const Locale('th'): 'ศูนย์ตัวแทน',
        const Locale('ms'): 'Pusat Ejen',
        const Locale('tr'): 'Acente Merkezi',
        const Locale('vi'): 'Trung tâm đại lý',
        const Locale('ja'): '代理店センター',
      };

      for (final entry in localesExpected.entries) {
        final localized = await Lt.delegate.load(entry.key);
        expect(
          localized.user_center_xcard_agent_center,
          entry.value,
          reason: 'Locale ${entry.key.languageCode} 应正确返回代理商中心多语言文案',
        );
      }
    });

    test('MSXPersonalCenterPageState supportList 包含代理商中心入口', () {
      final state = MSXPersonalCenterPageState();
      expect(
        state.supportList.contains(MSXUserCenterRowType.xcard_agentCenter),
        isTrue,
        reason: 'supportList 必须包含 xcard_agentCenter',
      );
    });

    test('个人中心三组入口顺序：常用功能、交易功能、更多服务', () {
      final state = MSXPersonalCenterPageState();
      expect(state.generalList, [
        MSXUserCenterRowType.coin_deposit,
        MSXUserCenterRowType.coin_withdraw,
        MSXUserCenterRowType.news_point,
        MSXUserCenterRowType.xcardApplication,
      ]);
      expect(state.tradingList, [
        MSXUserCenterRowType.rwa_spot,
        MSXUserCenterRowType.rwa_futures,
        MSXUserCenterRowType.spot_trade,
        MSXUserCenterRowType.future_trade,
        MSXUserCenterRowType.celebrity_holdings,
        MSXUserCenterRowType.pre_ipo,
      ]);
      expect(state.supportList, [
        MSXUserCenterRowType.help_center,
        MSXUserCenterRowType.msx_privileges,
        MSXUserCenterRowType.jc_partner,
        MSXUserCenterRowType.xcard_agentCenter,
        MSXUserCenterRowType.safe_center,
        MSXUserCenterRowType.share_app,
        MSXUserCenterRowType.ai_quant,
        MSXUserCenterRowType.coupon_center,
        MSXUserCenterRowType.company_action,
      ]);
    });

    test('免登中转页地址经 WebView 占位符处理后保持不变', () {
      final url = MSXAgentCenterConfig.buildSsoEntryUrl(
        baseUrl: 'https://x.xcard-global.com/agent-h5/',
        ticket: '0123456789abcdef0123456789abcdef',
        redirect: '/pages/index/index',
      );
      expect(handleWebViewUrl(url), url);
    });
  });
}
