import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_common_tag.dart';

/// 获取图标类型。跟产品确认，如果有多个标签只识别第一个。
MSXJCDrawerIconType getDrawerIconType(MSXFuturesQuotaListBean model) {
  final labels = model.labels;
  if (labels.isEmpty) {
    return MSXJCDrawerIconType.none;
  }
  if (labels[0] == 'HOT' || labels[0] == 'hot') {
    return MSXJCDrawerIconType.hotIcon;
  }
  if (labels[0] == 'NEW' || labels[0] == 'new') {
    return MSXJCDrawerIconType.newIcon;
  }
  return MSXJCDrawerIconType.none;
}

/// 获取热搜、新币图标。
Widget getImgWidget(BuildContext context, {required bool isHot}) {
  String assetPath = MsximageAsset.assetSvgMsxFuturesJcFuturesDrawerHotIcon;
  if (isHot) {
    return Container(
      margin: const EdgeInsets.only(left: 4),
      child: SvgPicture.asset(
        context.assetNoDark(assetPath),
        width: 16,
        height: 16,
      ),
    );
  }

  return const Padding(
    padding: EdgeInsets.only(left: 4),
    child: MSXCommonTag(text: "New"),
  );
}
