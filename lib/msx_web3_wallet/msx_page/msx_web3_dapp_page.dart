import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_dapp_search_page.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_empty_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_error_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_model/dapp_type_model.dart';

class MSXWeb3DappPage extends StatefulWidget {
  const MSXWeb3DappPage({super.key});

  @override
  State<MSXWeb3DappPage> createState() => MSX_Web3DappPageState();
}

class MSX_Web3DappPageState extends MSXWalletBaseState<MSXWeb3DappPage, DappController> {
  final testDAppUrl = "https://metamask.github.io/test-dapp/";
  final testDAppUrl2 = "https://opensea.io/";
  final testDAppUrl3 = "https://app.1inch.io/#/1/simple/swap/1:ETH";
  final testDappUrl4 = "https://pancakeswap.finance/";

  @override
  bool get wantKeepAlive => true;

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: "DApp",
      backIconShow: false,
      titleWidget: null,
    );
  }

  @override
  void onReady() {
    super.onReady();
    controller.getRecommendTypeListInit(context);
  }

  @override
  DappController createController() {
    return DappController();
  }

  @override
  Widget buildBody(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(18),
            ),
            height: 36,
            child: Row(
              children: [
                SvgPicture.asset(
                  MsximageAsset.assetSvgMsxThirdIcThirdPaySeach,
                  colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop),
                  width: MSXUIConstants.px_16,
                  height: MSXUIConstants.px_16,
                ).extStyle(margin: const EdgeInsets.fromLTRB(12, 10, 8, 10)),
                Text(
                  context.l10n().web3_dapp_search_placeholder,
                  style: context.font16().copyWith(color: context.cvColors().textDisable),
                )
              ],
            ),
          ).onTap(() {
            context.push(MSXWeb3WalletsRouters.web3WalletDAppSearch);
          }),
          GestureDetector(
            onTap: () => controller.fetchDappInfo(),
            child: Text(
              context.l10n().dapp_recommond,
              style: context
                  .font18()
                  .copyWith(color: context.cvColors().textFirst, fontWeight: MSXUIConstants.fontWeight600),
            ).extStyle(margin: const EdgeInsets.only(top: 16)),
          ),
          //
          Obx(() {
            return _buildLevelOneWidget();
          }),

          Obx(() {
            if (!controller.isTypeEmpty.value && !controller.isTypeError.value) {
              return Expanded(
                child: SmartRefresher(
                    enablePullUp: false,
                    enablePullDown: true,
                    onRefresh: () async {
                      // await controller.fetchDappInfo(needShowLoading: false);

                      if (controller.selectDappType.value == null ||
                          controller.selectDappType.value!.value == null ||
                          controller.selectDappType.value!.value! < 0) {
                        controller.getRecentModel(context, isPullRefresh: true);
                      } else {
                        await controller.getRecommendTypeList(controller.selectDappType.value);
                      }
                    },
                    controller: controller.refreshController,
                    child: _buildLevelTwoWidget()),
              );
            } else {
              return SizedBox();
            }
          })
        ],
      ),
    );
  }

  Widget _typeItem(int selectIndex) {
    return InkWell(
      onTap: () {
        controller.typeClickEvent(context, selectIndex);
      },
      child: Obx(() {
        return Container(
          padding: const EdgeInsets.only(left: 16, right: 16),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: !controller.dappSelectList[selectIndex].isSelect.value
                  ? Border.all(width: 0.4, color: context.cvColors().textDisable)
                  : null,
              color: controller.dappSelectList[selectIndex].isSelect.value ? context.cvColors().main : null),
          child: Center(
            child: Text(
              controller.dappSelectList[selectIndex].dappModel.name ?? "--",
              style: context.font16().copyWith(
                  color: controller.dappSelectList[selectIndex].isSelect.value
                      ? context.cvColors().white
                      : context.cvColors().textFirst),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildLevelOneWidget() {
    if (controller.isTypeError.value) {
      return MSXCommonListErrorWidget(
        onClick: () {
          controller.getRecommendTypeListInit(context, needLoading: true);
        },
      );
    } else if (controller.isTypeEmpty.value) {
      return Expanded(
          child: SmartRefresher(
        controller: controller.levelOneRefreshController,
        enablePullUp: false,
        enablePullDown: true,
        onRefresh: () async {
          await controller.getRecommendTypeListInit(context);
        },
        child: MSXCommonListEmptyWidget(),
      ));
    } else {
      return _buildLevelOneListView();
    }
  }

  Widget _buildLevelOneListView() {
    return Container(
      height: 66,
      padding: const EdgeInsets.only(top: 16, bottom: 16),
      child: Obx(() => ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: controller.dappSelectList.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, index) {
              return _typeItem(index);
            },
          )),
    );
  }

  Widget _buildLevelTwoWidget() {
    switch (controller.loadState.value) {
      case MSXLoadState.empty:
        return MSXCommonListEmptyWidget(
          emptyContent: controller.is60DayEmpty.value ? context.l10n().recent_emtpy_content : "",
          emptyTitle: "",
        );
      case MSXLoadState.error:
        return MSXCommonListErrorWidget(onClick: () {
          if (controller.selectDappType.value == null ||
              controller.selectDappType.value!.value == null ||
              controller.selectDappType.value!.value! < 0) {
            controller.getRecentModel(context);
          } else {
            controller.getRecommendTypeList(controller.selectDappType.value);
          }
        });
      case MSXLoadState.loading:
      case MSXLoadState.success:
      case MSXLoadState.loadingMore:
        return ListView.builder(
          itemCount: controller.dappTypeList.length,
          itemBuilder: (_, index) => _buildRowItem(controller.dappTypeList[index], index: index),
        );
    }
  }

  Widget _buildDAppItem(DappModel model) {
    return Column(
      children: [
        // Container(
        //   decoration: BoxDecoration(
        //     color: context.cvColors().bgThird,
        //     borderRadius: BorderRadius.circular(12),
        //     border: Border.all(
        //       width: 0.5,
        //       color: context.cvColors().black.withValues(alpha: 0.1),
        //     ),
        //   ),
        //   height: 75,
        //   width: 75,
        //   child: MSXJCNetWorkImage(model.icon??""),
        // ),
        MSXRoundedNetworkImage(
          context: context,
          imageUrl: model.icon,
          width: 75,
          height: 75,
          borderRadius: 12,
        ),
        SizedBox(height: 8),
        Text(
          model.name ?? "",
          textAlign: TextAlign.center,
          style: context
              .font12()
              .copyWith(color: context.cvColors().textFirst, fontWeight: MSXUIConstants.fontWeight500),
        ),
      ],
    ).onTap(() {
      var chain = MSXWeb3AccountService.ins.getCurrentChain();
      controller.openDapp(context, dAppModel: model, chainInfo: chain);
    });
  }

  Widget _buildRowItem(DappTypleListModel model, {required int index}) {
    return Container(
      padding: EdgeInsets.only(top: 10, bottom: 10),
      margin: EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          MSXRoundedNetworkImage(
            context: context,
            imageUrl: model.logo,
            width: 40,
            height: 40,
            borderRadius: 12,
            errorWidget: Image.asset(
              context.asset(MsximageAsset.assetPngMsxWeb3DappEmptyIcon),
              width: 40,
              height: 40,
              fit: BoxFit.cover,
            ),
            placeholder: Image.asset(
              context.asset(MsximageAsset.assetPngMsxWeb3DappEmptyIcon),
              width: 40,
              height: 40,
              fit: BoxFit.cover,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  model.name ?? "",
                  style: context
                      .font16()
                      .copyWith(color: context.cvColors().textFirst, fontWeight: MSXUIConstants.fontWeight500),
                ),
                const SizedBox(
                  width: 2,
                ),
                Text(model.intro ?? "",
                    style: context
                        .font11()
                        .copyWith(color: context.cvColors().textThird, fontWeight: MSXUIConstants.fontWeight400))
              ],
            ),
          )
        ],
      ).onTap(() {
        var chain = MSXWeb3AccountService.ins.getCurrentChain();
        var entity = DappModel(url: model.url ?? "", name: model.name ?? "", icon: model.logo ?? "");

        controller.saveDappDB(model: model);
        controller.openDapp(context, dAppModel: entity, chainInfo: chain,connectType: index == 0 ? MSXOpenDappType.hotlist.value : MSXOpenDappType.recommended.value);
      }),
    );
  }
}
