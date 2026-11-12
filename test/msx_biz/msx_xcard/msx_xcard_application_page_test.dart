import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/msx_supported_locales.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_application_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:url_launcher/url_launcher.dart';

Widget _host(Widget page, {bool dark = false, Locale? locale}) {
  return MSXAppTheme(
    theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
    child: MaterialApp(
      theme: dark ? MSXJCThemeData.dark : MSXJCThemeData.light,
      locale: locale ?? const Locale('en'),
      localizationsDelegates: MSXLocalizations.localizationsDelegates,
      supportedLocales: MSXLocalizations.supported,
      home: page,
    ),
  );
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  testWidgets('each button opens its exact destination outside the app', (
    tester,
  ) async {
    final destinations = <String>[];
    final modes = <LaunchMode>[];
    await tester.pumpWidget(
      _host(
        MSXXCardApplicationPage(
          openLink: (uri, {required mode}) async {
            destinations.add(uri.toString());
            modes.add(mode);
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Apply Now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Now'));
    await tester.tap(find.text('Email us'));
    await tester.tap(find.text('X Card Telegram'));
    await tester.pump();

    expect(destinations, [
      'https://docs.google.com/forms/d/e/'
          '1FAIpQLSfebs3XJUZ0kspDUS3I2SKYAQp2VOVpQwCNmsxK_CK0C18Sxg/viewform',
      'mailto:yuki@msx.com',
      'https://t.me/MSXYUKIXCARD',
    ]);
    expect(modes, List.filled(3, LaunchMode.externalApplication));
  });

  for (final dark in [false, true]) {
    testWidgets('contact actions stay fixed above the safe area, dark=$dark', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      await tester
          .pumpWidget(_host(const MSXXCardApplicationPage(), dark: dark));
      await tester.pumpAndSettle();
      final theme = dark ? 'dark' : 'light';
      final assetName = 'assets/images/xcard/application/${theme}_hero.webp';
      final hero = find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == assetName,
      );
      expect(hero, findsOneWidget);
      await tester.runAsync(() async {
        final data = await rootBundle.load(assetName);
        final buffer = await ui.ImmutableBuffer.fromUint8List(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        final image = await ui.ImageDescriptor.encoded(buffer);
        expect(Size(image.width.toDouble(), image.height.toDouble()),
            const Size(1170, 1128));
        image.dispose();
        buffer.dispose();
      });

      final footer = find.byKey(const Key('xcard_application_footer'));
      final initial = tester.getRect(footer);
      expect(initial.bottom, 600);
      expect(find.text('X Card Telegram').hitTestable(), findsOneWidget);

      final scrollable = find.byType(Scrollable);
      await tester.scrollUntilVisible(
        find.text('Uncapped incentives'),
        350,
        scrollable: scrollable,
      );
      expect(tester.getRect(footer), initial);
      expect(find.text('Apply Now').hitTestable(), findsNothing);
      expect(find.text('Email us').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  final localizedActions = {
    const Locale('en'): ['Apply Now', 'Email us'],
    const Locale('es'): ['Solicitar ahora', 'Enviar correo'],
    const Locale('id'): ['Ajukan sekarang', 'Kirim email'],
    const Locale('ja'): ['今すぐ申し込む', 'メールで問い合わせ'],
    const Locale('ko'): ['지금 신청', '이메일 문의'],
    const Locale('ms'): ['Mohon sekarang', 'Hantar e-mel'],
    const Locale('th'): ['สมัครเลย', 'ติดต่อทางอีเมล'],
    const Locale('tr'): ['Hemen başvur', 'E-posta'],
    const Locale('vi'): ['Đăng ký ngay', 'Gửi email'],
    const Locale('zh', 'CN'): ['立即申请', '联系邮箱'],
    const Locale('zh', 'TW'): ['立即申請', '聯絡電郵'],
  };

  test('provides all X Card copy in every supported app locale', () {
    expect(localizedActions.keys, unorderedEquals(MSXLocalizations.supported));
    Map<String, dynamic> strings(Locale locale) {
      return jsonDecode(File('lib/l10n/intl_$locale.arb').readAsStringSync())
          as Map<String, dynamic>;
    }

    final keys = strings(const Locale('en'))
        .keys
        .where((key) => key.startsWith('xcard_application_'));
    expect(keys, isNotEmpty);
    for (final locale in MSXLocalizations.supported) {
      final translations = strings(locale);
      for (final key in keys) {
        expect(
            translations[key],
            isA<String>().having(
              (value) => value.trim(),
              'non-empty translation',
              isNotEmpty,
            ),
            reason: '$locale: $key');
      }
    }
  });

  for (final locale in localizedActions.entries) {
    testWidgets('uses the app locale for the X Card actions: ${locale.key}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _host(const MSXXCardApplicationPage(), locale: locale.key),
      );
      await tester.pumpAndSettle();

      expect(find.text(locale.value.first), findsOneWidget);
      expect(find.text(locale.value.last).hitTestable(), findsOneWidget);
      expect(find.text('X Card Telegram').hitTestable(), findsOneWidget);
    });
  }

  for (final throws in [false, true]) {
    testWidgets(
        'shows a localized error if the system launch fails, throws=$throws', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          MSXXCardApplicationPage(
            openLink: (uri, {required mode}) async {
              if (throws) throw PlatformException(code: 'no_handler');
              return false;
            },
          ),
          locale: const Locale('zh', 'CN'),
        ),
      );

      await tester.pumpAndSettle();
      await tester.tap(find.text('联系邮箱'));
      await tester.pump();
      expect(find.text('无法打开链接，请检查设备上是否有可用的应用。'), findsOneWidget);
    });
  }
}
