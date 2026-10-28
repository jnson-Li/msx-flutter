import 'dart:io';
import 'package:dartx/dartx.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/msx_wallest/msx_wallets_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_withdraw_balance_source.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';
import 'package:msx/msx_wallets/msx_wallets_deposit_provide.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_change_account.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_currency_chain_list.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_future_info.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_recharge_title.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/generated/jc_assets.dart';

/// 充值时地址选择的是不是充值地址（true:充值地址，false:域名地址）
String _depositAddressTypeKey = 'depositAddressType';

// ignore: must_be_immutable
class MSXWalletsRechargeMainPage extends ConsumerStatefulWidget {
  final String coin;

  ///账号来源 Spot 或者 FUTURES
  String fromAccount = "SPOT";

  MSXWalletsRechargeMainPage(
      {super.key, required this.coin, required this.fromAccount});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_WalletsRechargeMainPage();
  }
}

class MSX_WalletsRechargeMainPage extends ConsumerState<MSXWalletsRechargeMainPage> {
  MSXCurrencyConfig? coinItem;
  List<MSXWalletsChainInfoModel> chainList = [];
  MSXWalletsChainInfoModel? selectChain;
  MSXWalletsCoinAddressModel? coinAddressModel;

  List<String> coinTipsContracts = [];

  bool hasFuturesCoin = false;

  String selectAccount = 'SPOT';

  String _coin = '';

  int _coinRequestId = 0;

  /// 合约账号是否开通
  bool futuresOpen = false;
  bool showApplyFastRecharge = true;

  MSXJCBizError? error;

  /// 显示充值地址还是域名地址
  String? showAddress;
  bool addressType = true;

  /// 保存数据
  // final localDataStore = LocalDataStore();

  @override
  Widget build(BuildContext context) {
    final needUpdate = ref.watch(updateAddressProvide);
    if (needUpdate) {
      _getCoinTips(false);
    }
    return Scaffold(
      appBar: MSXJCAppBar(
        title:
            '${context.l10n().wallet_recharge} ${MSXWithdrawBalanceSource.withdrawTitleCoin(_coin, coinItem)}',
        actions: [
          InkWell(
            onTap: () {
              pushFundingRecords(context, index: MSXSpotFundsHistoryTag.Deposit);
            },
            child: SvgPicture.asset(
              height: 20,
              width: 20,
              context.assetNoDark(MsximageAsset.assetSvgMsxWalletsOrderHistory),
              colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst, BlendMode.srcIn),
              // fit: BoxFit.fill,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
              child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              children: getChilds(),
            ),
          )),
          getBottomTrade()
        ],
      ),
    );
  }

  Widget getBottomTrade() {
    if (coinAddressModel == null) {
      return const SizedBox();
    } else {
      return Column(
        children: [
          showApplyFastRecharge
              ? Container(
                  padding: const EdgeInsets.only(
                      left: 16, right: 16, top: 12, bottom: 12),
                  color: context.cvColors().mainA10,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SvgPicture.asset(
                        MsximageAsset.assetSvgMsxWalletsFutureInfoAlert,
                        width: 16,
                        height: 16,
                        fit: BoxFit.fill,
                      ),
                      const SizedBox(
                        width: 6,
                      ),
                      Expanded(
                          child: EasyRichText(
                              context.l10n().recharge_fast_apply_action_title,
                              patternList: [
                                EasyRichTextPattern(
                                    targetString: context
                                        .l10n()
                                        .recharge_fast_apply_action,
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () {
                                        String chainId =
                                            selectChain?.chainId.toString() ??
                                                '';
                                        context.push(
                                            MSXWalletsRouters.rechargeApplyFast(
                                                _coin, chainId));
                                      },
                                    style: context.h4().copyWith(
                                        color: context.cvColors().main,
                                        fontSize: 12))
                              ],
                              defaultStyle: context.h4().copyWith(
                                  color: context.cvColors().textFirst,
                                  fontSize: 12))),
                      InkWell(
                        onTap: () {
                          setState(() {
                            showApplyFastRecharge = false;
                          });
                        },
                        child: Image.asset(
                            width: 13,
                            height: 13,
                            context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                      )
                    ],
                  ),
                )
              : const SizedBox(),
          const SizedBox(
            height: 20,
          ),
          Container(
            height: 80,
            padding: const EdgeInsets.only(left: 16, right: 16),
            child: _buildBottomTradeAction(),
          )
        ],
      );
    }
  }

  List<Widget> getChilds() {
    if (coinAddressModel == null) {
      return [
        _buildCoinSelect(),
        MSXCommonDividerLine(
            color: context.cvColors().divideSecondLine, lineHeight: 0.5),

        ///todo 暂时不放图片站位
        // _buildQR(),
        _buildCurrencyNoNetChain(),
      ];
    } else {
      if (hasFuturesCoin) {
        if (!futuresOpen && selectAccount == "FUTURES") {
          return [
            _buildCoinSelect(),
            MSXCommonDividerLine(
                color: context.cvColors().divideSecondLine, lineHeight: 0.5),
            _buildQR(),
            _buildDepositMessage(),
            _buildRechargeAutoTrasfer(),
            _buildFutureTips(),
            _buildRechargeInfo()
          ];
        }

        return [
          _buildCoinSelect(),
          MSXCommonDividerLine(
              color: context.cvColors().divideSecondLine, lineHeight: 0.5),
          _buildQR(),
          _buildDepositMessage(),

          ///todo 本期无除现货账户外其他账户，暂无此功能
          // _buildRechargeAutoTrasfer(),
          _buildRechargeInfo()
        ];
      } else {
        return [
          _buildCoinSelect(),
          MSXCommonDividerLine(
              color: context.cvColors().divideSecondLine, lineHeight: 0.5),
          _buildQR(),
          _buildDepositMessage(),
          _buildRechargeInfo()
        ];
      }
    }
  }

  Container _buildDepositMessage() {
    return Container(
      margin: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: context.cvColors().divideSecondLine, width: 0.5)),
      child: Column(
        children: [
          _buildCurrencyChain(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: MSXCommonDividerLine(
                color: context.cvColors().divideSecondLine, lineHeight: 0.5),
          ),
          _buildAddress(),
          Visibility(
            visible: (coinAddressModel?.memo ?? '').isNotEmpty,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MSXCommonDividerLine(
                  color: context.cvColors().divideSecondLine, lineHeight: 0.5),
            ),
          ),
          _buildMemo(),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();

    _coin = widget.coin;
    _loadAllData();
    FirebaseAnalyticsUtil.logEvent(FireBaseEnum.APP_Begin_Deposit);

    //adjust 进入充值页面initialDeposit
    MSXAdjustManager().setAdjustEvent(MSXAdjustCode().deposit, MSXAdEventType.Other);
    MSXEventsTrackUtil.track(eventDepositPageView);
  }

  void _loadAllData() async {
    _getCoinData();
    _getAccountAndFutureCoinData();
  }

  /// 币种配置按 USDT/RWA 分流查（USDT 普通配置，RWA 代币 assetType=1 配置），
  /// 拿到币种 id 后再取链列表；切币后旧请求结果丢弃。
  void _getCoinData() async {
    final requestId = ++_coinRequestId;
    final coin = _coin;
    try {
      final config =
          await MSXWalletRepository().getWithdrawCurrencyConfig(coin);
      if (!mounted || requestId != _coinRequestId) {
        return;
      }
      coinItem = config;

      final tempChainList =
          await MSXWalletsReposity().getCoinChain(coinItem?.id?.toString() ?? '');
      if (!mounted || requestId != _coinRequestId) {
        return;
      }

      setState(() {
        chainList = tempChainList;
      });
      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
        showCurrencyChainList(context, tempChainList, MSXShowChainType.recharge,
            null, (model, fee) => {selectChainModel(model)});
      });
    } catch (e) {
      logger.e('recharge main load coin data failed, '
          'coin: $coin, error: ${e.runtimeType}');
    }
  }

  void _getAccountAndFutureCoinData() async {
    MSXWalletsReposity reposity = MSXWalletsReposity();
    try {
      if (_coin.toLowerCase() == 'usdt') {
        hasFuturesCoin = true;
      } else {
        final coinList = await reposity.getCFuturesCoinList();
        for (String item in coinList) {
          if (item.toLowerCase() == _coin.toLowerCase()) {
            hasFuturesCoin = true;
            break;
          }
        }
      }
      if (hasFuturesCoin) {
        final rechargeAccountMap = await reposity.getRechargeAccount();
        String? rechargeAccount = rechargeAccountMap['transferToAccount'];

        final futuresOpenAccount = await reposity.getFuturesAccountOpen();

        String tempSelectAccount = '';

        // 返回null得时候，手动请求一次put
        if (rechargeAccount == null) {
          reposity.putRechargeAccount(widget.fromAccount);

          tempSelectAccount = widget.fromAccount;
        } else {
          tempSelectAccount = rechargeAccountMap['transferToAccount'];
        }
        setState(() {
          futuresOpen = (futuresOpenAccount?.accountId ?? 0).toInt() > 0;
          selectAccount = tempSelectAccount;
          hasFuturesCoin = true;
        });
      } else {
        setState(() {
          hasFuturesCoin = false;
        });
      }
    } catch (e) {
      logger.i(e);
    }
  }

  void _getCoinTips(bool needShowLoding) async {
    if (selectChain == null) {
      return;
    }

    if (needShowLoding) {
      MSXLoading.show();
    }

    String chainString = selectChain?.chainId?.toString() ?? '';
    String currency = coinItem?.currency ?? '';
    String value = '$currency---$chainString';
    if (coinTipsContracts.contains(value)) {
      _getCoinAddress('no more');
    } else {
      coinTipsContracts.add(value);

      try {
        final coinTips = await MSXWalletsReposity().getCoinTips(
            '1',
            coinItem?.id?.toString() ?? '',
            selectChain?.chainId?.toString() ?? '');
        logger.i(coinTips);
        if (coinTips.content != null) {
          _coinTipsPromt(coinTips);
        }
        _getCoinAddress(coinTips.content ?? '');
      } catch (e) {
        logger.i(e);
      }
    }
  }

  void _getCoinAddress(String tips) async {
    try {
      final addressModel = await MSXWalletsReposity()
          .getAddress(selectChain?.id?.toString() ?? '', false);
      String memo = addressModel.memo ?? '';
      resetUpdateAddressProvide();
      if (tips.isEmpty && memo.isNotEmpty) {
        showDialoag(
            context.l10n().jc_notices,
            context
                .l10n()
                .wallet_network_china_memo_tips
                .format([_coin.toUpperCase()]),
            positiveText: context.l10n().jc_i_know);
      }
      setState(() {
        error = null;
        MSXLoading.dismiss();
        coinAddressModel = addressModel;
      });

      /// 根据条件设置地址
      dealShowAddress();
    } catch (e) {
      MSXLoading.dismiss();
      if (e is MSXJCBizError) {
        error = e;
      }
      setState(() {});

      // XCMToast.error(e)
    }
  }

  void settingDepositAddressType() async {
    /// 设置本地保存地址类型

    MSXMMKVUtil.setBool(_depositAddressTypeKey, !addressType ?? false);
    dealShowAddress();
  }

  void dealShowAddress() {
    if (coinAddressModel?.domainAddress.isNullOrBlank == true) {
      // 域名地址为空，显示充值地址
      setState(() {
        showAddress = coinAddressModel?.address ?? '';
      });
    } else {
      /// 获取本地保存地址类型，根据类型展示地址


      final value = MSXMMKVUtil.getBool(_depositAddressTypeKey);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            addressType = value ?? true;
            if (value == true) {
              showAddress = coinAddressModel?.address ?? '';
            } else {
              showAddress = coinAddressModel?.domainAddress ?? '';
            }
          });
        }
      });
    }
  }

  void _coinTipsPromt(MSXWalletsCoinTipsModel tipsModel) async {
    List<String> noMoreList = [];

    try {
      // Store cache = await Store.getInstance();


      noMoreList = MSXMMKVUtil.getStringList(MSXMmkvKeyConstants.kRechargeNoMoreList)??[];

      bool enableNoTipsOption = tipsModel.enableNoTipsOption ?? false;
      String key =
          "${_coin}_${(selectChain?.chainId?.toString() ?? '')}_${tipsModel.id.toString()}";

      if (enableNoTipsOption) {
        if (noMoreList.contains(key)) {
          return;
        } else {
          if (noMoreList.contains(key)) {
            noMoreList.remove(key);

            MSXMMKVUtil.setStringList(MSXMmkvKeyConstants.kRechargeNoMoreList, noMoreList);
          }
        }
      }

      String tipsTitle = tipsModel.title ?? '';
      String title = tipsTitle.isEmpty ? context.l10n().jc_notices : tipsTitle;
      // ignore: use_build_context_synchronously
      showBasicDialog(
        context: context,
        title: title,
        content: tipsModel.content,
        positiveText: context.l10n().jc_i_know,
        negativeText: enableNoTipsOption ? context.l10n().jc_cancel_tips : null,
        positiveOnPressed: () {
          Navigator.of(context).pop();
        },
        negativeOnPressed: () {
          // context.
          Navigator.of(context).pop();
          noMoreList.add(key);

          MSXMMKVUtil.setStringList(MSXMmkvKeyConstants.kRechargeNoMoreList, noMoreList);
        },
      );
    } catch (e) {
      logger.i(e);
    }
  }

  /// 底部操作栏：保存图片、复制地址，均为浅灰胶囊按钮
  Widget _buildBottomTradeAction() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: MSXCommonButton(
            context.l10n().jc_save_pic,
            height: 40,
            borderRadius: MSXUIConstants.radius999,
            btnStyle: MSXCommonButtonStyle.gray,
            onTap: () {
              String coin = _coin;
              String name = coinItem?.fullName ?? '';
              String chain = selectChain?.chain ?? '';
              String memo = coinAddressModel?.memo ?? '';
              String address = showAddress ?? '';
              String coinUrl = coinItem?.logo ?? '';
              String path = MSXWalletsRouters.rechargeSaveAddressQr(
                  coin, name, chain, memo, address, coinUrl);
              context.push(path);
              }
            )

          //   Container(
          // height: 48,
          // decoration: BoxDecoration(
          //     color: context.cvColors().inputBackground,
          //     borderRadius: const BorderRadius.all(Radius.circular(24))),
          // // color: context.cvColors().inputBackground,
          // child: InkWell(
          //   onTap: () {
          //     String coin = _coin;
          //     String name = coinItem?.fullName ?? '';
          //     String chain = selectChain?.chain ?? '';
          //     String memo = coinAddressModel?.memo ?? '';
          //     String address = showAddress ?? '';
          //     String coinUrl = coinItem?.logo ?? '';
          //     String path = MSXWalletsRouters.rechargeSaveAddressQr(
          //         coin, name, chain, memo, address, coinUrl);
          //     context.push(path);
          //   },
          //   child: Center(
          //     child: Text(
          //       context.l10n().jc_save_pic,
          //       style: context.font16().copyWith(
          //           fontWeight: MSXFontWeightXT.medium,
          //           color: context.cvColors().textFirst),
          //     ),
          //   ),
          ),

        const SizedBox(
          width: 11,
        ),
        Expanded(
          child: MSXCommonButton(
            context.l10n().wallet_network_china_copy_address,
            height: 40,
            borderRadius: MSXUIConstants.radius999,
            btnStyle: MSXCommonButtonStyle.gray,
            onTap: () {
              String address = showAddress ?? '';
              Clipboard.setData(ClipboardData(text: address));
              XCMToast.success(context.l10n().copy_success);
            },
            )
        //     InkWell(
        //   onTap: () {
        //     String address = showAddress ?? '';
        //     Clipboard.setData(ClipboardData(text: address));
        //     XCMToast.success(context.l10n().copy_success);
        //   },
        //   child: Container(
        //     height: 48,
        //     decoration: BoxDecoration(
        //         color: context.cvColors().main,
        //         borderRadius: const BorderRadius.all(Radius.circular(24))),
        //     child: Center(
        //       child: Text(
        //         context.l10n().wallet_network_china_copy_address,
        //         style: context.font16().copyWith(
        //             color: context.cvColors().textWhite,
        //             fontWeight: MSXFontWeightXT.medium),
        //       ),
        //     ),
        //   ),
        // )
        ),
      ],
    );
  }

  void pushCoinList() async {
    final coin = await context.push(MSXWalletsRouters.rechargeCoinList(pop: true));
    if (coin == null) {
      return;
    }

    setState(() {
      _coin = coin.toString();
      clearData();
      _loadAllData();
    });

    logger.e(coin);
  }

  void clearData() {
    coinAddressModel = null;
    coinItem = null;
    chainList = [];
    selectChain = null;
    coinTipsContracts = [];
    hasFuturesCoin = false;
  }

  Widget _buildCoinSelect() {
    return InkWell(
      onTap: () {
        pushCoinList();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: MSXJCNetWorkImage(
                coinItem?.logo ?? '',
                isCircle: true,
                placeholderWidget: Container(
                  color: context.cvColors().bgIconBg,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              MSXWithdrawBalanceSource.withdrawTitleCoin(_coin, coinItem),
              style: context.h7().copyWith(fontWeight: FontWeight.w400),
            ),
            const Spacer(),
            SvgPicture.asset(
              context.assetNoDark(MsximageAsset.assetSvgMsxWalletsMoreRightArrow),
              width: 8,
              height: 12,
              colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst, BlendMode.srcIn),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildQR() {
    Widget getQrPlaceImage() {
      if (coinAddressModel == null) {
        if (selectChain == null) {
          return SvgPicture.asset(
            MsximageAsset.assetSvgMsxWalletsRechargePlaceHold,
            width: 156,
            height: 161,
            fit: BoxFit.fill,
          );
        } else {
          if (selectChain!.canDeposit() == false || error != null) {
            return SvgPicture.asset(
              MsximageAsset.assetSvgMsxWalletsRechargeMaintain,
              width: 174,
              height: 127,
              fit: BoxFit.fill,
            );
          } else {
            return Container(
              width: 163,
              height: 163,
              color: context.cvColors().inputBackground,
            );
          }
        }
      } else {
        // 白底静区 + 黑码，避免 dark 下二维码边缘和页面背景糊在一起。
        return Container(
          width: 176,
          height: 176,
          padding: const EdgeInsets.all(8),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.cvColors().borderSubtle, width: 1),
          ),
          child: QrImageView(
            data: showAddress ?? '',
            padding: EdgeInsets.zero,
            backgroundColor: Colors.white,
            eyeStyle: const QrEyeStyle(
              color: Colors.black,
              eyeShape: QrEyeShape.square,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              color: Colors.black,
              dataModuleShape: QrDataModuleShape.square,
            ),
          ),
        );
      }
    }

    Widget getPlaceText() {
      if (selectChain == null) {
        return Text(
          context.l10n().wallet_network_china_choose_china,
          style: context.h8().copyWith(fontWeight: FontWeight.w500),
        );
      } else {
        String errorString =
            context.l10n().wallet_network_china_during_maintenance;

        if (selectChain!.canDeposit() == false || error != null) {
          if (error != null && error?.mc == 'DEPOSIT_007') {
            errorString = context.l10n().deposit_recharge_get_address;
          }
          return Text(
            errorString,
            style: context.h8().copyWith(fontWeight: FontWeight.w500),
          );
        } else {
          return const SizedBox();
        }
      }
    }

    return Column(
      children: [
        const SizedBox(
          height: 30,
        ),
        getQrPlaceImage(),
        const SizedBox(
          height: 20,
        ),
        getPlaceText(),
      ],
    );
  }

  Widget _buildCurrencyChain() {
    return InkWell(
      onTap: () {
        if (chainList.isNotEmpty) {
          showCurrencyChainList(context, chainList, MSXShowChainType.recharge,
              null, (model, fee) => {selectChainModel(model)});
        }
      },
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: MSXWalletsRechargeTitle(
          title: context.l10n().wallet_network_name,
          value: selectChain?.chain,
          valueAction: getChainValueAction(),
          placeHoldText: context.l10n().wallet_select_chain_placehold_please,
          placeHoldStyle: context.h7().copyWith(
              color: context.cvColors().blackWhiteA20,
              fontWeight: MSXFontWeightXT.regular),
          rightAction: _buildArrowDown(),
          alert: null,
        ),
      ),
    );
  }

  Widget _buildCurrencyNoNetChain() {
    return InkWell(
      onTap: () {
        if (chainList.isNotEmpty) {
          showCurrencyChainList(context, chainList, MSXShowChainType.recharge,
              null, (model, fee) => {selectChainModel(model)});
        }
      },
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: context.cvColors().divideSecondLine, width: 0.5)),
        child: MSXWalletsRechargeTitle(
          title: context.l10n().wallet_network_name,
          value: selectChain?.chain,
          valueAction: getChainValueAction(),
          placeHoldText: context.l10n().wallet_select_chain_placehold_please,
          placeHoldStyle: context.font16().copyWith(
              color: context.cvColors().textSecond,
              fontWeight: MSXFontWeightXT.medium),
          rightAction: _buildArrowDown(),
          alert: null,
        ),
      ),
    );
  }

  _buildArrowDown(){
    return context.walletDropDownImage();
  }

  void selectChainModel(MSXWalletsChainInfoModel model) async {
    String chain = model.chain ?? '';
    final depost = model.canDeposit();
    if ((chain.toLowerCase().contains('fio') ||
            _coin.toLowerCase().contains('fio')) &&
        depost) {
      checkFIOStatus(model);
    } else {
      setState(() {
        selectChain = model;
        showApplyFastRecharge = selectChain?.supportDepositSpeed?.toInt() == 1;
        if (!model.canDeposit()) {
          coinAddressModel = null;
        } else {
          _getCoinTips(true);
        }
      });
    }
    MSXEventsTrackUtil.track(eventDepositChainSelectionClick, properties: {
      'deposit_coin_type': _coin,
      'chain_name': chain,
    });
  }

  void checkFIOStatus(MSXWalletsChainInfoModel model) async {
    String id = model.id.toString();
    try {
      final respose = await MSXWalletsReposity().checkFIOStatus(id);
      if (respose != null) {
        final registerResult =
            await context.push(MSXWalletsRouters.rechargeFIO(id, respose));
        if (registerResult != null) {
          setState(() {
            selectChain = model;
            showApplyFastRecharge =
                selectChain?.supportDepositSpeed?.toInt() == 1;
            if (!model.canDeposit()) {
              coinAddressModel = null;
            } else {
              _getCoinTips(true);
            }
          });
        }
      } else {
        setState(() {
          selectChain = model;
          showApplyFastRecharge =
              selectChain?.supportDepositSpeed?.toInt() == 1;
          if (!model.canDeposit()) {
            coinAddressModel = null;
          } else {
            _getCoinTips(true);
          }
        });
      }
    } catch (e) {
    }
  }

  Widget? getChainValueAction() {
    if (selectChain == null) {
      return null;
    } else {
      if (selectChain!.canDeposit()) {
        return null;
      } else {
        return Container(
          margin: const EdgeInsets.only(left: 5),
          decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              color: context.cvColors().redA10),
          padding: const EdgeInsets.only(left: 5, right: 5, top: 2, bottom: 2),
          child: Text(
            context.l10n().wallet_network_china_suspended,
            style: context.h5().copyWith(color: context.cvColors().red),
          ),
        );
      }
    }
  }

  Widget _buildAddress() {
    if (coinAddressModel == null) {
      return const SizedBox();
    }
    bool showMoreAddress = true;

    if (selectChain?.chain?.toUpperCase() == 'FIO' ||
        _coin.toUpperCase() == 'FIO' ||
        selectChain?.isNeedMemo?.toInt() == 1) {
      showMoreAddress = false;
    }
    String memo = coinAddressModel?.memo ?? '';
    String currency = coinItem?.currency?.toUpperCase() ?? '';
    return Padding(
      padding: const EdgeInsets.all(16),
      child: MSXWalletsRechargeTitle(
        title: context
            .l10n()
            .wallet_network_china_recharge_address
            .format([currency]),
        titleAction: () async {
          if (memo.isNotEmpty || !showMoreAddress) {
            return;
          }
          String? address = await  context.push(MSXWalletsRouters.rechagreShowMoreAddress(
              selectChain?.chainId.toString() ?? '',
              selectChain?.id.toString() ?? '',
              true,
              showAddress?? ''));
          if (address == null) {
            return;
          }
          setState(() {
            showAddress = address;
          });
        },
        titleAccessary: showMoreAddress
            ? SvgPicture.asset(
                context.assetNoDark(MsximageAsset.assetSvgMsxWalletsMoreRightArrow),
                colorFilter: ColorFilter.mode(context.cvColors().textSecond, BlendMode.srcIn),
                width: 7,
                height: 10,
              )
            : const SizedBox(),
        value: showAddress ?? '',
        rightAction: InkWell(
          onTap: () {
            Clipboard.setData(ClipboardData(text: showAddress ?? ''));
            XCMToast.success(context.l10n().copy_success);
          },
          child: SvgPicture.asset(
            context.assetNoDark(MsximageAsset.assetSvgMsxWalletsWalletCopy),
            width: 20,
            height: 20,
          ),
        ),
        changeAddressAction: (coinAddressModel != null &&
                coinAddressModel!.domainAddress.isNotNullOrEmpty)
            ? InkWell(
                onTap: () {
                  settingDepositAddressType();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: SvgPicture.asset(
                    context.asset(
                        MsximageAsset.assetSvgMsxWalletsRechargeChangeAddress),
                    width: 20,
                    height: 20,
                  ),
                ),
              )
            : null,
        alert: memo.isEmpty
            ? null
            : context.l10n().wallet_network_china_memo_tips_other,
      ),
    );
  }

  Widget _buildMemo() {
    String memo = coinAddressModel?.memo ?? '';
    if (memo.isEmpty) {
      return const SizedBox();
    }
    return Padding(
      padding: const EdgeInsets.all(16),
      child: MSXWalletsRechargeTitle(
        title: '${_coin.toUpperCase()} MEMO',
        value: memo,
        rightAction: InkWell(
          onTap: () {
            Clipboard.setData(ClipboardData(text: memo));
            XCMToast.success(context.l10n().copy_success);
          },
          child: SvgPicture.asset(
            MsximageAsset.assetSvgMsxWalletsWalletCopy,
            width: 20,
            height: 20,
            // colorFilter: ColorFilter.mode(
            //     context.cvColors().bgSecond, BlendMode.overlay
            // ),
          ),
        ),
        // alert: memo.isEmpty
        //     ? null
        //     : context.l10n().wallet_network_china_memo_tips_two,
      ),
    );
  }

  void showDialoag(String title, String content, {String? positiveText}) {
    showBasicDialog(
        context: context,
        title: title,
        content: content,
        positiveText: positiveText ?? context.l10n().confirm);
  }

  Widget _buildRechargeAutoTrasfer() {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 20),
      child: MSXWalletsRechargeTitle(
        title: context.l10n().recharge_automatic_transfer,
        titleAction: () {
          showDialoag(context.l10n().jc_reminder,
              context.l10n().recharge_automatic_transfer_tips);
        },
        titleAccessary: SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxWalletsRechargeQusetion),
          width: 16,
          height: 16,
        ),
        value: selectAccount == "SPOT"
            ? context.l10n().wallet_crypto_spot_account
            : context.l10n().wallet_crypto_contract_account,
        rightAction: InkWell(
          onTap: () {
            showAccountChange(
                context,
                selectAccount,
                (account) => {
                      setState(() {
                        MSXWalletsReposity().putRechargeAccount(account);
                        selectAccount = account;
                      })
                    });
          },
          child: Text(
            context.l10n().recharge_change,
            style: context.h7().copyWith(
                fontWeight: FontWeight.w500, color: context.cvColors().main),
          ),
        ),
        alert: null,
      ),
    );
  }

  Widget _buildFutureTips() {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 10),
      child: Container(
        decoration: BoxDecoration(
            color: context.cvColors().mainA10,
            borderRadius: const BorderRadius.all(Radius.circular(3))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 12, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SvgPicture.asset(
                MsximageAsset.assetSvgMsxWalletsFutureInfoAlert,
                width: 16,
                height: 16,
              ),
              const SizedBox(
                width: 4,
              ),
              Expanded(
                  child: EasyRichText(context.l10n().recharge_contract_rulue,
                      patternList: [
                        EasyRichTextPattern(
                            targetString:
                                context.l10n().recharge_contract_rulue_content,
                            recognizer: TapGestureRecognizer()
                              ..onTap = () {
                                String lan = MSXAppInfoManager().getZendeskLang();

                                String url =
                                    "https://jcwork.zendesk.com/hc/$lan/articles/900000834526";

                                // hostAppRepository.hostAppInfoApi
                                //     .navigateWebView("push", hostUUID, url);

                                pushToWebView(url: url);
                              },
                            style: TextStyle(
                              color: context.cvColors().main,
                              fontSize: Platform.isAndroid ? 12 : 13,
                              fontWeight: FontWeight.w400,
                            ))
                      ],
                      defaultStyle:
                          context.h4().copyWith(fontWeight: FontWeight.w400)))
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRechargeInfo() {
    String minDeposit = selectChain?.depositMinAmount ?? '';
    String confirms = selectChain?.confirmations?.toString() ?? '';

    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 20, bottom: 20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            minDeposit.toDouble() > 0
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          InkWell(
                            onTap: () {
                              showDialoag(context.l10n().jc_reminder,
                                  context.l10n().recharge_minimum_amount_tips);
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                  border: RDottedLineBorder(
                                dottedLength: 3,
                                dottedSpace: 2,
                                bottom: BorderSide(
                                  color: context.cvColors().blackWhiteA40,
                                ),
                              )),
                              child: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  context.l10n().recharge_minimum_amount,
                                  style: context.font14().copyWith(
                                      color: context.cvColors().textSecond),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        minDeposit.toString() + _coin.toUpperCase(),
                        style: context
                            .font14()
                            .copyWith(color: context.cvColors().textFirst),
                      )
                    ],
                  )
                : const SizedBox(),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n().wallet_network_china_confirmed_number,
                    style: context
                        .font14()
                        .copyWith(color: context.cvColors().textSecond),
                  ),
                  Text(
                    context
                        .l10n()
                        .wallet_network_china_block_confirmation
                        .format([confirms]),
                    style: context
                        .font14()
                        .copyWith(color: context.cvColors().textFirst),
                  )
                ],
              ),
            ),
            // 充值账户：USDT 入资金账户，RWA 代币入 RWA 现货，与网页充值页一致，仅展示。
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n().wallet_top_up_account,
                    style: context
                        .font14()
                        .copyWith(color: context.cvColors().textSecond),
                  ),
                  Text(
                    MSXWithdrawBalanceSource.depositAccountIsFund(_coin)
                        ? context.l10n().wallet_new_funding_account
                        : context.l10n().wallet_rwa_spot_tab,
                    style: context
                        .font14()
                        .copyWith(color: context.cvColors().textFirst),
                  )
                ],
              ),
            ),
            (selectChain?.unlockConfirmations?.toDouble() ?? 0) == 0
                ? const SizedBox()
                : Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            InkWell(
                              onTap: () {
                                showDialoag(context.l10n().jc_reminder,
                                    context.l10n().withdraw_coin_unlock_tips);
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                    border: RDottedLineBorder(
                                  dottedLength: 3,
                                  dottedSpace: 2,
                                  bottom: BorderSide(
                                    color: context.cvColors().blackWhiteA40,
                                  ),
                                )),
                                child: Text(
                                  context.l10n().withdraw_coin_unlock,
                                  style: context.font14().copyWith(
                                      color: context.cvColors().textSecond),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          context
                              .l10n()
                              .wallet_network_china_block_confirmation
                              .format([
                            selectChain?.unlockConfirmations
                                    .toString()
                                    .toDecimalString() ??
                                '0'
                          ]),
                          style: context.font14().copyWith(
                              color: context.cvColors().textFirst),
                        )
                      ],
                    ),
                  ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    child: Text(
                      context.l10n().wallet_network_china_recharge_instructions,
                      style: context
                          .font14()
                          .copyWith(color: context.cvColors().textSecond),
                    ),
                  ),
                  const SizedBox(
                    width: 8,
                  ),
                  Expanded(
                      child: Text(
                    textAlign: TextAlign.right,
                    context
                        .l10n()
                        .wallet_network_china_only_supports
                        .format([_coin.toUpperCase()]),
                    style: context
                        .font14()
                        .copyWith(color: context.cvColors().textFirst),
                  ))
                ],
              ),
            ),
            (selectChain?.contract ?? "").length >= 3
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n().recharge_contract_information,
                          style: context.font14().copyWith(
                              color: context.cvColors().textSecond),
                        ),
                        Row(
                          children: [
                            Text(
                              getSaveString(),
                              style: context.font14().copyWith(
                                  color: context.cvColors().textFirst),
                            ),
                            const SizedBox(
                              width: 8,
                            ),
                            InkWell(
                              onTap: () {
                                showFutureInfo(context, selectChain!);
                              },
                              child: SvgPicture.asset(
                                context.asset(MsximageAsset.assetSvgMsxWalletsFutureInfo),
                                width: 12,
                                height: 12,
                              ),
                            ),
                          ],
                        )
                      ],
                    ),
                  )
                : const SizedBox()
          ],
        ),
      ),
    );
  }

  String getSaveString() {
    String text = selectChain?.contract ?? '';
    int length = text.length;
    if (length <= 8) {
      return "";
    }
    int start = 4;
    int end = length - 4;
    String prefix = text.substring(0, start); // 获取前三个字符
    String suffix = text.substring(end, length); // 获取后三个字符
    String stars = "*" * 3; // 生成中间的星号字符串
    String result = prefix + stars + suffix; // 拼接字符串
    return result;
  }
}
