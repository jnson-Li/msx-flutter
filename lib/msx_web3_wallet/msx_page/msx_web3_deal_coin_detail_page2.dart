import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:flutter_sticky_header/flutter_sticky_header.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar_with_logo.dart';
import 'package:msx/msx_widgets/msx_hover_refresh_widget.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_deal_coin_detail_controller2.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_common_self_widget_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_model/single_coin_deal_record_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_deal_record_entity.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_select_token_info_entity.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_setups_wallet_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_single_deal_coin_item_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_web3_loading_widget.dart';

class MSXWeb3DealCoinDetailPage2 extends StatefulWidget {
  const MSXWeb3DealCoinDetailPage2({super.key, required this.model});

  final MSXSelectTokenInfo model;

  @override
  State<MSXWeb3DealCoinDetailPage2> createState() =>
      MSX_Web3DealCoinDetailPage2State();
}

class MSX_Web3DealCoinDetailPage2State extends MSXWalletBaseState<
    MSXWeb3DealCoinDetailPage2, MSXDealCoinDetailController2> {
  final ScrollController _scrollController = ScrollController();

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBarWithLogo(
      logoTitle: widget.model.tokenModel.symbol,
      logoImg: widget.model.tokenModel.icon,
    );
  }

  @override
  void onInit() {
    super.onInit();
    _scrollController.addListener(_scrollListener);
  }

  void _scrollListener() {
    if (_scrollController.position.pixels ==
        _scrollController.position.maxScrollExtent) {
      controller.getSingleTokenData(
        context: context,
        chainId: widget.model.tokenModel.chainId.toString(),
        address: widget.model.address,
        contractAddress: widget.model.tokenModel.contractAddress ?? "",
        isLoadMore: true,
      );
    }
  }

  @override
  void onReady() {
    super.onReady();
    controller.getSingleTokenData(
      context: context,
      chainId: widget.model.tokenModel.chainId.toString(),
      address: widget.model.address,
      contractAddress: widget.model.tokenModel.contractAddress ?? "",
      isShowLoading: true,
    );
    controller.checkSupportSwap(widget.model);
  }

  @override
  Widget buildBody(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20),
      child: Column(
        children: [
          const SizedBox(
            height: 20,
          ),
          _stickHeader(),
          const SizedBox(
            height: 30,
          ),
          Expanded(child: Obx(() {
            return _buildContent();
          })),
          _toBrowserWidget(),
        ],
      ),
    );
  }

  Widget _buildContent() {
    switch (controller.loadState.value) {
      case MSXLoadState2.loading:
        MSXLoading.show();
        return _buildLoadingView();
      case MSXLoadState2.empty:
        MSXLoading.dismiss();
        return emptyWidget();
      case MSXLoadState2.error:
        MSXLoading.dismiss();
        return _buildErrorView();
      case MSXLoadState2.refresh:
      case MSXLoadState2.loadFail:
      case MSXLoadState2.success:
      case MSXLoadState2.loadingMore:
        MSXLoading.dismiss();
        return _buildListView();
    }
  }

  Widget _buildListView() {
    return MSXAppHoverRefreshWidget(
        child: SmartRefresher(
            controller: controller.refreshController,
            enablePullUp: false,
            enablePullDown: true,
            onRefresh: () async {
              await controller.getSingleTokenData(
                context: context,
                chainId: widget.model.tokenModel.chainId.toString(),
                address: widget.model.address,
                contractAddress: widget.model.tokenModel.contractAddress ?? "",
                isRefresh: true,
              );
              controller.refreshController.refreshCompleted();
            },
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                for (int i = 0; i < controller.allData.length; i++)
                  SliverStickyHeader(
                    header: _buildHeader(controller.allData[i]['type']),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        if (index < controller.allData[i]['items'].length) {
                          final isLastItem = index ==
                              controller.allData[i]['items'].length - 1;
                          final isLastGroup =
                              i == controller.allData.length - 1;

                          return Column(
                            children: [
                              _buildItem(controller.allData[i]['items'][index]),
                              if (isLastItem && !isLastGroup)
                                Container(
                                  margin: const EdgeInsets.only(
                                      top: 20, bottom: 20),
                                  height: 0.5,
                                  color: context.cvColors().divideSecondLine,
                                ),
                            ],
                          );
                        }
                        // 加载更多项（只在最后一组显示）
                        else if (i == controller.allData.length - 1) {
                          return controller.loading.value
                              ? _buildLoader()
                              : _buildLoadMorePrompt();
                        }
                        return null;
                      },
                          // childCount: controller.allData[i]['items'].length,

                          // childCount: (controller.allData[i]['items'].isNotEmpty &&
                          //     controller.allData[i]['items'].length < 20)
                          //     ? controller.allData[i]['items'].length
                          //     : controller.allData[i]['items'].length +
                          //     ((i == controller.allData.length - 1 && controller.hasMore.value) ? 1 : 0),

                          childCount: controller.hasMore.value
                              ? controller.allData[i]['items'].length + 1
                              : controller.allData[i]['items'].length),
                    ),
                  ),
              ],
            )));
  }

  Widget _buildLoader() {
    return Padding(
      padding: EdgeInsets.only(top: 20, bottom: 30),
      child: Center(
          child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            context.l10n().refresh_loading,
            style: context
                .font12()
                .copyWith(color: context.cvColors().textThird),
          ),
          const SizedBox(
            width: 5,
          ),
          MSXWeb3LoadingWidget(),
        ],
      )),
    );
  }

  Widget _buildLoadingView() {
    return Center(child: SizedBox());
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            MsximageAsset.assetSvgMsxWeb3IcWeb3Error,
            width: 100,
            height: 100,
          ),
          Text(
            context.l10n().load_error,
            style: context.color3Size12(),
          ),
          const SizedBox(
            height: 32,
          ),
          InkWell(
            onTap: controller.isPullRefresh,
            child: Container(
              padding: const EdgeInsets.only(
                  left: 40, right: 40, top: 10, bottom: 10),
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                context.l10n().reload_again,
                style: context.font15(),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildLoadMorePrompt() {
    return Padding(
      padding: EdgeInsets.all(16),
      child: Center(
          child: Text(context.l10n().pull_up_load_more,
              style: context
                  .font12()
                  .copyWith(color: context.cvColors().textThird))),
    );
  }

  Widget emptyWidget() {
    return Column(
      children: [
        const SizedBox(
          height: 120,
        ),
        SvgPicture.asset(
          MsximageAsset.assetSvgMsxWalletsWeb3EmptyList,
          width: 88,
          height: 88,
        ),
        Text(
          context.l10n().has_not_deal,
          style:
              context.font14().copyWith(color: context.cvColors().textThird),
        ),
        const SizedBox(
          height: 12,
        ),
        Container(
          padding: EdgeInsets.only(left: 20, right: 20),
          child: Text(
            context.l10n().had_not_deal_content,
            textAlign: TextAlign.center,
            style: context
                .font14()
                .copyWith(color: context.cvColors().textThird),
          ),
        ),
      ],
    );
  }

  Widget _stickHeader() {
    final width = MediaQuery.sizeOf(context).width;
    double itemSpace = width <= 360 ? 50.0 : 70.0;
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          MSXNumberUtils.commonAmountFormatNumber(
              input: widget.model.tokenModel.amount, decimalDigits: 8),
          style: context.font30().copyWith(fontWeight: MSXFontWeightXT.w700),
        ),
        const SizedBox(
          height: 10,
        ),
        Text(
          "\$${MSXNumberUtils.formatPriceAmount(widget.model.tokenModel.usdtAmount)}",
          style: context.font14().copyWith(
                color: context.cvColors().textThird,
              ),
        ),
        const SizedBox(
          height: 50,
        ),
        Obx(
          () => Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: (width - itemSpace * 2) /
                            (controller.isSupportSwap.value ? 3.0 : 2.0)),
                    child: newButtonWidget(0)),
                SizedBox(
                  width: itemSpace,
                ),
                ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: (width - itemSpace * 2) /
                            (controller.isSupportSwap.value ? 3.0 : 2.0)),
                    child: newButtonWidget(1)),
                if (controller.isSupportSwap.value) ...[
                  SizedBox(
                    width: itemSpace,
                  ),
                  ConstrainedBox(
                      constraints: BoxConstraints(
                          maxWidth: (width - itemSpace * 2) / 3.0),
                      child: newButtonWidget(2)),
                ]
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget newButtonWidget(int type) {
    if (type == 0) {
      return InkWell(
        onTap: () {
          MSXWeb3EventsTrackUtil.trackTransferStart(
              entry_point: MSXWeb3TransferEntryPoint.asset_detail_page);

          context.push(MSXWeb3WalletsRouters.WEB3_SEND_CRYPTO, extra: {
            MSXWeb3WalletsRouters.TOKEN_INFO:
                widget.model.tokenModel.contractAddress,
            MSXWeb3WalletsRouters.ENTRY_POINT:
                MSXWeb3TransferEntryPoint.asset_detail_page.value,
            MSXWeb3WalletsRouters.TOKEN_PRICE:
                widget.model.tokenModel.usdtPrice ?? '',
          });
        },
        child: btnWidget(
            imgPath: MsximageAsset.assetSvgMsxWeb3SendImg, txt: context.l10n().send),
      );
    } else if (type == 1) {
      return InkWell(
        onTap: () {
          MSXWeb3AccountService.ins.isBackUp().then((value) {
            if (!value) {
              showUnSetUpProcess();
            } else {
              context.push(MSXWeb3WalletsRouters.WEB3_RECEVER_CRYPTO);
            }
          });
        },
        child: btnWidget(
            imgPath: MsximageAsset.assetSvgMsxWeb3ReceiveImg,
            txt: context.l10n().receive),
      );
    } else {
      return InkWell(
        onTap: () {
          MSXWeb3AccountService.ins.isBackUp().then((value) {
            if (!value) {
              showUnSetUpProcess();
            } else {
              // 去swap
              controller.pushSwapPage(context: context);
            }
          });
        },
        child: btnWidget(
            imgPath: MsximageAsset.assetSvgMsxWeb3ExchangeImg,
            txt: context.l10n().exchange),
      );
    }
  }

  Widget btnWidget({required String imgPath, required String txt}) {
    return Column(
      children: [
        SvgPicture.asset(
          width: 48,
          height: 48,
          context.asset(imgPath, noDark: true),
        ),
        const SizedBox(
          height: 5,
        ),
        Text(txt, textAlign: TextAlign.center, style: context.font14())
      ],
    );
  }

  Widget _buildHeader(String title) {
    return Container(
      height: 20,
      color: context.cvColors().bgFirst,
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: context.font12().copyWith(color: context.cvColors().textFirst),
      ),
    );
  }

  Widget _buildItem(Web3DealRecordDataList item) {
    return MSXSingleDealCoinItemWidget(
      entity: item,
      chainInfo: widget.model.chainInfo,
      itemClickCallback: () {
        context.push(MSXWeb3WalletsRouters.WEB3_DEAL_DETAIL, extra: {
          MSXWeb3WalletsRouters.SELECT_DEAL_DATA: item,
          MSXWeb3WalletsRouters.CHAIN_LINE_INFO: widget.model.chainInfo
        });
      },
    );
  }

  Widget _toBrowserWidget() {
    return Center(
      child: Container(
          margin: const EdgeInsets.symmetric(
            horizontal: 28,
            vertical: 18,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            border: Border.all(
              color: context.cvColors().textThird,
              width: 1.0,
            ),
          ),
          child: InkWell(
            onTap: () {
              if (widget.model.chainInfo != null &&
                  widget.model.chainInfo!.chain.isNotEmpty) {
                MSXChainService.ins.openChainBrowserWithContract(
                    contractAddress:
                        widget.model.tokenModel.contractAddress ?? "",
                    chain: widget.model.chainInfo!.chain,
                    context: context);
              } else {
                XCMToast.error(context.l10n().error_address);
              }
            },
            child: Text(
              context.l10n().go_to_browser,
              style: context.font14(),
            ),
          )),
    );
  }

  //没备份展示备份逻辑
  void showUnSetUpProcess() {
    showBackupWalletWidget(context, toBackup: () {
      Navigator.pop(context);
      inputPswAndNext();
    });
  }

  //输入密码，和进入下一步
  void inputPswAndNext() {
    MSXWeb3AccountService.ins.getPwd(context).then((psw) {
      MSXCommonUtils.toNext(context, controller.chainType.value, psw,
          isBackups: true);
    });
  }

  @override
  MSXDealCoinDetailController2 createController() {
    return MSXDealCoinDetailController2();
  }
}
