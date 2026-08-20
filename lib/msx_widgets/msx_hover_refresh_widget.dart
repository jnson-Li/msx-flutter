
import 'package:flutter/widgets.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:rive/rive.dart';

///带悬停的下拉刷新
class MSXAppHoverRefreshWidget extends StatelessWidget {
  final Widget child;

  const MSXAppHoverRefreshWidget({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return RefreshConfiguration(
        headerBuilder: () => const MSXJCAnimationRefreshHeader(),
        footerBuilder: () => ClassicFooter(
            loadingText: context.l10n().refresh_loading,
            noDataText: '',
            idleText: '',
            failedText: '',
            canLoadingText: ''),
        headerTriggerDistance: 80,
        springDescription: const SpringDescription(mass: 2.0, stiffness: 220, damping: 28),
        maxOverScrollExtent: 40,
        maxUnderScrollExtent: 0,
        enableScrollWhenRefreshCompleted: true,
        enableLoadingWhenFailed: true,
        hideFooterWhenNotFull: false,
        enableBallisticLoad: true,
        child: child);
  }
}

/// JC 刷新 header
class MSXJCAnimationRefreshHeader extends RefreshIndicator {
  const MSXJCAnimationRefreshHeader({Key? key})
      : super(key: key, refreshStyle: RefreshStyle.Follow, height: 80);

  @override
  State<StatefulWidget> createState() {
    return MSX_JCAnimationRefreshHeaderState();
  }
}

class MSX_JCAnimationRefreshHeaderState extends RefreshIndicatorState<MSXJCAnimationRefreshHeader>
    with TickerProviderStateMixin {
  File? _file;
  RiveWidgetController? _controller;
  ViewModelInstance? _viewModelInstance;
  ViewModelInstanceBoolean? _loading;
  ViewModelInstanceNumber? _process;

  @override
  void initState() {
    _initRive();
    super.initState();
  }

  Future<void> _initRive() async {
    _file = await File.asset(
      MsximageAsset.assetRivMsxRivePullToRefresh,
      riveFactory: Factory.flutter,
    );
    _controller = RiveWidgetController(_file!);
    _initViewModel();
    setState(() {});
  }

  /// 初始化View模型，绑定数据
  void _initViewModel() {
    _viewModelInstance = _controller!.dataBind(DataBind.auto());
    _loading = _viewModelInstance?.boolean('loading');
    _process = _viewModelInstance?.number('process');
  }

  @override
  void dispose() {
    _file?.dispose();
    _controller?.dispose();
    _viewModelInstance?.dispose();
    _loading?.dispose();
    _process?.dispose();
    super.dispose();
  }

  @override
  void onOffsetChange(double offset) {
    _onOffsetChange(offset);
  }

  void _onOffsetChange(double offset) {
    // idle状态才执行进度动画
    if (mode == RefreshStatus.idle) {
      // 触发刷新总位移是80，单下滑过快会导致offset到不了80，所以动画阈值是75
      // 动画进度是0-100，需经以下换算
      _process?.value = (offset / 75) * 100;
    }
  }

  @override
  void onModeChange(RefreshStatus? mode) {
    _onModeChange(mode);
  }

  void _onModeChange(RefreshStatus? mode) {
    switch (mode) {
      case RefreshStatus.idle:
        // 初始状态，关闭loading动画，进度动画设置为0
        _loading?.value = false;
        _process?.value = 0;
        break;
      case RefreshStatus.refreshing:
        // 刷新状态，开启loading动画
        _loading?.value = true;
        break;
      default:
        break;
    }
  }

  @override
  Widget buildContent(BuildContext context, RefreshStatus? mode) {
    return _buildContent(context, mode);
  }

  Widget _buildContent(BuildContext context, RefreshStatus? mode) {
    return Container(
      height: 80,
      child: [
        const SizedBox(height: 5),
        _controller == null
            ? const SizedBox()
            : SizedBox(
                width: 50,
                height: 50,
                child: RiveWidget(
                  controller: _controller!,
                  fit: Fit.cover, // for responsive layouts
                  alignment: Alignment.bottomCenter,
                  // layoutScaleFactor: 2,
                )),
        const SizedBox(height: 5)
      ].intoColumn(),
    );
  }
}
