import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_vajra_card_controller.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_vajra_view.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _VajraRepository repository;
  late MSXVajraCardController controller;
  late StateSetter changeTab;
  late BuildContext homeContext;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void login(int id) {
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(userId: id, token: 'fixture-session-$id');
  }

  List<MSXHomeVajraModel> data([String name = '功能甲']) => [
        MSXHomeVajraModel(
          id: 1,
          nameContent: name,
          link: 'msx://saving',
          dayIcon: 'https://icons.invalid/vajra.svg',
          nightIcon: 'https://icons.invalid/vajra.svg',
        ),
      ];

  Future<void> mount(WidgetTester tester) async {
    expect(controller.isClosed, isFalse);
    bool home = true;
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: StatefulBuilder(builder: (context, setState) {
          changeTab = (fn) => setState(() {
                fn();
                home = !home;
              });
          homeContext = context;
          return home ? const MSXHomeVajraView() : const SizedBox();
        })),
      ),
    ));
    await tester.pump();
    expect(
        tester
            .state<MSXHomeVajraViewState>(find.byType(MSXHomeVajraView))
            .controller,
        same(controller));
  }

  setUp(() async {
    await Lokalise.initMock();
    final previousUser = MSXUserInfoCase().getUserInfoCase;
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = previousUser);
    final previousHttp = HttpOverrides.current;
    HttpOverrides.global = _IconHttpOverrides();
    addTearDown(() => HttpOverrides.global = previousHttp);
    messenger.setMockMethodCallHandler(
        const MethodChannel('sensors_analytics_flutter_plugin'),
        (_) async => null);
    login(1);
    expect(MSXUserInfoCase().getUserInfoCase?.token?.isNotEmpty, isTrue);
    repository = _VajraRepository();
    controller = Get.put(
        MSXVajraCardController(loadCustomVajras: repository.load),
        permanent: true);
  });
  tearDown(() async {
    MSXHomeVajraView.myController = null;
    Get.reset();
    messenger.setMockMethodCallHandler(
        const MethodChannel('sensors_analytics_flutter_plugin'), null);
  });

  testWidgets('切走再切回保留真实金刚位，后台相同数据不替换已有条目', (tester) async {
    await mount(tester);
    expect(controller.isClosed, isFalse);
    expect(MSXUserInfoCase().getUserInfoCase?.token?.isNotEmpty, isTrue);
    expect(find.byType(MSX_VajraItemShimmerWidget), findsWidgets);
    repository.requests[0].complete(data());
    await tester.pumpAndSettle();
    final original = controller.customVajras.single;
    expect(find.text('功能甲'), findsOneWidget);
    changeTab(() {});
    await tester.pump();
    changeTab(() {});
    await tester.pump();
    expect(find.text('功能甲'), findsOneWidget);
    expect(find.byType(MSX_VajraItemShimmerWidget), findsNothing);
    expect(repository.requests, hasLength(2));
    repository.requests[1].complete(data());
    await tester.pumpAndSettle();
    expect(controller.customVajras.single, same(original));
    expect(tester.takeException(), isNull);
  });

  testWidgets('重复刷新合并请求，失败保留内容并允许重试，成功空列表隐藏', (tester) async {
    await mount(tester);
    repository.requests[0].complete(data());
    await tester.pumpAndSettle();
    final first = controller.loadCustomVajra(homeContext);
    final second = controller.loadCustomVajra(homeContext);
    expect(repository.requests, hasLength(2));
    expect(find.text('功能甲'), findsOneWidget);
    repository.requests[1].completeError(StateError('fixture failure'));
    await Future.wait([first, second]);
    await tester.pumpAndSettle();
    expect(find.text('功能甲'), findsOneWidget);
    final retry = controller.loadCustomVajra(homeContext);
    repository.requests[2].complete(data('功能乙'));
    await retry;
    await tester.pumpAndSettle();
    expect(find.text('功能乙'), findsOneWidget);
    final empty = controller.loadCustomVajra(homeContext);
    repository.requests[3].complete([]);
    await empty;
    await tester.pumpAndSettle();
    expect(find.byType(MSXVajraItemWidget), findsNothing);
    expect(find.byType(MSX_VajraItemShimmerWidget), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('未登录不请求，登录后加载，退出立即清理且旧请求不能回写新账号', (tester) async {
    MSXUserInfoCase().setUserInfoCase = null;
    await mount(tester);
    expect(repository.requests, isEmpty);
    login(1);
    final initial = controller.loadCustomVajra(homeContext);
    repository.requests[0].complete(data());
    await initial;
    await tester.pumpAndSettle();
    expect(find.text('功能甲'), findsOneWidget);
    final stale = controller.loadCustomVajra(homeContext);
    MSXUserInfoCase().setUserInfoCase = null;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await tester.pump();
    expect(controller.customVajras, isEmpty);
    login(2);
    final fresh = controller.loadCustomVajra(homeContext);
    repository.requests.last.complete(data('账号乙功能'));
    await fresh;
    repository.requests[1].complete(data('旧账号功能'));
    await stale;
    await tester.pumpAndSettle();
    expect(find.text('账号乙功能'), findsOneWidget);
    expect(find.text('旧账号功能'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('首次请求中切走再切回共用请求，空响应不清除已有内容', (tester) async {
    await mount(tester);
    changeTab(() {});
    await tester.pump();
    changeTab(() {});
    await tester.pump();
    expect(repository.requests, hasLength(1));
    repository.requests.single.complete(data());
    await tester.pumpAndSettle();
    expect(find.text('功能甲'), findsOneWidget);
    final refresh = controller.loadCustomVajra(homeContext);
    repository.requests.last.complete(null);
    await refresh;
    await tester.pumpAndSettle();
    expect(find.text('功能甲'), findsOneWidget);
    expect(find.byType(MSX_VajraItemShimmerWidget), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('同一用户切换子账号也清理缓存，关闭控制器后忽略迟到响应', (tester) async {
    await mount(tester);
    repository.requests.single.complete(data());
    await tester.pumpAndSettle();
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(userId: 1, accountId: 2, token: 'fixture-session-1');
    final refresh = controller.loadCustomVajra(homeContext);
    await tester.pump();
    expect(find.text('功能甲'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    Get.delete<MSXVajraCardController>(force: true);
    repository.requests.last.complete(data('已关闭账号内容'));
    await refresh;
    expect(controller.isClosed, isTrue);
    expect(controller.customVajras, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('编辑结果优先于更早发出的刷新，组件销毁后不读取失效 context', (tester) async {
    await mount(tester);
    controller.updataVajraData(data('已编辑'), homeContext);
    repository.requests[0].complete(data('旧配置'));
    await tester.pumpAndSettle();
    expect(find.text('已编辑'), findsOneWidget);
    final loading = controller.loadCustomVajra(homeContext);
    await tester.pumpWidget(const SizedBox());
    repository.requests.last.complete(data('迟到结果'));
    await loading;
    expect(tester.takeException(), isNull);
  });
}

class _VajraRepository {
  final requests = <Completer<List<MSXHomeVajraModel>?>>[];
  Future<List<MSXHomeVajraModel>?> load() {
    final request = Completer<List<MSXHomeVajraModel>?>();
    requests.add(request);
    return request.future;
  }
}

// 图标下载与原生埋点均隔离，测试挂载真实金刚位及其网络 SVG 子组件。
class _IconHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _IconClient();
}

class _IconClient implements HttpClient {
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _IconRequest();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _IconRequest implements HttpClientRequest {
  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await stream.drain<void>();
  }

  @override
  HttpHeaders get headers => _IconHeaders();
  @override
  Future<HttpClientResponse> close() async => _IconResponse();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _IconHeaders implements HttpHeaders {
  @override
  void forEach(void Function(String, List<String>) action) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _IconResponse extends Stream<List<int>> implements HttpClientResponse {
  final bytes = utf8.encode(
      '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24"><rect width="24" height="24"/></svg>');
  @override
  int get statusCode => 200;
  @override
  int get contentLength => bytes.length;
  @override
  HttpHeaders get headers => _IconHeaders();
  @override
  bool get isRedirect => false;
  @override
  List<RedirectInfo> get redirects => [];
  @override
  bool get persistentConnection => false;
  @override
  String get reasonPhrase => 'OK';
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream.value(bytes).listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
