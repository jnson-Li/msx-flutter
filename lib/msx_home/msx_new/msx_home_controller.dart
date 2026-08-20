// import 'dart:io';
// import 'package:dartx/dartx.dart';
// import 'package:msx/msx_Routers.dart';
// import 'package:msx/msx_adjust/msx_AdjustManager.dart';
// import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
// import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
// import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
// import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
// import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
// import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
// import 'package:msx/msx_apis/msx_spot_api_repository.dart';
// import 'package:msx/msx_biz/msx_main/msx_search/msx_search_repository.dart';
// import 'package:msx/msx_common/msx_app_version_manager.dart';
// import 'package:msx/msx_common/msx_common_export.dart';
// import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
// import 'package:msx/msx_common/msx_events/msx_web3_event.dart';
// import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
// import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
// import 'package:msx/msx_home/msx_model/msx_top_market_repository.dart';
// import 'package:msx/msx_home/msx_new/msx_controller/msx_home_card_controller.dart';
// import 'package:msx/msx_home/msx_new/msx_dialog/msx_add_founds_dialog.dart';
// import 'package:msx/msx_home/msx_new/msx_dialog/msx_mode_selection_dialog.dart';
// import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_controller.dart';
// import 'package:msx/msx_home/msx_new/msx_subview/msx_home_vajra_view.dart';
// import 'package:msx/home/widget/msx_home_fund_widget.dart';
// import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
// import 'package:msx/msx_manager/msx_user_info_manager.dart';
// import 'package:msx/msx_wallets/msx_index.dart';
// import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
// import 'package:get/get.dart';
// import 'package:pull_to_refresh/pull_to_refresh.dart';

// /// 控制器：MSXPayHomeController
// class MSXHomeController extends GetxController {
//   final RefreshController refreshController =
//       RefreshController(initialRefresh: false);
//   //about balance data
//   var isShowAsset = false.obs;
//   RxString balance = '--'.obs;
//   RxString balanceUnit = '--'.obs;
//   RxString balancePricing = '≈ --'.obs;
//   RxString pnlValue = '-13.45 USDT(0.12%)'.obs;
//   RxBool isDisplayBalanceChart = false.obs;
//   // 0是持平 1是上涨 -1为下跌
//   int pnlFlag = 0;
//   int unreadNum = 0;
//   int imUnreadNum = 0;
//   var isLogin = false.obs;
//   final Rx<MSXHomeModeSelectionType> currentModeType =
//       MSXHomeModeSelectionType.exchange.obs;

//   //old to use
//   /// 资产
//   MSXHomeFundWidgetModel? _fund;
//   String coinConvert = 'usdt';

//   /// 自定义金刚区
//   var customVajras = <MSXHomeVajraModel>[].obs;
//   // List<MSXHomeListWidgetModel>? _hotSymbols;
//   // List<MSXHomeListWidgetModel>? _newSymbols;

//   //network
//   final repository = MSXHomeRepository();
//   final _hostAppRepository = MSXHostAppRepository();
//   late MSXTopMarketRepository _topMarketRepository;
//   final spotRepository = MSXSpotRepository();

//   //search top hot coin
//   final _searchRepository = MSXSearchRepository();
//   final _spotApiRepository = MSXSpotApiRepository();
//   late final MSXSearchPageViewModal _searchViewModal =
//       MSXSearchPageViewModal(_searchRepository, _spotApiRepository);
//   RxString searchHitText = ''.obs;

//   void onInit() async {
//     super.onInit();
//     _setup();
//   }

//   void _setup() {
//     isLogin.value = MSXUserInfoManager().isLogin();
//     //读取本地存储
//     currentModeType.value = MSXHomeModeSelectionType.exchange;
//     loadTotalBalnce();
//     requestSearchHotCoinFirst();
//     // loadCustomVajra(context);
//   }

//   Future initRequestData(BuildContext context) async {
//     await loadCustomVajra(context);
//   }

//   /// 总资产
//   Future<void> loadTotalBalnce() async {
//     final value = await repository.balanceTotal();
//     if (value != null) {
//       if (value.totalBtcAmount != null) {
//         final tmpUnit = MSXConvertRepository().getLegalTenderUnit();
//         final eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
//             coin: 'btc',
//             amount: value.totalBtcAmount ?? '',
//             fiat: MSXConvertRepository().currency);
//         _fund ??= MSXHomeFundWidgetModel();
//         if (coinConvert.toLowerCase() == 'usdt') {
//           _fund?.sourceBtcAmount = value.totalUsdtAmount;
//           _fund?.totalBtcAmount = value.totalUsdtAmount
//               ?.toDecimalString(minDigits: 4, mode: MSXRoundingMode.floor);
//           balance.value = value.totalUsdtAmount ?? '';
//           balanceUnit.value = 'USDT';
//         } else {
//           _fund?.sourceBtcAmount = value.totalBtcAmount;
//           _fund?.totalBtcAmount = value.totalBtcAmount?.toDecimalString(
//               minDigits: 8, scale: 8, mode: MSXRoundingMode.floor);
//           balance.value = _fund?.totalBtcAmount ?? '';
//           // balance.value = '243252353453644564565';
//           balanceUnit.value = 'BTC';
//         }
//         if (eqPrice.isNotNullOrEmpty) {
//           _fund?.convertTotalAmount = '$tmpUnit$eqPrice';
//           balancePricing.value = '≈ ${_fund?.convertTotalAmount}';
//         }
//       }
//     }
//   }

//   void requestSearchHotCoinFirst() async {
//     List<MSXSpotMarketConfig>? spotMarketConfig;
//     List<MSXSpotTicker24h>? spotTickers;
//     spotMarketConfig = MSXSpotMarketConfigRepository().getAllMarketConfig();
//     spotTickers = await spotRepository.tickers24hFromCache();
//     final mTopHotList = await _searchViewModal.fetchHotSearchCoins(
//         tickers: spotTickers, spotMarketConfigs: spotMarketConfig);
//     if (mTopHotList.length > 1) {
//       searchHitText.value = '🔥 ${mTopHotList.first.symbol.toUpperCase()}';
//     }
//   }

//   /// 金刚区
//   Future<void> loadCustomVajra(BuildContext context) async {
//     final value = await repository.getVajraDistrictCustomizeList();
//     if (value != null) {
//       var datas = value;
//       final isAuditing = await MSXAppVersionManager().isAuditing;
//       if (Platform.isIOS && isAuditing) {
//         datas = value.filter((e) {
//           return e.nameContent != 'NFT' && e.id != 41 && e.id != 42;
//         }).toList();
//       }
//       if (datas.length <= 5) {
//         customVajras.value =
//             datas.take(5).map((e) => MSXHomeVajraModel.fromVajra(e)).toList();
//       } else {
//         customVajras.value = datas
//                 .take(4)
//                 .map((e) => MSXHomeVajraModel.fromVajra(e))
//                 .toList() +
//             [
//               MSXHomeVajraModel(
//                   isNeedLogin: 0,
//                   link: 'vajra/more',
//                   name: context.l10n().flutter_more),
//             ];
//       }
//     }
//   }

//   void handleImUnreadNum(int imUnreadNum) {
//     final homeNavController = Get.find<MSXHomeNavigationController>();
//     imUnreadNum = 99;
//     homeNavController.haveImUnread.value = imUnreadNum;
//   }

//   //navigation handle
//   void handleNavigationChangedMode(
//       BuildContext context, MSXHomeModeSelectionType type) {
//     if (currentModeType.value == type) {
//       return;
//     }

//     final homeNavController = Get.find<MSXHomeNavigationController>();
//     homeNavController.currentModeType.value = type;
//     currentModeType.value = type;

//     switch (type) {
//       case MSXHomeModeSelectionType.exchange:
//         eventBus.fire(MSXWeb3SwitchEvent(fromWeb3: true));
//         context.go(MSXRouterManifest.mainPage);
//         break;
//       case MSXHomeModeSelectionType.web3wallet:
//         eventBus.fire(MSXWeb3SwitchEvent(fromWeb3: false));
//         context.go(MSXWeb3WalletsRouters.web3WalletContainer);
//         currentModeType.value = MSXHomeModeSelectionType.exchange;
//         break;
//       case MSXHomeModeSelectionType.pay:
//         currentModeType.value = MSXHomeModeSelectionType.exchange;
//         break;
//     }
//   }

//   //handle AddFound
//   void handleAddFound(BuildContext context, {String? coin}) {
//     MSXAdjustManager()
//         .setAdjustEvent(MSXAdjustCode().initialDeposit, MSXAdEventType.Other);
//     if (!MSXUserInfoManager().isLogin()) {
//       pushToLogin();
//       return;
//     } else {
//       if (coin == null || coin.isNullOrBlank) {
//         showHomeAddFoundsBottomSheet(context);
//         // context.push(MSXWalletsRouters.addFounds);
//       } else {
//         MSXRechargeFromAccountType accountType =
//             MSXRechargeFromAccountType.fromString("SPOT") ??
//                 MSXRechargeFromAccountType.spot;
//         String path = MSXWalletsRouters.rechargeMain(coin, accountType);
//         context.push(path);
//       }
//     }
//     ;
//   }

//   @override
//   void onClose() {
//     super.onClose();
//     //setup
//   }
// }
