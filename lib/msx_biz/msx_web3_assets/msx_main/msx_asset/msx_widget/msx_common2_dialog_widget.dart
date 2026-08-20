import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXCommon2DialogWidget extends StatelessWidget {
  const MSXCommon2DialogWidget({super.key,this.needHeaderLine = true,required this.widgets,this.needHeaderMargin = true});
  final bool needHeaderLine;
  final bool needHeaderMargin;
  final Widget widgets;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Visibility(
            visible: needHeaderLine,
              child:Center(
                child: SizedBox(
                  height: 12.0,
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                  ),
                ),
              ),
          ),
          Visibility(
            visible: needHeaderMargin,
              child:const SizedBox(height: 16)
          ),
          widgets,
        ],
      ),
    );
  }
}
