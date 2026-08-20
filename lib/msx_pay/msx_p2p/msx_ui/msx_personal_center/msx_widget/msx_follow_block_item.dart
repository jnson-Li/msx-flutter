import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_quota/msx_widgets/msx_quota_shimmer_widget.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_cexpay_c2c_person_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';

class MSXFollowBlockItem extends StatefulWidget {
  final int type;

  const MSXFollowBlockItem({super.key, required this.type});

  @override
  State<StatefulWidget> createState() {
    return MSX_FollowBlockState();
  }
}

class MSX_FollowBlockState extends State<MSXFollowBlockItem> {
  int pageNo = 1;
  int pageCount = 20;
  bool _hasNext = true;
  bool _isWaitting = true;
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);
  List<MSXItems?> _mFollowBlockLists = [];

  @override
  void initState() {
    super.initState();
    requestFollowAndBlockList();
  }

  void requestFollowAndBlockList() {
    MSXP2pRepository()
        .getFollowAndBlockList(widget.type, pageNo, pageCount)
        .then((values) {
      _refreshController.refreshCompleted();
      _refreshController.loadComplete();
      _isWaitting = false;
      if (values != null) {
        setState(() {
          _hasNext = (values.totalCount ?? 0) > (pageNo * pageCount);
          _mFollowBlockLists.addAll(values.items!);
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SmartRefresher(
        controller: _refreshController,
        enablePullUp: _hasNext,
        enablePullDown: true,
        onRefresh: () {
          pageNo = 1;
          _mFollowBlockLists.clear();
          requestFollowAndBlockList();
        },
        onLoading: () {
          pageNo++;
          requestFollowAndBlockList();
        },
        child: _isWaitting
            ? const MSXQuotaShimmerWidget()
            : (_mFollowBlockLists.isEmptyOrNull)
                ? const MSXEmptyDataWidget()
                : ListView.separated(
                    itemCount: _mFollowBlockLists.length,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemBuilder: (BuildContext context, int index) {
                      return _recordItem(index);
                    },
                    separatorBuilder: (BuildContext context, int index) =>
                        MSXCommonDividerLine(
                            color: context.cvColors().divideSecondLine),
                  ));
  }

  ///jucard 记录子项
  Widget _recordItem(int index) {
    var model = _mFollowBlockLists[index];
    return Column(
      children: [
        Container(
          height: MSXUIConstants.px_68,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              InkWell(
                 onTap:(){
                   _startShopDetail(model);

                 },
                child: Container(
                  height: 28,
                  width: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.cvColors().textFirst,
                  ),
                  child: Center(
                    child: Text(
                      model?.merchantName?.substring(0, 1) ?? '',
                      style: context.cvColors().iconWhiteBlackBg.s14W500,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 12,
              ),
              InkWell(
                onTap: (){
                  _startShopDetail(model);
                },
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.6),
                  child: AutoSizeText(
                    minFontSize: 8,
                    maxLines: 1,
                    model?.merchantName ?? '',
                    style: context.cvColors().textFirst.s14W500,
                  ),
                ),
              ),
              SizedBox(
                width: 4,
              ),
              SvgPicture.asset(context.asset(
                  MsximageAsset.assetSvgMsxP2pBusinessAuthentication,
                  noDark: true)),
              Expanded(child: Container()),
              InkWell(
                onTap: () {
                  _handlerFollowAndBlock(index);
                },
                child: Container(
                  height: 24,
                  width: 66,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(1000),
                      color: (model?.state == 0 )?context.cvColors().bgInversePrimary:context.cvColors().bgSecond),
                  child: AutoSizeText(
                    widget.type == 1
                        ? ((model?.state == 1 )? context.l10n().jupay_c2c_cancle_follow: context.l10n().jupay_c2c_follow)
                        : ((model?.state == 2) ? context.l10n().jupay_c2c_cancle_block :context.l10n().jupay_c2c_block),
                    maxLines: 1,
                    minFontSize: 8,
                    style:(model?.state == 0 )? context.cvColors().textFirstWhiteBlack.s12W400:context.cvColors().textFirst.s12W400,
                  ),
                ),
              ),
            ],
          ).intoPadding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 20)),
        ),
        MSXCommonDividerLine(
          lineHeight: 0.5,
          color: context.cvColors().borderSubtle,
        )
      ],
    );
  }

  void _handlerFollowAndBlock(int index) {
    if (widget.type == 1) {
      MSXLoading.show();
      MSXP2pRepository()
          .actionFollowAndBlock((_mFollowBlockLists[index]?.state) == 1 ? 0 : 1,
              '${_mFollowBlockLists[index]?.merchantId}')
          .then((value) {
        MSXLoading.dismiss();
        setState(() {
          if (value ?? false) {
            if ((_mFollowBlockLists[index]?.state) == 1) {
              _mFollowBlockLists[index]?.state = 0;
            } else {
              _mFollowBlockLists[index]?.state = 1;
            }
          }
        });
      });
    } else {
      if ((_mFollowBlockLists[index]?.state) == 2) {
        _handlerBlock(index);
        return;
      }
      showBasicDialog(
          context: context,
          title: context.l10n().jupay_c2c_block_user,
          content: context.l10n().jupay_c2c_block_user_content,
          negativeText: context.l10n().cancel,
          positiveText: context.l10n().confirm,
          positiveOnPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
            _handlerBlock(index);
          });
    }
  }

  void _handlerBlock(int index) {
    MSXLoading.show();
    MSXP2pRepository()
        .actionFollowAndBlock((_mFollowBlockLists[index]?.state) == 2 ? 0 : 2,
            '${_mFollowBlockLists[index]?.merchantId}')
        .then((value) {
      MSXLoading.dismiss();
      if (value ?? false) {
        setState(() {
          if ((_mFollowBlockLists[index]?.state) == 2) {
            _mFollowBlockLists[index]?.state = 0;
          } else {
            _mFollowBlockLists[index]?.state = 2;
          }
        });
      }
    });
    return;
  }

  void _startShopDetail(MSXItems? model){
    if (!MSXUserInfoManager().isLogin()) {
      pushToLogin();
      return;
    }
    //to商家主页page
    MSXP2pRouters.startP2PBusinessCenter(context,
        businessId:'${ model?.merchantId}',market: '');
  }
}
