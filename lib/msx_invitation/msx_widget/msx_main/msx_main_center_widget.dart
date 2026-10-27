import 'package:collection/collection.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_invitation_main.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXMainCenterWidget extends StatelessWidget {
  const MSXMainCenterWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Column(
        children: [
          Container(
              child: _bodyWidget2(context)),
        ],
      ),
    );
  }

  //未登录状态的widget 2，竖向居中排列：图标 → Step标签 → 大标题 → 描述
  Widget _bodyWidget2(BuildContext context) {
    List<MSXBodyWidgetBean> widgetList = [
      MSXBodyWidgetBean(
          title: context
              .l10n()
              .set_commission_ratio,
          content: context
              .l10n()
              .set_commission_ratio_content),
      MSXBodyWidgetBean(
          title: context
              .l10n()
              .recommend_friend,
          content: context
              .l10n()
              .recommend_friend_content),
      MSXBodyWidgetBean(
          title: context
              .l10n()
              .enjoy_benefits,
          content: context
              .l10n()
              .enjoy_benefits_content)
    ];
    List<Widget> widgets = [];
    widgets.add(const SizedBox(height: 24));
    widgetList.forEachIndexed((index, value) {
      widgets.add(_littleWidget2(context, index, value.title, value.content));
      // 步骤间距，最后一个不加
      if (index != widgetList.length - 1) {
        widgets.add(const SizedBox(height: 24));
      }
    });
    widgets.add(const SizedBox(height: 24));
    return Column(children: widgets);
  }

  Widget _getIcons(BuildContext context, int index) {
    if (index == 0) {
      return SvgPicture.asset(context.asset(
          MsximageAsset.assetSvgMsxInvitationInviteCommissionRatio),
          fit: BoxFit.fill,
          width: 36,
          height: 36
            );
    } else if (index == 1) {
      return SvgPicture.asset(context.asset(
            MsximageAsset.assetSvgMsxInvitationInviteRecommendFriend),
            fit: BoxFit.fill,
            width: 36,
            height: 36
            );
    }
    return SvgPicture.asset(context.asset(
        MsximageAsset.assetSvgMsxInvitationInviteRecommendIncome),
        fit: BoxFit.fill,
        width: 36,
        height: 36);
  }

  // 单个步骤：图标居中 → Step X标签 → 粗体大标题 → 居中描述文字
  Widget _littleWidget2(BuildContext context, int index, String title,
      String content) {
    // Step 标签多语言：按 index 对应 invitation_step_one/two/three
    final stepLabels = [
      context.l10n().invitation_step_one,
      context.l10n().invitation_step_two,
      context.l10n().invitation_step_three,
    ];
    final stepLabel = stepLabels[index];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // 图标居中
        _getIcons(context, index),
        const SizedBox(height: 8),
        // Step X 标签，使用次要文字色
        Text(
          stepLabel,
          style: context.cvColors().textThird.s14W400,
          ),
        const SizedBox(height: 8),
        // 大号粗体标题，居中
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: context.cvColors().textFirst.s18W700,
          ),
        ),
        const SizedBox(height: 8),
        // 描述文字，居中，最多4行
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            content,
            maxLines: 4,
            softWrap: true,
            textAlign: TextAlign.center,
            style: context.cvColors().textThird.s14W400,
          ),
        ),
      ],
    );
  }
}