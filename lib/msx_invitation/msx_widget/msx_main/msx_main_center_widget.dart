import 'package:collection/collection.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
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
          Align(
            alignment: Alignment.centerLeft,
            child: Text(context
                .l10n()
                .invitation,
                style: context.h1().copyWith(
                    fontSize: 17,
                    color: context
                        .cvColors()
                        .textFirst)),
          ),
          SizedBox(height: 16),
          Container(
              decoration: BoxDecoration(
                color: context
                    .cvColors()
                    .bgSecond, // 容器背景色
                borderRadius: BorderRadius.circular(12), // 圆角半径
              ),
              child: _bodyWidget2(context)),
        ],
      ),
    );
  }

  //未登录状态的widget 2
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
    List<Widget> widget = [];
    widget.add(SizedBox(height: 24,));
    widgetList.forEachIndexed((index, value) {
      widget
          .add(_littleWidget2(context, index, value.title, value.content));
      //过滤最后一个
      if (index != widgetList.length - 1) {
        widget.add(SizedBox(height: 32,));
      }
    });
    widget.add(SizedBox(height: 24,));
    return Column(children: widget);
  }

  Widget _getIcons(BuildContext context, int index) {
    if (index == 0) {
      return SvgPicture.asset(context.asset(
          MsximageAsset.assetSvgMsxInvitationInviteCommissionRatio),
          fit: BoxFit.fill,
          width: 28,
          height: 28);
    } else if (index == 1) {
      return
        SvgPicture.asset(context.asset(
            MsximageAsset.assetSvgMsxInvitationInviteRecommendFriend),
            fit: BoxFit.fill,
            width: 28,
            height: 28);
    }
    return SvgPicture.asset(context.asset(
        MsximageAsset.assetSvgMsxInvitationInviteRecommendIncome),
        fit: BoxFit.fill,
        width: 28,
        height: 28);
  }

  Widget _littleWidget2(BuildContext context, int index, String title,
      String content) {
    return Row(
      children: [
        Align(
            alignment: Alignment.topLeft,
            child: _getIcons(context, index)
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Text(title,
                  style:context.h3().copyWith(
                      color: context
                          .cvColors()
                          .textFirst,
                      fontWeight: FontWeight.w500
                  ))
                  .intoAlign(alignment: Alignment.centerLeft),
              SizedBox(height: 8),
              Text(content,
                  maxLines: 4,
                  softWrap: true,
                  style: context.h4().copyWith(
                      color: context
                          .cvColors()
                          .textSecond,
                      fontWeight: FontWeight.w400
                  )),
            ],
          ),
        )
      ],
    ).intoContainer(
      padding: const EdgeInsets.only(left: 20, right: 20),
    );
  }
}