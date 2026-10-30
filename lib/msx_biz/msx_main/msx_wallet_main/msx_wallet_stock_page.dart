import 'dart:async';

import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_stock_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_financial_tab_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_search_box_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_functions_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_head_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:msx/msx_untils/msx_help_center.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_placeholder_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_track/msx_wallet_main_tracker.dart';

/// 股票
class MSXWalletStockPage extends ConsumerStatefulWidget {
  const MSXWalletStockPage({Key? key}) : super(key: key);

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXWalletStockState();
}

class MSXWalletStockState extends ConsumerState<MSXWalletStockPage>
    with SingleTickerProviderStateMixin {
  final MSXWalletStockController _mController =
      Get.find<MSXWalletStockController>();
  late TabController _tabController;
  StreamSubscription? _loginStatusSubscription;
  var transferAble = true; // 划转功能是否可用

  /// 页面可见时间戳
  int? _visibleTimestamp;

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  @override
  void initState() {
    super.initState();
    getStockTransferConfig();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _mController.tabIndex.value = _tabController.index;
      });
    });
    _loginStatusSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        _mController.onRefresh();
      } else {
        setState(() {
          _mController.clearData();
        });
      }
    });
  }

  @override
  void dispose() {
    _loginStatusSubscription?.cancel();
    super.dispose();
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXWalletMainTracker.trackWalletStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        subTab: 'Equity',
      );
      _visibleTimestamp = null;
    }
  }

  /// 上报加载时长
  void _trackLoadTime() {
    if (_mController.isWaitingLoad.value) return;
    if (!_hasReportedLoadTime && _visibleTimestamp != null) {
      _hasReportedLoadTime = true;
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      MSXWalletMainTracker.trackWalletLoadTime(
        subTab: 'Equity',
        loadTimeDiff: loadTimeDiff,
      );
    }
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        break;
      case LifecycleEvent.active:
        _mController.onRefresh();
        break;
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    final next = ref.watch(coinCovertDataProvider);
    if (next != _mController.blanceModel.value.coinCovert.value) {
      if (_mController.blanceModel.value.coinCovert.value.isNotEmpty) {
        _mController.blanceModel.value.coinCovert.value = next;
        _mController.onRefresh();
      } else {
        _mController.blanceModel.value.coinCovert.value = next;
      }
    }
    final fiatNext = ref.watch(fiatConvertProvider);
    if (fiatNext != _mController.blanceModel.value.fiatConvert.value) {
      if (_mController.blanceModel.value.fiatConvert.value.isNotEmpty) {
        _mController.blanceModel.value.fiatConvert.value = fiatNext;
        _mController.onRefresh();
      } else {
        _mController.blanceModel.value.fiatConvert.value = fiatNext;
      }
    }
    return ChildPageLifecycleWrapper(
      index: MSXWalletTabHelper.walletTypeToIndex(WALLET_STOCK),
      wantKeepAlive: true,
      onLifecycleEvent: _onLifecycleEvent,
      child: Obx(() {
        _trackLoadTime();
        return buildBody();
      }),
    );
  }

  Widget buildBody() {
    var toolbarHeight =
        kToolbarHeight + MediaQuery.of(context).viewPadding.bottom;
    var viewBottom = MediaQuery.viewInsetsOf(context).bottom;
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: _mController.isWaitingLoad.value
          ? const MSXWalletShimmerWidget(
              rowNum: 4,
              type: 2,
            )
          : SmartRefresher(
              controller: _mController.refreshController,
              enablePullUp: false,
              enablePullDown: true,
              onRefresh: () {
                _mController.onRefresh();
              },
              child: CustomScrollView(slivers: <Widget>[
                SliverToBoxAdapter(
                  child: Column(
                    children: <Widget>[
                      if (_mController.topTopState.value == 1)
                        _quickStartBuilder(context),
                      if (_mController.topTopState.value == 2)
                        _appDownloadBuilder(context),
                      _headerBuilder(context),
                      _tabSearchBuilder(),
                      const SizedBox(
                        height: MSXUIConstants.px_8,
                      )
                    ],
                  ),
                ),
                _getStockListBody(_mController.tabIndex.value == 0
                    ? _mController.hkHoldingObs
                    : _mController.usHoldingObs),
              ]),
            ).marginOnly(
              bottom: viewBottom > toolbarHeight
                  ? viewBottom - toolbarHeight
                  : viewBottom),
    );
  }

  ///头部区域
  Widget _headerBuilder(BuildContext context) {
    return Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MSXWalletHeadWidget(
            type: WALLET_STOCK,
            jubitWalletBalanceModel: _mController.blanceModel.value,
            changeAssetStatus: () {
              _mController.settingStatus();
            },
          ),
          const SizedBox(
            height: MSXUIConstants.px_12,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Expanded(
                child: _assetsInfoWidget(
                    'USDT${context.l10n().wallet_available_balance}',
                    _mController.usAvailableAmountLabel.value),
              ),
              Expanded(
                child: _assetsInfoWidget('USDT${context.l10n().freeze}',
                    _mController.usFrozenAmountLabel.value),
              ),
              Expanded(
                child: _assetsInfoWidget('USDT${context.l10n().can_convert}',
                    _mController.usConvertAmountLabel.value),
              ),
              // ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Expanded(
                child: _assetsInfoWidget(
                    'HKDJ${context.l10n().wallet_available_balance}',
                    _mController.hkAvailableAmountLabel.value),
              ),
              Expanded(
                child: _assetsInfoWidget('HKDJ${context.l10n().freeze}',
                    _mController.hkFrozenAmountLabel.value),
              ),
              Expanded(
                child: _assetsInfoWidget('HKDJ${context.l10n().can_convert}',
                    _mController.hkConvertAmountLabel.value),
              ),
              // ),
            ],
          ),
          MSXWalletFunctionsWidget(
            type: WALLET_STOCK,
            able: transferAble,
          ),
          MSXCommonDividerLine( color: context.cvColors().borderSubtle),
        ]);
  }

  /// 左侧tab/右侧搜索
  Widget _tabSearchBuilder() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
            child: MSXWalletTabWidget(
          tabController: _tabController,
          tabs: [context.l10n().stock_hk, context.l10n().stock_us],
        )),
        MSXWalletSearchBoxWidget(
          hintText: context.l10n().jc_search,
          onEditingComplete: _mController.searchCoin,
          onCleanComplete: _mController.clearCoin,
        ).marginOnly(top: MSXUIConstants.px_10)
      ],
    ).paddingOnly(right: MSXUIConstants.commonPageMarginPro);
  }

  /// 可用余额/冻结/可兑换
  Widget _assetsInfoWidget(String title, String amount,
      {alignment = CrossAxisAlignment.start}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: alignment,
      children: [
        Text(title, style: context.cvColors().textThird.s12W400),
        const SizedBox(
          height: MSXUIConstants.px_4,
        ),
        Text(
          amount,
          style: context.cvColors().textFirst.s14W500,
        ),
      ],
    ).intoPadding(
        padding: const EdgeInsets.only(
            left: MSXUIConstants.commonPageMarginPro,
            bottom: MSXUIConstants.commonPageMarginPro));
  }

  /// 股票持仓列表
  Widget _getStockListBody(List<MSXStockHoldingItemViewData> list) {
    if (list.isEmpty) {
      return SliverToBoxAdapter(
        child: MSXEmptyDataWidget(
          top: 60,
          bottom: 60,
          icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
        ),
      );
    } else {
      return SliverList(
        delegate: SliverChildBuilderDelegate(
          (BuildContext context, int index) {
            return _itemBuilder(list[index]);
          },
          childCount: list.length,
        ),
      );
    }
  }

  /// 股票持仓条目
  Widget _itemBuilder(MSXStockHoldingItemViewData item) {
    var isShowAsset = _mController.blanceModel.value.isShowAsset.value;
    return Column(children: [
      Column(
        children: [
          // 第一行 股票基本信息
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Flexible(
                          child: Text(item.name,
                              softWrap: true,
                              maxLines: 2,
                              style: context
                                  .cvColors()
                                  .textFirst
                                  .s16W500
                                  .copyWith(height: 1.2))),
                      const SizedBox(width: MSXUIConstants.px_4),
                      if (item.pledgable)
                        Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: MSXUIConstants.px_4,
                                vertical: MSXUIConstants.px_2),
                            decoration: BoxDecoration(
                                color: context
                                    .cvColors()
                                    .textSuccess
                                    .withValues(alpha: 0.08),
                                borderRadius:
                                    BorderRadius.circular(MSXUIConstants.px_4)),
                            child: Text(context.l10n().can_stack,
                                style: context
                                    .cvColors()
                                    .textSuccess
                                    .s10W500
                                    .copyWith(height: 1.2))),
                    ],
                  ),
                  const SizedBox(height: MSXUIConstants.px_2),
                  Text(item.symbol,
                      style: context.cvColors().textThird.s12W400),
                ],
              )),
              const SizedBox(width: MSXUIConstants.px_12),
              Text(isShowAsset ? item.position : getHideAssetText(),
                  style: context.cvColors().textFirst.s16W500)
            ],
          ).paddingSymmetric(horizontal: MSXUIConstants.commonPageMarginPro),
          const SizedBox(
            height: MSXUIConstants.px_16,
          ),
          // 第二行 可用/质押/冻结信息
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: _assetsInfoWidget(context.l10n().available,
                    isShowAsset ? item.available : getHideAssetText()),
              ),
              Expanded(
                child: _assetsInfoWidget(context.l10n().pledged,
                    isShowAsset ? item.pledged : getHideAssetText()),
              ),
              Expanded(
                child: _assetsInfoWidget(context.l10n().frozen,
                    isShowAsset ? item.frozen : getHideAssetText(),
                    alignment: CrossAxisAlignment.end),
              ),
              // ),
            ],
          ).paddingOnly(right: MSXUIConstants.commonPageMarginPro),
        ],
      ).onTap(() {
        context.push(MSXWalletMainRouters.walletStockBillPagePath, extra: item);
      }),
      // 第三行 动作按钮
      Row(
        children: [
          Expanded(
              child: Container(
                  height: MSXUIConstants.px_40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(1000),
                    border: Border.all(
                        width: MSXUIConstants.px_1,
                        color: context.cvColors().borderStrong),
                  ),
                  child: Center(
                    child: Text(
                      context.l10n().home_trade,
                      style: context.cvColors().textFirst.s14W500,
                    ),
                  )).onTap(() {
            // 跳转交易
            pushToStockTrade(symbol: item.symbolRow);
          })),
          if (item.pledgable) const SizedBox(width: MSXUIConstants.px_12),
          if (item.pledgable)
            Expanded(
                child: Container(
                    height: MSXUIConstants.px_40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(1000),
                      border: Border.all(
                          width: MSXUIConstants.px_1,
                          color: context.cvColors().borderStrong),
                    ),
                    child: Center(
                      child: Text(
                        context.l10n().finance_stake,
                        style: context.cvColors().textFirst.s14W500,
                      ),
                    )).onTap(() {
              XCMToast.message(context.l10n().coming_soon);
            })),
        ],
      ).marginSymmetric(horizontal: MSXUIConstants.commonPageMarginPro)
    ]).paddingSymmetric(vertical: MSXUIConstants.px_12);
  }

  /// 首次引导快速开始
  Widget _quickStartBuilder(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(
          top: MSXUIConstants.commonPageMarginPro,
          left: MSXUIConstants.commonPageMarginPro,
          right: MSXUIConstants.commonPageMarginPro),
      padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.px_8, vertical: MSXUIConstants.px_9),
      decoration: BoxDecoration(
          color: context.cvColors().textSuccess.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(MSXUIConstants.px_8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SvgPicture.asset(
            context.assetNoDark(MsximageAsset.assetSvgMsxWalletsWalletQuickStart),
            width: MSXUIConstants.px_18,
            height: MSXUIConstants.px_18,
          ),
          const SizedBox(width: MSXUIConstants.px_6),
          Expanded(
              child: Text(
            context.l10n().stock_qucik_start,
            style: context.cvColors().textFirst.s12W400,
          )),
          const SizedBox(width: MSXUIConstants.px_8),
          SvgPicture.asset(
              context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonArrowRight),
              colorFilter: ColorFilter.mode(
                  context.cvColors().textThird, BlendMode.srcIn))
        ],
      ),
    ).onTap(() {
      final url =
          MSXHelpCenter.getZendeskPathUrlWith(MSXHelpCenter.stockQuickStart);
      pushToWebView(url: url);
    });
  }

  /// 三方应用下载引导
  Widget _appDownloadBuilder(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(
          top: MSXUIConstants.commonPageMarginPro,
          left: MSXUIConstants.commonPageMarginPro,
          right: MSXUIConstants.commonPageMarginPro),
      padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.px_12, vertical: MSXUIConstants.px_8),
      decoration: BoxDecoration(
          color: context.cvColors().bgOrange,
          borderRadius: BorderRadius.circular(MSXUIConstants.px_8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(
            context.assetNoDark(MsximageAsset.assetSvgMsxIconsTipsOrange),
            width: MSXUIConstants.px_16,
            height: MSXUIConstants.px_16,
          ),
          const SizedBox(width: MSXUIConstants.px_8),
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                // '开户成功后，您也可登录券商官方App，随时查看行情与交易股票。',
                _mController.downloadTip.value,
                style: context
                    .cvColors()
                    .textFirst
                    .s12W400
                    .copyWith(height: 1.2),
              ),
              const SizedBox(height: MSXUIConstants.px_9),
              Row(
                children: [
                  Text(
                    context.l10n().stock_download_app,
                    style: context
                        .cvColors()
                        .textFirst
                        .s14W500
                        .copyWith(height: 1),
                  ),
                  const SizedBox(width: MSXUIConstants.px_4),
                  SvgPicture.asset(
                      context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonArrowRight),
                      width: MSXUIConstants.px_14,
                      height: MSXUIConstants.px_14,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcIn))
                ],
              ).onTap(() {
                // 跳转APP下载页
                Uri uri = Uri.parse(_mController.downloadUrl);
                canLaunchUrl(uri).then((can) {
                  if (can) {
                    launchUrl(uri);
                  } else {
                    launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                });
              })
            ],
          )),
        ],
      ),
    );
  }

  /// 获取白名单状态
  /// 如果白名单以开启并且用户不在白名单内，则给用户弹申请白名单提示
  void getStockTransferConfig() async {
    if (MSXUserInfoManager().isLogin()) {
      await MSXStocksApi.getStockTransferLimit().then((value) {
        if (mounted) {
          if (value?.isNonWhiteListUsers ?? false) {
            transferAble = false;
            XCMToast.message(context.l10n().transfer_not_available);
            showBasicDialog(
              context: context,
              title: context.l10n().stock_apply_white_list_title,
              content: context.l10n().stock_apply_white_list_content,
              positiveText: context.l10n().partner_jc_apply_now,
              positiveOnPressed: () {
                context.popHybrid();
                var url = 'https://forms.gle/iKNxJnDVt486Pfpz7';
                MSXLocalizationUtils().getCurrentLan().then((value) {
                  switch (value) {
                    case "zh_CN":
                      url = "https://forms.gle/iKNxJnDVt486Pfpz7";
                      break;
                    case "zh_TW":
                      url = "https://forms.gle/PzveuSZtPqoHv7T17";
                      break;
                    default:
                      url = "https://forms.gle/TbEpxAHxjWn4yQ8E6";
                      break;
                  }
                  pushToWebView(url: url);
                });
              },
            );
          } else {
            transferAble = true;
          }
        }
      });
    }
  }
}
