import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';

///邀请码列表组件
class MSXAllRecommendList extends StatefulWidget {
  final List<MSXInviteCodeListItemModel?> list;

  /// 合伙人/渠道读取 partner* 实际返佣率，普通用户读取份额字段
  final bool isPartner;

  const MSXAllRecommendList({super.key, required this.list, this.isPartner = false});

  @override
  State<StatefulWidget> createState() {
    return MSXAllRecommendListState();
  }
}

class MSXAllRecommendListState extends State<MSXAllRecommendList> {
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: widget.list.length,
        itemBuilder: _itemBuilder);
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    final value = widget.list[index];
    final isDefault = value?.isDefault == true;
    final rateStyle = context.cvColors().textFirst.s14W500;

    // 邀请码卡片：默认卡片使用深色描边并在右上角显示选中角标，其余卡片使用浅色描边
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDefault
                ? context.cvColors().textFirst
                : context.cvColors().borderDefault,
            width: 1),
      ),
      child: Stack(
        children: [
          // 卡片内容：首行左侧邀请码、右侧备注；下方两行为「我的 / 好友」的合约/现货返佣比例
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 20, 12, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      value?.inviteCode ?? "--",
                      style: context.font16().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXUIConstants.fontWeight500,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        (value?.remark?.isNotEmpty ?? false) ? value!.remark! : "--",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: context.cvColors().textThird.s10W400,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildRateRow(
                  context,
                  context.l10n().invitation_plan_my_future_spot,
                  value?.getSelfFutureSpotRateText(isPartner: widget.isPartner) ?? "--",
                  rateStyle,
                ),
                const SizedBox(height: 8),
                _buildRateRow(
                  context,
                  context.l10n().invitation_plan_friend_future_spot,
                  value?.getFriendFutureSpotRateText(isPartner: widget.isPartner) ?? "--",
                  rateStyle,
                ),
              ],
            ),
          ),
          // 默认邀请码右上角选中角标：贴合卡片右上圆角，左下角做圆角过渡
          if (isDefault)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                width: 16,
                height: 16,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius:
                      const BorderRadius.only(bottomLeft: Radius.circular(6)),
                  color: context.cvColors().textFirst,
                ),
                child: Icon(
                  Icons.check,
                  size: 14,
                  color: context.cvColors().textInverseMain,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 比例行：左侧灰色说明文案，右侧「合约/现货」比例，文案过长时省略
  Widget _buildRateRow(BuildContext context, String label, String rate, TextStyle rateStyle) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.cvColors().textThird.s14W400,
          ),
        ),
        const SizedBox(width: 12),
        Text(rate, style: rateStyle),
      ],
    );
  }
}
