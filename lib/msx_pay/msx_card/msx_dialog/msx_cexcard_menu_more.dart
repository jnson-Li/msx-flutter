import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_card/msx_controller/msx_cexcard_main_contreoller.dart';
import 'package:msx/msx_pay/msx_card/msx_dialog/msx_cexcard_update_phone.dart';

Future showMSXCardDescribeDialog(
  BuildContext context,
) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXCardMenuMore();
      });
}

class MSXCardMenuMore extends StatelessWidget {
  MSXCardMenuMore({super.key});

  MSXCardMainController _mController = Get.find<MSXCardMainController>();

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final itemWidth = (screenWidth - 16 * 2 - 12) / 2; // 屏幕宽度 - 左右padding - 间距
    const itemHeight = 96.0;

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // 顶部拖动指示器
            SizedBox(
              height: 16.0,
              child: Center(
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              context.l10n().more,
              style: context.cvColors().textFirst.s18W600,
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 24,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: itemWidth / itemHeight,
              children: [
                // 手机号
                InkWell(
                  onTap: () {
                    showUpdatePhone(
                        context,
                        _mController.mMSXCardDetail.value?.phone ?? '',
                        _mController.mMSXCardDetail.value?.cardId ?? '',
                        _mController.mMSXCardDetail.value?.areaCode ?? '');
                  },
                  child: buildItemCard(
                      context,
                      context.l10n().msx_card_update_phone_num,
                      MsximageAsset.assetSvgMsxJucardJcUpdatePhone),
                ),
                // 注销卡片
                InkWell(
                  onTap: () {
                    _mController.cacelMSXCard(context);
                  },
                  child: buildItemCard(
                      context,
                      context.l10n().msx_card_cancel_card,
                      MsximageAsset.assetSvgMsxJucardJcCancelPhone),
                ),
                // 实体卡
                InkWell(
                  onTap: () {
                    // TODO: 实体卡功能待实现
                  },
                  child: buildItemCard(
                    context,
                    context.l10n().jccard_entity_card,
                    MsximageAsset.assetSvgMsxJucardJcEntityCardMenu,
                    tips: context.l10n().msx_card_coming_soon_message,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget buildItemCard(BuildContext context, String title, String icon,
      {String? tips}) {
    return Container(
      height: 96,
      width: double.infinity,
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                margin: const EdgeInsets.only(left: 16, top: 16),
                child: Center(
                  child: SvgPicture.asset(
                    context.asset(
                      icon,
                    ),
                  ),
                ),
              ),
              const SizedBox(
                height: 12,
              ),
              Text(
                title,
                style: context.cvColors().textFirst.s14W500,
              ).intoPadding(padding: const EdgeInsets.only(left: 16))
            ],
          ),
          if (tips != null)
            Positioned(
              right: 8,
              top: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: context.cvColors().yellow,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  tips,
                  style: context.cvColors().black.s10W500,
                ),
              ),
            )
        ],
      ),
    );
  }
}
