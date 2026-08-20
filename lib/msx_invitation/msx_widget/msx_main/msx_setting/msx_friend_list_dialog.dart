import 'dart:io';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:flutter_svg/svg.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/generated/jc_assets.dart';

void showFriendDialog(BuildContext context, String? inviteCode) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return MSXFriendDialog(inviteCode: inviteCode);
      });
}

class MSXFriendDialog extends StatefulWidget {
  final String? inviteCode;

  const MSXFriendDialog({super.key, this.inviteCode});

  @override
  State<StatefulWidget> createState() {
    return MSX_FriendDialogState();
  }
}

class MSX_FriendDialogState extends State<MSXFriendDialog> {
  final _invitationRepository = MSXInvitationRepository();

  List<MSXInviteesBean?> _list = [];

  final RefreshController _refreshController =
  RefreshController(initialRefresh: false);

  @override
  void initState() {
    super.initState();
    _getFriendList();
    _refreshController.loadNoData();
  }

  ///String inviteCode, num? fromId,
  void _getFriendList({bool isRefresh = true}) {
    var id = isRefresh ? null : (_list.last as MSXInviteesBean).id;
    _invitationRepository.friendList(widget.inviteCode, id).then((value) {
      if (value?.hasPrev != true) {
        _refreshController.refreshCompleted(
            resetFooterState: value?.hasNext == true);
        setState(() {
          _list = value?.items ?? [];
        });
      } else {
        setState(() {
          _list.addAll(value?.items ?? []);
        });
        if (value?.hasNext == false) {
          _refreshController.loadNoData();
        } else {
          _refreshController.loadComplete();
        }
      }
    }).onError((error, stackTrace) {
      _refreshController.refreshFailed();
    });
  }

  @override
  Widget build(BuildContext context) {
    var screenHeight = MediaQuery.of(context).size.height;
    return Container(
      height: screenHeight / 1.5,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 6, 16, Platform.isAndroid ? 20 : 32),
        child: Column(
          children: [
            Center(
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                width: 33,
                height: 4,
              ),
            ),
            Center(
              child: Text(
                  context.l10n().friend_list,
                  style:context.h10().copyWith(
                    height: 2.8,
                      color: context.cvColors().textFirst)),
            ),
            const SizedBox(height: 19),
            SizedBox(
              width: double.infinity,
              child: Stack(
                children: [
                  Text(context.l10n().friend_id, style: context.h8().copyWith(
                      color: context.cvColors().textThird,
                      fontWeight: MSXUIConstants.fontWeight400
                  )),
                  Positioned(
                    right: 0,
                    child: Text(
                        context.l10n().reg_time,
                        style: context.h8().copyWith(
                            color: context.cvColors().textThird,
                            fontWeight: MSXUIConstants.fontWeight400
                        )
                    ),
                  )
                ],
              ),
            ),
            Expanded(
                child: SmartRefresher(
                  controller: _refreshController,
                  enablePullUp: true,
                  enablePullDown: false,
                  onLoading: () {
                    ///加载更多
                    _getFriendList(isRefresh: false);
                  },
                  child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _list.isEmpty ? 1 : _list.length,
                      itemBuilder: (context, index) {
                        if (_list.isEmpty) {
                          return const MSXEmptyDataWidget();
                        }
                        var value = _list[index];
                        return Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          width: double.infinity,
                          child: Stack(
                            children: [
                              Text(value?.userId.toString() ?? "--",
                                  style: context.h3().copyWith(
                                      color: context.cvColors().textFirst
                                  )),
                              Positioned(
                                right: 0,
                                child: Text(
                                  DateFormat('yyyy/MM/dd').format(
                                      DateTime.fromMillisecondsSinceEpoch(
                                          value?.regTime?.toInt() ?? 0)),
                                  style: context.h3().copyWith(
                                      color: context.cvColors().textThird
                                  ),
                                ),
                              )
                            ],
                          ),
                        );
                      }),
                )),
          ],
        ),
      ),
    );
  }
}
