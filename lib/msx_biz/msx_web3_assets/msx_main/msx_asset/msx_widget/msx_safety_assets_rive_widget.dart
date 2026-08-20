import 'package:rive/rive.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

/// 去中心化资产托管相关动画类型
enum MSXSafetyAssetsRiveType {
  /// 小盾牌
  shieldSmall('shield-small'),

  /// 大盾牌
  shieldBig('shield-big'),

  /// coin图标日间模式
  coinLight('coin-light'),

  /// coin图标夜间模式
  coinDark('coin-dark');

  const MSXSafetyAssetsRiveType(this.value);

  final String value;
}

/// 去中心化资产相关Rive动画
/// 根据动画类型显示4种不同动画
class MSXSafetyAssetsRiveWidget extends StatefulWidget {
  final MSXSafetyAssetsRiveType type;

  MSXSafetyAssetsRiveWidget({required this.type});

  @override
  State<StatefulWidget> createState() {
    return MSX_SafetyAssetsRiveState();
  }

}

class MSX_SafetyAssetsRiveState extends State<MSXSafetyAssetsRiveWidget> {
  RiveWidgetController? controller;
  File? file;

  @override
  void initState() {
    _initRive();
    super.initState();
  }

  @override
  void dispose() {
    file?.dispose();
    controller?.dispose();
    super.dispose();
  }

  Future<void> _initRive() async {
    // 从资源加载Rive文件
    file = await File.asset(
      MsximageAsset.assetRivMsxRiveAssetsShield,
      riveFactory: Factory.rive,
    );
    if (file != null) {
      controller = RiveWidgetController(
        file!,
        artboardSelector: ArtboardSelector.byName(widget.type.value),
        stateMachineSelector: StateMachineSelector.byName(widget.type.value),
      );
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return controller == null
        ? const SizedBox()
        : RiveWidget(
            controller: controller!,
            fit: Fit.cover, // for responsive layouts
            // alignment: Alignment.bottomCenter,
            // layoutScaleFactor: 2,
          );
  }
}
