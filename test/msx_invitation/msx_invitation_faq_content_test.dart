import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_invitation/msx_invitation_main.dart';
import 'package:msx/msx_invitation/msx_widget/msx_common_faq_widget.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

Widget _buildTestApp({
  required Locale locale,
  required Widget child,
}) {
  return MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: ProviderScope(
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: child),
      ),
    ),
  );
}

/// 校验单个语言 FAQ 三个步骤文案：包含 20% 且不含 30% 与未替换的占位符
void _expectFaqContains20Percent({
  required String localeName,
  required String step1,
  required String step2,
  required String step3,
}) {
  // 土耳其语等语言百分号前置写作 %20，日文使用全角％，需一并接受
  bool has20(String text) =>
      text.contains('20%') || text.contains('20％') || text.contains('%20');

  for (final entry
      in {'step1': step1, 'step2': step2, 'step3': step3}.entries) {
    expect(has20(entry.value), isTrue,
        reason: '$localeName ${entry.key} 未包含 20% 比例');
    expect(entry.value, isNot(contains('30%')),
        reason: '$localeName ${entry.key} 仍含 30%');
    expect(entry.value, isNot(contains('30％')),
        reason: '$localeName ${entry.key} 仍含 30％');
    expect(entry.value, isNot(contains('%1\$s')),
        reason: '$localeName ${entry.key} 残留未替换占位符');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await Lokalise.initMock();
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = null;
  });

  group('邀请返佣主页 FAQ 多语言 20% 文案校验', () {
    testWidgets('中文环境 FAQ 三个步骤文案均包含 20% 且不含 30% 与占位符', (tester) async {
      late BuildContext capturedContext;

      await tester.pumpWidget(_buildTestApp(
        locale: const Locale('zh', 'CN'),
        child: Builder(
          builder: (context) {
            capturedContext = context;
            return const SizedBox();
          },
        ),
      ));
      await tester.pumpAndSettle();

      final l10n = capturedContext.l10n();
      _expectFaqContains20Percent(
        localeName: 'zh_CN',
        step1: l10n.step1_content,
        step2: l10n.step2_content,
        step3: l10n.step3_content,
      );
    });

    testWidgets('英文环境 FAQ 三个步骤文案均包含 20% 且不含 30% 与占位符', (tester) async {
      late BuildContext capturedContext;

      await tester.pumpWidget(_buildTestApp(
        locale: const Locale('en'),
        child: Builder(
          builder: (context) {
            capturedContext = context;
            return const SizedBox();
          },
        ),
      ));
      await tester.pumpAndSettle();

      final l10n = capturedContext.l10n();
      _expectFaqContains20Percent(
        localeName: 'en',
        step1: l10n.step1_content,
        step2: l10n.step2_content,
        step3: l10n.step3_content,
      );
    });

    testWidgets('繁体中文环境 FAQ 三个步骤文案均包含 20% 且不含 30% 与占位符', (tester) async {
      late BuildContext capturedContext;

      await tester.pumpWidget(_buildTestApp(
        locale: const Locale('zh', 'TW'),
        child: Builder(
          builder: (context) {
            capturedContext = context;
            return const SizedBox();
          },
        ),
      ));
      await tester.pumpAndSettle();

      final l10n = capturedContext.l10n();
      _expectFaqContains20Percent(
        localeName: 'zh_TW',
        step1: l10n.step1_content,
        step2: l10n.step2_content,
        step3: l10n.step3_content,
      );
    });

    testWidgets('其余语言 FAQ 文案均适配 20% 且无残留占位符', (tester) async {
      for (final locale in [
        const Locale('ja'),
        const Locale('ko'),
        const Locale('th'),
        const Locale('vi'),
        const Locale('es'),
        const Locale('id'),
        const Locale('ms'),
        const Locale('tr'),
      ]) {
        late BuildContext capturedContext;

        await tester.pumpWidget(_buildTestApp(
          locale: locale,
          child: Builder(
            builder: (context) {
              capturedContext = context;
              return const SizedBox();
            },
          ),
        ));
        await tester.pumpAndSettle();

        final l10n = capturedContext.l10n();
        _expectFaqContains20Percent(
          localeName: locale.languageCode,
          step1: l10n.step1_content,
          step2: l10n.step2_content,
          step3: l10n.step3_content,
        );
      }
    });

    testWidgets('已登录页面展开 FAQ 项可正确渲染且不展示 30%', (tester) async {
      late BuildContext capturedContext;

      await tester.pumpWidget(_buildTestApp(
        locale: const Locale('zh', 'CN'),
        child: Builder(
          builder: (context) {
            capturedContext = context;
            final faqList = [
              MSXBodyWidgetBean(
                title: context.l10n().step1,
                content: context.l10n().step1_content,
              ),
              MSXBodyWidgetBean(
                title: context.l10n().step2,
                content: context.l10n().step2_content,
              ),
              MSXBodyWidgetBean(
                title: context.l10n().step3,
                content: context.l10n().step3_content,
              ),
            ];
            return MSXInvitationMainFooterSection(
              isLogin: true,
              faqList: faqList,
            );
          },
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.byType(MSXCommonFaqWidget), findsOneWidget);
      expect(find.text(capturedContext.l10n().step1), findsOneWidget);

      // 点击展开第一个 FAQ
      await tester.tap(find.text(capturedContext.l10n().step1));
      await tester.pumpAndSettle();

      expect(find.textContaining('20%'), findsWidgets);
      expect(find.textContaining('30%'), findsNothing);
    });
  });
}
