import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_quota/msx_widgets/msx_spot_quota.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_personal_center/msx_widget/msx_follow_block_item.dart';

class MSXFollowBlockListPage extends StatefulWidget {
  const MSXFollowBlockListPage({
    super.key,
  });

  @override
  State<StatefulWidget> createState() {
    return MSX_FollowBlockListState();
  }

}
class MSX_FollowBlockListState extends State<MSXFollowBlockListPage>{
  List<MSXQuotaItemModel>? tabList;
  List<Widget> capitalPages = [];

  @override
  Widget build(BuildContext context) {
    initDatas();
    return Scaffold(
      appBar: MSXJCAppBar(title:context.l10n().jupay_c2c_follow_and_block,),
      body: _FollowBlockBody(),
    );
  }
  void initDatas(){
    capitalPages = [
      MSXFollowBlockItem(type: 1,),
      MSXFollowBlockItem(type: 2,),
    ];
    tabList = [
      MSXQuotaItemModel(name: context.l10n().jupay_c2c_follow_list),
      MSXQuotaItemModel(name: context.l10n().jupay_c2c_block_list),
    ];
  }
  Widget _FollowBlockBody() {
    return MSXSpotQuota(tabs: tabList??[], pages: capitalPages, index: 0,isShowBottomLine: true);
  }
}