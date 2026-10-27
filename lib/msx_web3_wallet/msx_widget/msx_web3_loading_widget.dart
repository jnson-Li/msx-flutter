import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWeb3LoadingWidget extends StatefulWidget {
  @override
  MSX_Web3LoadingWidgetState createState() => MSX_Web3LoadingWidgetState();
}

class MSX_Web3LoadingWidgetState extends State<MSXWeb3LoadingWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: Image.asset(MsximageAsset.assetPngMsxWeb3Loading, width: 10,height: 10,),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}