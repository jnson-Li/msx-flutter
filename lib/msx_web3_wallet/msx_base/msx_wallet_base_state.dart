import 'package:flutter/material.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:get/get.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';

typedef CallBack = Function();

abstract class MSXWalletBaseState<T extends StatefulWidget,
        C extends MSXBaseController> extends State<T>
    with AutomaticKeepAliveClientMixin {
  bool get safeAreaTop => true;

  bool get safeAreaBottom => true;

  bool get resizeToAvoidBottomInset => false;

  String? get controllerTag => null;

  bool get autoRemoveController => true;

  bool get wantKeepAlive => false;

  C? _controller;

  C get controller {
    _controller ??= _ensureController();
    return _controller!;
  }

  C _ensureController() {
    if (!Get.isRegistered<C>(tag: controllerTag)) {
      final c = createController();
      if (c == null) {
        throw FlutterError('''Controller for ${C.toString()} not provided.
        You must override createController() in ${runtimeType.toString()}''');
      }
      return Get.put<C>(c, tag: controllerTag);
    }
    return Get.find<C>(tag: controllerTag);
  }

  @protected
  @mustCallSuper
  C createController(); // 改为抽象方法，强制子类实现，改为子类必须实现了，要么很有可能controller 有异常



  final Rxn<dynamic> _error = Rxn<dynamic>();

  dynamic get error => _error.value;

  void setError(dynamic error) => _error.value = error;

  dynamic get arguments => Get.arguments;

  @override
  void initState() {
    super.initState();
    _ensureController(); // 确保控制器已初始化
    onInit();
    WidgetsBinding.instance.addPostFrameCallback((_) => onReady());
  }

  @override
  void dispose() {
    onClose();
    if (autoRemoveController && Get.isRegistered<C>(tag: controllerTag)) {
      Get.delete<C>(tag: controllerTag);
    }
    _error.close();
    super.dispose();
  }

  @protected
  void onInit() {}

  @protected
  void onReady() {}

  @protected
  void onClose() {}

  @override
  Widget build(BuildContext context) {
    if (wantKeepAlive) {
      super.build(context);
    }
    return Scaffold(
      body: SafeArea(
        top: safeAreaTop,
        bottom: safeAreaBottom,
        child: buildBody(context),
      ),
      appBar: buildAppBar(context),
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      bottomNavigationBar: buildBottomNavigationBar(context),
    );
  }

  @override
  void setState(VoidCallback fn) {
    if (mounted) {
      super.setState(fn);
    }
  }

  PreferredSizeWidget? buildAppBar(BuildContext context) => null;

  Widget? buildBottomNavigationBar(BuildContext context) => null;

  Widget buildBody(BuildContext context) => Container();

  Widget buildErrorView(CallBack callback) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(error?.toString() ?? 'error'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              setError(null);
              callback.call();
              onReady();
            },
            child: const Text('retry'),
          ),
        ],
      ),
    );
  }

  Widget EmptyView(){
    return Container();
  }

}
