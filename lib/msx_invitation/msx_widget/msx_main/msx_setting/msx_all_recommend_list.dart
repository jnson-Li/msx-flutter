import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';

///邀请码列表组件
class MSXAllRecommendList extends StatefulWidget {
  final List<MSXInviteCodeListItemModel?> list;

  const MSXAllRecommendList({super.key, required this.list});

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
    final rateStyle = context.font16().copyWith(
      color: context.cvColors().textFirst,
      fontWeight: MSXUIConstants.fontWeight500,
    );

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
          // 卡片内容：首行为邀请码与我的/好友返佣比例，次行为备注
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
                    const SizedBox(width: 4),
                    Expanded(
                        child: Text(
                      context
                          .l10n()
                          .my_rate
                          .format([value?.getSelfRate() ?? "--"]),
                      style: rateStyle,
                      textAlign: TextAlign.right,
                    )),
                    const SizedBox(width: 40),
                    Text(
                      context
                          .l10n()
                          .friend_rate
                          .format([value?.getFriendRate() ?? "--"]),
                      style: rateStyle,
                    )
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  value?.remark ?? "--",
                  style: context.font12().copyWith(
                      color: context.cvColors().textThird),
                )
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
}
