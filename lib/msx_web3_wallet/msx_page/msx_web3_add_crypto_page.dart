import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_crypto_detail_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_crypto_item_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_search_box_widget.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_wallets_verify_mnemonic_controller.dart';
import 'package:msx/generated/jc_assets.dart';

/**
 * 添加代币
 */
class MSXAddCrypto extends StatefulWidget {
  const MSXAddCrypto({super.key,required this.size});
  final int size;
  @override
  State<StatefulWidget> createState() {
    return MSXAddCryptoState();
  }
}

class MSXAddCryptoState
    extends MSXWalletBaseState<MSXAddCrypto, MSXWeb3WalletsVerifyMnemonicController> {
  final ScrollController _scrollController = ScrollController();
  bool _showFirstHeader = true;

  int size = 6;

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().add_coin,
    );
  }

  @override
  void onInit() {
    super.onInit();
    _scrollController.addListener(_handleScroll);
  }

  @override
  MSXWeb3WalletsVerifyMnemonicController createController() {
    return MSXWeb3WalletsVerifyMnemonicController();
  }


  void _handleScroll() {
    final double scrollOffset = _scrollController.offset;
    final double secondHeaderPosition = size * 64.0; // 每个item高度64

    setState(() {
      _showFirstHeader = scrollOffset < secondHeaderPosition;
    });
  }

  @override
  Widget buildBody(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        getSeachWidget(context),
        getCustomCrypto(context),
        Expanded(
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              if (_showFirstHeader)
                SliverPersistentHeader(
                  pinned: true,
                  delegate: MSXStickyHeaderDelegate(
                    height: 30,
                    child: Container(
                      color: context.cvColors().white,
                      padding: EdgeInsets.only(top: 10,bottom: 5),
                      alignment: Alignment.centerLeft,
                      child: Text(
                        context.l10n().had_add_coin,
                        style: context.font12().copyWith(color: context.cvColors().textThird),
                      ),
                    ),
                  ),
                ),
              SliverFixedExtentList(
                itemExtent: 64.0,
                delegate: SliverChildBuilderDelegate(
                      (BuildContext context, int index) {
                    //创建列表项
                    return getWidget(true);
                  },
                  childCount: size,
                ),
              ),
              // SliverToBoxAdapter(
              //   child:Text(
              //     '热门币种',
              //     style: context
              //         .font12()
              //         .copyWith(color: context.cvColors().textThird),
              //   ),
              // ),
              // 第二个Header（始终显示，并替换第一个Header）
              SliverPersistentHeader(
                pinned: true,
                delegate: MSXStickyHeaderDelegate(
                  height: 30,
                  child: Container(
                    color: context.cvColors().white,
                    padding: EdgeInsets.only(top: 10,bottom: 5),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      context.l10n().hot_coin,
                      style: context.font12().copyWith(color: context.cvColors().textThird),
                    ),
                  ),
                ),
              ),
              SliverFixedExtentList(
                itemExtent: 64.0,
                delegate: SliverChildBuilderDelegate(
                      (BuildContext context, int index) {
                    //创建列表项
                    return getWidget(true);
                  },
                  childCount: 22,
                ),
              ),
            ],

          ),
        )
      ],
    ).intoPadding(padding: const EdgeInsets.only(left: 20, right: 20));
  }

  /**
    * 搜索控件
    */
  Widget getSeachWidget(BuildContext context) {
    return Container(
      height: 36,
      child: MSXSearchBoxWidget(
        hintText: context.l10n().jc_search,
        onEditingComplete: (value) {},
        onCleanComplete: (value) {},
      ),
    );
  }

  /**
    * 自定义代币
    */
  Widget getCustomCrypto(BuildContext context) {
    return InkWell(
      onTap: () {
        // context.push(MSXWeb3WalletsRouters.WEB3_CUSTOM_CRYPTO);
        showCryptoDetailDialog(context,(){

        });
      },
      child: SizedBox(
        height: 52.0,
        child: Row(
          children: [
            SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxWeb3IcWeb3TradeAddCrypto)),
            SizedBox(
              width: 8,
            ),
            Expanded(child: Text(context.l10n().self_coin)),
            SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxWeb3IcWeb3TradeArrowRight))
          ],
        ),
      ),
    );
  }

  List<Widget> getCryptoList() {
    List<Widget> widgets = [];
    for(int i = 0;i<widget.size;i++){
      widgets.add(getWidget(true));
    }


    return widgets;
  }

  Widget getWidget(dynamic select) {
    return InkWell(
      onTap: () {
        context.push(MSXWeb3WalletsRouters.WEB3_CUSTOM_CRYPTO);
      },
      child: MSXCryptoItemWidget(
        showRigtIcon: true,
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}

class MSXStickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;

  MSXStickyHeaderDelegate({required this.child, required this.height});

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return SizedBox.expand(child: child);
  }

  @override
  double get maxExtent => height;

  @override
  double get minExtent => height;

  @override
  bool shouldRebuild(covariant MSXStickyHeaderDelegate oldDelegate) {
    return oldDelegate.child != child || oldDelegate.height != height;
  }
}