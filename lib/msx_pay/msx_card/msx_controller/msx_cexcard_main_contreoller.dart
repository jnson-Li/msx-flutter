import 'package:flutter/gestures.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_untils/msx_common_url.dart';
import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_card/msx_dialog/msx_cexcard_cancel_card.dart';
import 'package:msx/msx_pay/msx_card/msx_dialog/msx_cexcard_describe.dart';
import 'package:msx/msx_pay/msx_card/msx_cexcard_routers.dart';
import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_model.dart';
import 'package:msx/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart';

class MSXCardMainController extends GetxController {
  /// 等待加载数据
  RxBool isWaitingLoad = true.obs;
  Rx<RefreshController> refreshController =
      Rx<RefreshController>(RefreshController(initialRefresh: false));
  RxBool isShowAsset = true.obs;

  ///资金详情
  Rx<MSXCardDetail?> mMSXCardDetail = Rx<MSXCardDetail?>(null);

  ///资金记录
  Rx<MSXCardRecrods?> mMSXCardRecrods = Rx<MSXCardRecrods?>(null);
  Rx<bool> isEnable3DS=false.obs;


  /**
   * jucard详情
   */
  void requestMSXCardDetail() {
    MSXCardRepository()
        .requestMSXCardDetail(MSXUserInfoManager().userId ?? '')
        .then((value) {
      mMSXCardDetail.value = value;
      requestMSXCardRecords(mMSXCardDetail.value?.cardId);
      isEnable3DS.value=value?.enable3ds??false;
      update();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      isWaitingLoad.value = false;
      update();
    });
  }

  /**
   * jucard交易记录
   */
  void requestMSXCardRecords(String? jucard) {
    MSXCardRepository().requestMSXCardRecords(jucard, 1, 10, '','','','').then((value) {
      refreshController.value.refreshCompleted();
      isWaitingLoad.value = false;
      mMSXCardRecrods.value = value;
      update();
    }).onError((error, stackTree) {
      refreshController.value.refreshCompleted();
      isWaitingLoad.value = false;
      update();
    });
  }
  ///刷新
  void onRefresh() {
    requestMSXCardDetail();
    requestMSXCardRecords(mMSXCardDetail.value?.cardId);
  }

  int getItemCount() {
    ///初始化的时候不显示暂无数据
    if (isWaitingLoad.value) {
      return 0;
    }

    /// 显示1占位图
    int count = mMSXCardRecrods.value?.items?.length ?? 0;

    ///显示占位图
    if (mMSXCardRecrods.value == null ||
        mMSXCardRecrods.value!.items.isEmptyOrNull) return 1;
    if (count >= 10) {
      return 10;
    }
    return count;
  }

  ///type类型
  String getFoundType(BuildContext context, String type) {
    if (type == MSX_CARD_CAPITAL_TOPUP) {
      return context.l10n().msx_pay_deposit;
    } else if (type == MSX_CARD_CAPITAL_PAYMENT) {
      return context.l10n().msx_card_landing_consume;
    } else if (type == MSX_CARD_CAPITAL_REFUND) {
      return context.l10n().msx_card_transaction_refund;
    } else if (type == MSX_CARD_CAPITAL_FEE) {
      return context.l10n().pre_licensing_fee;
    }
    return context.l10n().msx_pay_recharge;
  }

  ///type类型对应图标
  String getFoundTypeIcon(BuildContext context, String type) {
    if (type == MSX_CARD_CAPITAL_TOPUP) {
      return context.asset(MsximageAsset.assetSvgMsxJucardJcRecordRechargeIcon, noDark: true);
    } else if (type == MSX_CARD_CAPITAL_PAYMENT) {
      return context.asset(MsximageAsset.assetSvgMsxJucardJcRecordReceiptIcon, noDark: true);
    } else if (type == MSX_CARD_CAPITAL_REFUND) {
      return context.asset(MsximageAsset.assetSvgMsxJucardJcRecordRemittanceIcon, noDark: true);
    } else if (type == MSX_CARD_CAPITAL_FEE) {
      return context.asset(MsximageAsset.assetSvgMsxJucardJcRecordRechargeIcon, noDark: true);
    }
    return context.asset(MsximageAsset.assetSvgMsxJucardJcRecordDepositIcon, noDark: true);
  }

  //设置金额显示状态
  void changeAssetStatus(bool isShowAsset) {
    MSXWalletPrefs.setAssetIsEyes(isShowAsset);
    _gettingStatus();
  }

  //获取金额显示状态
  void _gettingStatus() async {
    MSXWalletPrefs.getAssetIsEyes().then((value) {
      if (value == null) {
        isShowAsset.value = true;
        changeAssetStatus(isShowAsset.value);
        update();
      } else {
        isShowAsset.value = value;
        update();
      }
    });
  }
  ///充值
  void msxCardRecharge(BuildContext context) {
    MSXCardRouters.startMSXCardRecharge(
        context,
        mMSXCardDetail.value?.lastLour ?? '',
        'USDT',
        mMSXCardDetail.value?.cardId ?? '');
  }

  ///卡片详情
  void queryMSXCardDes(BuildContext context) {
    MSXSecurityCheckFaManager().checkSecurity(context, () {
      MSXLoading.show();
      getFaCheckItem(
          faBizType: MSXFaBizType.jucardInfo.value,
          faCheckId: null,
          userName: null)
          .then((value) {
        MSXLoading.dismiss();
        MSXSecurityAuthenticationRouters()
            .flutterPushToAuth(context,
            faBizType: MSXFaBizType.jucardInfo,
            model: value,
            puzzleValidateString: "")
            .then((faResultId) {
          if (faResultId != null) {
            MSXCardRepository()
                .requestMSXCardDescription(
                mMSXCardDetail.value?.cardId ?? '', faResultId ?? '')
                .then((value) {
              showMSXCardDescribe(context, value, (model) {});
            });
          }
        });
      }).onError((error,stackTree){
        MSXLoading.dismiss();
      });
    });
  }


  ///注销卡片
  void cacelMSXCard(BuildContext context) {
    MSXSecurityCheckFaManager().checkSecurity(context, () {
      MSXLoading.show();
      getFaCheckItem(
          faBizType: MSXFaBizType.jucardCancel.value,
          faCheckId: null,
          userName: null)
          .then((value) {
        MSXLoading.dismiss();
        MSXSecurityAuthenticationRouters()
            .flutterPushToAuth(context,
            faBizType: MSXFaBizType.jucardCancel,
            model: value,
            puzzleValidateString: "")
            .then((faResultId) {
          if (faResultId != null) {
            showCancelCard(context, mMSXCardDetail.value?.cardId, faResultId, (value) {
              if (value) {
                Navigator.of(context).pop();
              }
            });
          }
        });
      }).onError((error,stackTree){
        MSXLoading.dismiss();
      });;
    });
  }

  ///3ds
  void changeThreeds(BuildContext context) {
    MSXSecurityCheckFaManager().checkSecurity(context, () {
      MSXLoading.show();
      getFaCheckItem(
          faBizType: MSXFaBizType.jucardRecharge.value,
          faCheckId: null,
          userName: null)
          .then((value) {
        MSXLoading.dismiss();
        MSXSecurityAuthenticationRouters()
            .flutterPushToAuth(context,
            faBizType: MSXFaBizType.jucardRecharge,
            model: value,
            puzzleValidateString: "")
            .then((faResultId) {
          if (faResultId != null) {
            showBasicDialog(
                context: context,
                title:isEnable3DS.value?context.l10n().msx_card_close_3ds_title:context.l10n().msx_card_start_3ds_title,
                customContent: getContentWidget(context,isEnable3DS.value),
                negativeText: context.l10n().cancel,
                positiveText: context.l10n().confirm,
                positiveOnPressed: (){
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  }
                  MSXLoading.show();
                  if(isEnable3DS.value){
                    MSXCardRepository().cloase3DS(mMSXCardDetail.value?.cardId??'', faResultId).then((value){
                      MSXLoading.dismiss();
                      XCMToast.success(context.l10n().jc_operation_successful);
                      if(value??false) {
                        XCMToast.success(context.l10n().msx_card_3ds_close_success);
                      }else{
                        XCMToast.success(context
                            .l10n()
                            .msx_card_3ds_close_fail);
                      }
                    });

                  }else{
                    MSXCardRepository().start3DS(mMSXCardDetail.value?.cardId??'', faResultId).then((value){
                      MSXLoading.dismiss();
                      if(value??false) {
                        XCMToast.success(context
                            .l10n()
                            .jc_open_futures_success);
                      }else{
                        XCMToast.success(context
                            .l10n()
                            .jc_open_futures_fail);
                      }
                    });
                  }
                }
            );
          }
        });
      }).onError((error,stackTree){
        MSXLoading.dismiss();
      });;
    });

  }

  Widget getContentWidget(BuildContext context,bool isEnable3DS){
    if(isEnable3DS){
      return Text(context.l10n().msx_card_3ds_close_text,style: context.cvColors().textFirst.s14W400);
    }else{
      return  RichText(text: TextSpan(children:[
        TextSpan(
          text:  context.l10n().msx_card_3ds_start_text,
          style: context.cvColors().textFirst.s14W400,
        ),
        TextSpan(
          text: context.l10n().msx_card_deposit_permission_guide,
          style: context.cvColors().blue.s14W400,
          recognizer:TapGestureRecognizer()
            ..onTap = () {
              String guide3DS = MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.guide3DS);
              pushToWebView(url: guide3DS);
            },
        ),
      ]
      ),

      );
    }


  }


}
