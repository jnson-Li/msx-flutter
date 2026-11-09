import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_banner_controller.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_ad_banner_view.dart';

/// 记录加载调用及其所处调度阶段的 Controller，避免真实网络请求
class _RecordingBannerController extends MSXHomeBannerController {
  int loadCalls = 0;
  final List<SchedulerPhase> phases = [];

  @override
  Future<void> loadNewsData({bool forceRefresh = false}) async {
    loadCalls++;
    phases.add(SchedulerBinding.instance.schedulerPhase);
  }
}

Widget _host(List<Widget> children) => MaterialApp(
      home: Scaffold(body: Column(children: children)),
    );

void main() {
  late _RecordingBannerController controller;

  setUp(() {
    Get.reset();
    controller = _RecordingBannerController();
    // 以基类类型注册，保证视图通过 Get.find 复用该实例
    Get.put<MSXHomeBannerController>(controller, permanent: true);
  });

  tearDown(() {
    MSXHomeAdBannerView.myController = null;
    Get.reset();
  });

  testWidgets('首次加载在首帧之后执行，而不是 build 阶段', (tester) async {
    await tester.pumpWidget(_host([const MSXHomeAdBannerView()]));
    await tester.pump();

    expect(controller.loadCalls, 1);
    expect(controller.phases.single, isNot(SchedulerPhase.persistentCallbacks));
    expect(tester.takeException(), isNull);
  });

  testWidgets('新旧实例交接时不抛异常且新实例触发加载', (tester) async {
    await tester.pumpWidget(
      _host([const MSXHomeAdBannerView(key: ValueKey('old'))]),
    );
    await tester.pump();

    await tester.pumpWidget(
      _host([const MSXHomeAdBannerView(key: ValueKey('new'))]),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(controller.loadCalls, 2);
  });

  testWidgets('交接后 Controller 仍保持注册且 myController 不变', (tester) async {
    await tester.pumpWidget(
      _host([const MSXHomeAdBannerView(key: ValueKey('old'))]),
    );
    await tester.pump();
    await tester.pumpWidget(
      _host([const MSXHomeAdBannerView(key: ValueKey('new'))]),
    );
    await tester.pump();

    expect(Get.isRegistered<MSXHomeBannerController>(), isTrue);
    expect(Get.find<MSXHomeBannerController>(), same(controller));
    expect(MSXHomeAdBannerView.myController, same(controller));
  });

  testWidgets('多个横幅同时存在时销毁其一不释放 Controller', (tester) async {
    await tester.pumpWidget(_host([
      const MSXHomeAdBannerView(key: ValueKey('a')),
      const SizedBox(height: 1),
      const MSXHomeAdBannerView(key: ValueKey('b')),
    ]));
    await tester.pump();

    await tester.pumpWidget(_host([
      const MSXHomeAdBannerView(key: ValueKey('a')),
    ]));
    await tester.pump();

    expect(Get.isRegistered<MSXHomeBannerController>(), isTrue);
    expect(MSXHomeAdBannerView.myController, same(controller));
  });

  testWidgets('最后一个实例销毁时释放 Controller 并清空 myController', (tester) async {
    await tester.pumpWidget(_host([const MSXHomeAdBannerView()]));
    await tester.pump();

    await tester.pumpWidget(_host(const []));
    await tester.pump();

    expect(Get.isRegistered<MSXHomeBannerController>(), isFalse);
    expect(MSXHomeAdBannerView.myController, isNull);
  });

  testWidgets('交接后再最终销毁仍能正确释放', (tester) async {
    await tester.pumpWidget(
      _host([const MSXHomeAdBannerView(key: ValueKey('old'))]),
    );
    await tester.pump();
    await tester.pumpWidget(
      _host([const MSXHomeAdBannerView(key: ValueKey('new'))]),
    );
    await tester.pump();
    await tester.pumpWidget(_host(const []));
    await tester.pump();

    expect(Get.isRegistered<MSXHomeBannerController>(), isFalse);
    expect(MSXHomeAdBannerView.myController, isNull);
  });
}
