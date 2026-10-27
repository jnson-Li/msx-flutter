import 'package:flutter/material.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_adv_manage/msx_choose_trading_markets_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_adv_manage/msx_p2p_adv_detail_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_adv_manage/msx_p2p_adv_manage_main_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_adv_manage/msx_p2p_publish_adv_issue_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_appeal/msx_appeal_detail_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_appeal/msx_appeal_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_appeal/msx_appeal_submit_proof_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_business_center/msx_business_application_main.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_business_center/msx_business_center_main_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_chat/msx_p2p_chat_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_general/msx_p2p_common_problem_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_main/msx_p2p_main_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_order/msx_p2p_order_detail.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_order/msx_p2p_order_list.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_personal_center/msx_follow_block_list_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_personal_center/msx_payout_methods_main_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_personal_center/msx_p2p_personal_center_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_personal_center/msx_personal_choose_payout_methods_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_personal_center/msx_personal_edit_add_payout_methods_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_personal_center/msx_personal_edit_nickname_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_price_notifaction/msx_p2p_price_create_notification_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_price_notifaction/msx_p2p_price_notification_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_purchase/msx_p2p_purchase_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_quick_message/msx_P2p_quick_message_edit_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_quick_message/msx_P2p_quick_message_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_quick_message/msx_model/msx_p2p_quick_message_model.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_personal_center_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';

class MSXP2pRouters {
  //p2p首页
  static const p2pMainPage = '/p2p/main';

  /// 购买、出售
  static const p2pPurchase = '/p2p/purchase';

  /// 常见问题
  static const p2pCommonProblem = '/p2p/common-problem';

  //个人中心
  static const p2pPersonalCenter = '/p2p/personal-center-main';

  //收款方式
  static const payoutMethods = '/p2p/payout-methods-main';

  //商家申请
  static const p2pBusinessApplication = '/p2p/personal-application-main';

  /// 广告管理
  static const p2pAdvManagePage = '/p2p/adv-manage';

  //商家中心
  static const p2pBusinessCenter = '/p2p/business-center-main';

  //编辑昵称
  static const p2pPersonalEditNickName = '/p2p/personal-edit-nickname';

  //所有支付方式
  static const personalChoosePayoutMethods =
      '/p2p/personal-choose-payout-methods';

  //编辑、新加支付方式
  static const personalEditAddPayoutMethods =
      '/p2p/personal-edit-add-payout-methods';

  //订单列表页面
  static const p2pOrderList = '/p2p/order-list';

  //otc订单详情页面
  static const p2pOrderDetail = '/p2p/order-detail';

  //otc聊天页面
  static const p2pChatPage = '/p2p/chat-page';

  //申诉页面
  static const appealPage = '/p2p/appeal-page';

  //申诉详情页面
  static const appealDetailPage = '/p2p/appeal-detail-page';

  //提交证据页面
  static const appealSubmitProofPage = '/p2p/appeal-submit-proof';

  //市场选择
  static const chooseTradingMarketsPage = '/p2p/choose-trading-markets';

  //编辑广告页面
  static const advPublishIssuePage = '/p2p/adv-publish-issue-page';

  //编辑广告下一步页面
  static const advDetailPage = '/p2p/p2p-adv-detail-page';

  //价格提醒
  static const priceNotifiactionPage = '/p2p/price-notifiaction-page';

  //价格提醒创建
  static const priceCreateNotifiactionPage =
      '/p2p/price-create-notifiaction-page';

  //快捷消息
  static const quickMessagePage = '/p2p/quick-message-page';

  //快捷消息编辑
  static const quickMessageEditPage = '/p2p/quick-message-edit-page';
  //关注/拉黑
  static const followAndBlock = '/p2p/follow_and_block';


  //跳转到p2p首页
  static Future startP2pMainPage(BuildContext context,
      {String index = 'buy', String type = 'p2p-trading'}) async {
    await context.push('$p2pMainPage?index=$index&type=$type');
  }

  /// 前往购买/出售
  static Future goP2pPurchase(BuildContext context, {required MSXAdvModel model}) {
    return context.push(p2pPurchase, extra: model);
  }

  //跳转到个人中心
  static startP2PPersonalCenter(BuildContext context) {
    context.push(p2pPersonalCenter);
  }

  //跳转到收款方式
  static startPayoutMethods(BuildContext context) {
    context.push(payoutMethods);
  }

  //跳转到商家申请
  static startP2pBusinessApplication(BuildContext context) {
    context.push(p2pBusinessApplication);
  }

  //跳转到商家中心
  static startP2PBusinessCenter(BuildContext context,
      {required String businessId, required String market}) {
    context.push('$p2pBusinessCenter?businessId=$businessId&market=$market');
  }

  //跳转到编辑昵称
  Future<bool?> startP2PPersonalEditNickName(BuildContext context) {
    return context.push(p2pPersonalEditNickName);
  }

  //跳转所有支付列表
  Future<bool?> startPersonalChoosePayoutMethods(BuildContext context) {
    return context.push(personalChoosePayoutMethods);
  }

  //跳转编辑、添加支付方式
  Future<bool?> startPersonalEditAddPayoutMethods(BuildContext context,
      {MSXEditAddPayoutMethodsModel? model}) {
    String path = personalEditAddPayoutMethods;
    return context.push(path, extra: model);
  }

  //跳转到订单列表页面 index=p2p-trading,third-party
  static goP2pOrderList(BuildContext context, {String index = 'p2p-trading'}) {
    context.push('$p2pOrderList?index=$index');
  }

  //otc订单详情页面（params:订单号orderId）
  static goP2pOrderDetail(BuildContext context, String? orderId,
      {bool isReplace = false}) {
    String id = orderId ?? '';
    if (isReplace) {
      context.pushReplacement('$p2pOrderDetail?orderId=$id');
    } else {
      context.push('$p2pOrderDetail?orderId=$id');
    }
  }

  //otc聊天页面（params:订单号orderId）
  static goP2pChat(BuildContext context, String? orderId, {String? fromPage}) {
    String id = orderId ?? '';
    context.push('$p2pChatPage?orderId=$id&fromPage=$fromPage');
  }

  //申诉页面
  static goAppealPage(BuildContext context, {String? orderId, String? type}) {
    String id = orderId ?? '';
    String typeP = type ?? '1';
    context.push('$appealPage?orderId=$id&type=$typeP');
  }

  //申诉详情页面
  static goAppealDetailPage(BuildContext context,
      {String? orderId, String? type}) {
    String id = orderId ?? '';
    String typeP = type ?? '1';
    context.push('$appealDetailPage?orderId=$id&type=$typeP');
  }

  //申诉提交证据页面
  static goAppealSubmitProofPage(BuildContext context, {String? id}) {
    String idP = id ?? '';
    context.push('$appealSubmitProofPage?id=$idP');
  }

  //跳转到市场选择页面
  Future<MSXP2pMarketConfigModel?> goChooseTradingMarketsPage(
      BuildContext context) {
    return context.push(chooseTradingMarketsPage);
  }

  //跳转到广告编辑页面
  static goAdvPublishIssuePage(BuildContext context,
      {required MSXP2pSide side,
      String? id,
      required ValueChanged<bool> callBack}) {
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (context) => MSXP2pPublishAdvIssuePage(side: side, id: id)),
    ).then((value) => callBack.call(value));
  }

  //跳转到广告编辑下一步页面
  static goAdvDetailPage(BuildContext context,
      {required MSXInputAdvInfo? inputAdvInfo,
      required ValueChanged<bool> callBack}) {
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (context) => MSXP2PAdvDetailPage(
                inputAdvInfo: inputAdvInfo,
              )),
    ).then((value) => callBack.call(value));
  }
  ///关注/拉黑页面
  static goFollowAndBlock(BuildContext context){
    context.push('$followAndBlock');
  }

  static final routersList = [
    GoRoute(
        path: p2pMainPage,
        builder: (context, state) {
          int index = state.queryParams['index'] == 'sell' ? 1 : 0;
          String type = state.queryParams['type'] ?? MSXP2pType.p2pTrading.value;
          return MSXP2pMainPage(index: index, type: type);
        }),
    GoRoute(
      path: p2pPurchase,
      builder: (context, state) {
        MSXAdvModel? model;
        final extra = state.extra;
        if (extra is MSXAdvModel) {
          model = extra;
        }
        return MSXP2pPurchasePage(model: model ?? MSXAdvModel());
      },
    ),
    GoRoute(
      path: p2pCommonProblem,
      builder: (context, state) {
        return const MSXP2pCommonProblemPage();
      },
    ),
    GoRoute(
        path: p2pPersonalCenter,
        builder: (context, state) {
          return const MSXP2pPersonalCenterPage();
        }),
    GoRoute(
        path: payoutMethods,
        builder: (context, state) {
          return const MSXPayoutMethodsMainPage();
        }),
    GoRoute(
        path: p2pBusinessApplication,
        builder: (context, state) {
          return const MSXBusinessApplicationMainPage();
        }),
    GoRoute(
      path: p2pAdvManagePage,
      builder: (context, state) {
        return const MSXP2pAdvManageMainPage();
      },
    ),
    GoRoute(
        path: p2pBusinessCenter,
        builder: (context, state) {
          var businessId = state.queryParams['businessId'] ?? '';
          var market = state.queryParams['market'] ?? '';
          return MSXBusinessCenterMainPage(businessId: businessId, market: market);
        }),
    GoRoute(
        path: p2pPersonalEditNickName,
        builder: (context, state) {
          return const MSXPersonalEditNickNamePage();
        }),
    GoRoute(
        path: personalChoosePayoutMethods,
        builder: (context, state) {
          return const MSXPersonalChoosePayoutMethodsPage();
        }),
    GoRoute(
        path: personalEditAddPayoutMethods,
        builder: (context, state) {
          MSXEditAddPayoutMethodsModel? methods;
          final extra = state.extra;
          if (extra is MSXEditAddPayoutMethodsModel) {
            methods = extra;
          }
          return MSXPersonalEditAddPayoutMethodsPage(methodsModel: methods);
        }),
    GoRoute(
        path: p2pOrderList,
        builder: (context, state) {
          int index =
              state.queryParams['index'] == MSXP2pType.p2pTrading.value ? 0 : 1;
          return MSXP2pOrderList(index: index);
        }),
    GoRoute(
        path: p2pOrderDetail,
        builder: (context, state) {
          var orderId = state.queryParams['orderId'] ?? '';
          return MSXP2pOrderDetail(orderId: orderId);
        }),
    GoRoute(
        path: p2pChatPage,
        builder: (context, state) {
          var orderId = state.queryParams['orderId'] ?? '';
          var fromPage = state.queryParams['fromPage'] ?? null;
          return MSXP2pChatPage(
            orderId: orderId,
            fromPage: fromPage,
          );
        }),
    GoRoute(
        path: appealPage,
        builder: (context, state) {
          var orderId = state.queryParams['orderId'] ?? '';
          String type = state.queryParams['type'] ?? '1';
          return MSXAppealPage(orderId: orderId, type: type);
        }),
    GoRoute(
        path: appealDetailPage,
        builder: (context, state) {
          var orderId = state.queryParams['orderId'] ?? '';
          String type = state.queryParams['type'] ?? '1';
          return MSXAppealDetailPage(orderId: orderId, type: type);
        }),
    GoRoute(
        path: appealSubmitProofPage,
        builder: (context, state) {
          var id = state.queryParams['id'] ?? '';
          return MSXAppealSubmitProofPage(id: id);
        }),
    GoRoute(
        path: chooseTradingMarketsPage,
        builder: (context, state) {
          return const MSXChooseTradingMarketsPage();
        }),
    GoRoute(
        path: priceNotifiactionPage,
        builder: (context, state) {
          return const MSXP2pPriceNotificationPage();
        }),
    GoRoute(
        path: priceCreateNotifiactionPage,
        builder: (context, state) {
          return const MSXP2pPriceCreateNotificationPage();
        }),
    GoRoute(
        path: quickMessagePage,
        builder: (context, state) {
          return const MSXP2pQuickMessagePage();
        }),
    GoRoute(
        path: quickMessageEditPage,
        builder: (context, state) {
          final arg = state.extra as MSXP2pQuickMessageModel;
          return MSXP2pQuickMessageEditPage(message: arg);
        }),
    GoRoute(
      path: followAndBlock,
      builder:(context,state){
        return const MSXFollowBlockListPage();
      }
    )
    // GoRoute(
    //     path: advPublishIssuePage,
    //     builder: (context, state) {
    //       var side = (state.queryParams['side'] ?? 'buy') == 'buy'
    //           ? MSXP2pSide.buy
    //           : MSXP2pSide.sell;
    //
    //       var advModelJson = state.queryParams['advModel'] ?? '';
    //       MSXAdvModel? advModel;
    //       if (advModelJson.isNotNullOrEmpty) {
    //         advModel = MSXAdvModel.fromJson(json.decode(advModelJson));
    //       }
    //       return MSXP2pPublishAdvIssuePage(side: side, advModel: advModel);
    //     }),
    // GoRoute(
    //     path: advDetailPage,
    //     builder: (context, state) {
    //       var advModelJson = state.queryParams['advModel'] ?? '';
    //       MSXAdvModel? advModel;
    //       if (advModelJson.isNotNullOrEmpty) {
    //         advModel = MSXAdvModel.fromJson(json.decode(advModelJson));
    //       }
    //       return MSXP2PAdvDetailPage(
    //         advModel: advModel,
    //       );
    //     }),
  ];
}
