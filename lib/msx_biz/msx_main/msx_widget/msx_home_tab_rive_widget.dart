import 'package:rive/rive.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

/// 首页底部动Tab画类型
enum MSXHomeTabRiveType {
  /// 首页-日间模式
  homeLight('home-light'),

  /// 首页-夜间模式
  homeDark('home-dark'),

  /// 行情-日间模式
  marketsLight('markets-light'),

  /// 行情-夜间模式
  marketsDark('markets-dark'),

  /// 交易-日间模式
  tradeLight('trade-light'),

  /// 交易-夜间模式
  tradeDark('trade-dark'),

  /// 合约-日间模式
  futuresLight('futures-light'),

  /// 合约-夜间模式
  futuresDark('futures-dark'),

  /// 资产-日间模式
  assetsLight('assets-light'),

  /// 资产-夜间模式
  assetsDark('assets-dark');

  const MSXHomeTabRiveType(this.value);

  final String value;
}

/// 首页底部Tab相关动画
/// 根据动画类型显示5个按钮2种模式共10种不同动画
class MSXHomeTabRiveWidget extends StatefulWidget {
  final MSXHomeTabRiveType type;
  final bool isCheck;

  MSXHomeTabRiveWidget({required this.type, required this.isCheck});

  @override
  State<StatefulWidget> createState() {
    return MSX_HomeTabRiveState();
  }
}

class MSX_HomeTabRiveState extends State<MSXHomeTabRiveWidget> {
  RiveWidgetController? _controller;
  File? _file;

  @override
  void initState() {
    _initRive();
    super.initState();
  }

  @override
  void didUpdateWidget(MSXHomeTabRiveWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 不同动画绑定在不同的Artboard和StateMachine上
    // Rive动画Artboard和StateMachine要在创建Controller时绑定
    if (_file != null && oldWidget.type.value != widget.type.value) {
      // 重新设置Controller
      _setController();
    }
    // 当isCheck状态改变时，触发动画
    if (oldWidget.isCheck != widget.isCheck) {
      _triggerAnimation(widget.isCheck);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _file?.dispose();
    super.dispose();
  }

  Future<void> _initRive() async {
    // 从资源加载Rive文件
    _file = await File.asset(
      MsximageAsset.assetRivMsxRiveHomeNavTab,
      riveFactory: Factory.rive,
    );
    if (_file != null) {
      _setController();
    }
  }

  /// 设置动画controller
  _setController(){
    _controller = RiveWidgetController(
      _file!,
      artboardSelector: ArtboardSelector.byName(widget.type.value),
      stateMachineSelector: StateMachineSelector.byName(widget.type.value),
    );
    setState(() {});
    _triggerAnimation(widget.isCheck);
  }

  /// 触发动画
  void _triggerAnimation(bool isCheck) {
    // 找到状态机中的输入（input）并改变其值以触发动画
    final input = _controller?.stateMachine.boolean('selected');
    if (input != null) {
      input.value = isCheck;
    }
  }

  @override
  Widget build(BuildContext context) {
    return _controller == null
        ? const SizedBox()
        : SizedBox(
            width: 20,
            height: 20,
            child: RiveWidget(
              controller: _controller!,
              fit: Fit.cover, // for responsive layouts
              // alignment: Alignment.bottomCenter,
              // layoutScaleFactor: 2,
            ),
        );
  }
}
