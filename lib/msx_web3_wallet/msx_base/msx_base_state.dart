import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:get/get.dart';

import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';

abstract class MSXBaseState<T extends StatefulWidget, C extends MSXBaseController> extends State<T>
    with AutomaticKeepAliveClientMixin {
  bool get safeAreaTop => true;

  bool get safeAreaBottom => true;

  bool get resizeToAvoidBottomInset => false;

  String? get controllerTag => null;

  bool get autoRemoveController => true;

  C? _controller;

  C get controller => _controller ??= Get.find<C>(tag: controllerTag);

  C? get safeController => Get.isRegistered<C>(tag: controllerTag) ? Get.find<C>(tag: controllerTag) : null;

  // 生命周期方法
  @protected
  void onInit() {}
  @protected
  void onReady() {}
  @protected
  void onClose() {}

  @protected
  C? createController() => null;

  @override
  bool get wantKeepAlive => false;

  // 页面状态
  final RxBool _isLoading = false.obs;
  bool get isLoading => _isLoading.value;
  void setLoading(bool loading) => _isLoading.value = loading;

  // 错误处理
  final Rxn<dynamic> _error = Rxn<dynamic>();
  dynamic get error => _error.value;
  void setError(dynamic error) => _error.value = error;

  // 路由参数
  dynamic get arguments => Get.arguments;

  @override
  void initState() {
    if (!Get.isRegistered<C>(tag: controllerTag)) {
      final c = createController();
      if (null != c) {
        Get.put<C>(c, tag: controllerTag);
      }
    }
    super.initState();
    onInit();
    // 延迟执行 onReady
    WidgetsBinding.instance.addPostFrameCallback((_) => onReady());
  }

  @override
  void dispose() {
    super.dispose();
    if (autoRemoveController && Get.isRegistered<C>(tag: controllerTag)) {
      Get.delete<C>(tag: controllerTag);
    }
    _isLoading.close();
    _error.close();
    onClose();
    super.dispose();
  }

  @override
  void setState(VoidCallback fn) {
    if (mounted) {
      super.setState(fn);
    }
  }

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

  PreferredSizeWidget? buildAppBar(BuildContext context) => null;

  Widget? buildBottomNavigationBar(BuildContext context) => null;

  Widget buildBody(BuildContext context) => Container();

  // 错误处理
  Widget buildErrorView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(error?.toString() ?? 'error'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              setError(null);
              onReady(); // 重新加载
            },
            child: const Text('retry'),
          ),
        ],
      ),
    );
  }

  // 加载指示器
  Widget buildLoadingView() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }
}
