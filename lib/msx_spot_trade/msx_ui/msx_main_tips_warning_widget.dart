import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/generated/jc_assets.dart';

/// 维护提示的ui组件
class MSXMainTipsWarningWidget extends StatefulWidget {
  const MSXMainTipsWarningWidget({super.key, this.content});

  final String? content;

  @override
  State<MSXMainTipsWarningWidget> createState() =>
      MSXMainTipsWarningWidgetState();
}

class MSXMainTipsWarningWidgetState
    extends State<MSXMainTipsWarningWidget> {

  @override
  Widget build(BuildContext context) {
    return _getMainTipsWarning(context);
  }

  //维护提示组件
  Widget _getMainTipsWarning(BuildContext context) {
    return Offstage(
      offstage: !(widget.content?.isNotEmpty == true),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        margin: EdgeInsets.only(left: 16, top: 16, right: 16, bottom: 8),
        decoration: BoxDecoration(
          color: context.cvColors().redA10,
          borderRadius: const BorderRadius.all(
            Radius.circular(6),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SvgPicture.asset(
              context.assetNoDark(MsximageAsset.assetSvgMsxIconsFuturesSettingInfoIcon),
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(
                  context.cvColors().textError, BlendMode.srcATop),
            ),
            SizedBox(width: 8,),
            Expanded(
              child: Text(
                widget.content ?? "",
                style: context.cvColors().textError.s12W500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
