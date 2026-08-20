import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';

import 'package:msx/msx_common/msx_app_info_manager.dart';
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
    bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    return Column(
      children: [
        Stack(
          children: [
            Container(
              margin: EdgeInsets.symmetric(vertical: 9),
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: context.cvColors().bgThird, // 容器背景色
                border: value?.isDefault==true?Border.all(
                    color: context.cvColors().textFirst, width:2):null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        value?.inviteCode ?? "--",
                        style: context.font14().copyWith(
                          fontWeight: MSXUIConstants.fontWeight500,
                        ),
                      ),
                      const SizedBox(
                        width: 4,
                      ),
                      Expanded(
                          child: Text(
                        context
                            .l10n()
                            .my_rate
                            .format([value?.getSelfRate() ?? "--"]),
                       style: context.font14().copyWith(
                            fontWeight: MSXUIConstants.fontWeight500,
                          ),
                        textAlign: TextAlign.right,
                      )),
                      const SizedBox(width: 26),
                      Text(
                        context
                            .l10n()
                            .friend_rate
                            .format([value?.getFriendRate() ?? "--"]),
                        style: context.font14().copyWith(
                          fontWeight: MSXUIConstants.fontWeight500,
                        ),
                      )
                    ],
                  ),
                  SizedBox(height: 7),
                  Text(
                    value?.remark ?? "--",
                    style: context.font12().copyWith(
                        color: context.cvColors().textSecond),
                  )
                ],
              ),
            ),
            Positioned(
                right: 0,
                bottom: 9,
                child: Visibility(
                  visible: value?.isDefault == true,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), bottomRight: Radius.circular(8)),
                        color: context.cvColors().textFirst
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(
                      context.l10n().default_text,
                      style: context
                          .h6()
                          .copyWith(color: isDark
                          ? const Color(0xFF121212)
                          : const Color(0xFFFFFFFF), fontSize: 12),
                    ),
                  ),
                )),
          ],
        ),
      ],
    );
  }
}
