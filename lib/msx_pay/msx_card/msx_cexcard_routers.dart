import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_Landing_page.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_apply.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_apply_records.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_apply_state.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_apply_success.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_capital_records.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_main.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_new_landing.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_qa_page.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_recharge.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_threeds_authorization.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';

class MSXCardRouters {
  static const JUCARD_MAIN = '/jucard/main';
  static const JUCARD_APPLY = '/jucard/apply';
  static const JUCARD_RECORDS = '/jucard/records';
  static const JUCARD_CAPITAL_RECORDS = '/jucard/capital_records';
  static const JUCARD_APPLY_SUCCESS = '/jucard/apply_success';
  static const JUCARD_LANDING = '/jucard/landing';
  static const JUCARD_APPLY_COMPLETE = '/jucard/apply_compelte';
  static const JUCARD_RECHARGE = '/jucard/recharge';
  static const JUCARD_TRADE_AUTHORIZATION = '/jucard/authorization';

  static const JUCARD_QUESTION = '/jucard/question';

  /// 跳转到 JuPay 主页并选中 JuCard Tab（第二个 Tab，index=1）
  static startJuCardMainPage(
    BuildContext context,
  ) {
    // 跳转到 MSXPayMainPage 并选中第二个 Tab（MSXCardHomePage）
    context.push('${MSXPayRouterManifest.juPayHome}?defaultPageIndex=1');
  }

  ///JuCard申请页面
  static startJuCardApply(BuildContext context,
      {String? status, String? hint,String? applicationId}) {
    context.push('$JUCARD_APPLY?status=${status??''}&hint=${hint??''}&applicationId=${applicationId??''}');
  }

  ///JuCard申请记录页面
  static startJuCardApplyRecords(BuildContext context) {
    context.push(JUCARD_RECORDS);
  }

  /// JuCard资金记录
  static startJuCardCapitalRecords(BuildContext context,String? cardId) {
    context.push('$JUCARD_CAPITAL_RECORDS?cardId=$cardId');
  }

  ///申请失败
  static startJuCardApplySuccess(BuildContext context,String applicationId) {
    context.push('$JUCARD_APPLY_SUCCESS?applicationId=$applicationId');
  }

  /// JuCard 落地页 - 跳转到 JuPay 主页并选中 JuCard Tab（第二个 Tab，index=1）
  static startJuCardLanding(BuildContext context) {
    // 跳转到 MSXPayMainPage 并选中第二个 Tab（MSXCardHomePage）
    context.push('${MSXPayRouterManifest.juPayHome}?defaultPageIndex=1');
  }

  ///申请完成
  static startJuCardApplyComplete(BuildContext context) {
    context.pushReplacement(JUCARD_APPLY_COMPLETE);
  }
  ///充值
  static startJuCardRecharge(BuildContext context,String toAccount, String currency,
      String cardId) {
    String path =
        '${JUCARD_RECHARGE}?toAccount=$toAccount&currency=$currency&cardId=$cardId';
    context.push(path);
  }

  static startJuCardAuthorization(BuildContext context,String cardId,String actionNo){
    context.push('${JUCARD_TRADE_AUTHORIZATION}?cardId=$cardId&actionNo=$actionNo');
  }
  static startJuCardQuestion(BuildContext context){
    context.push(JUCARD_QUESTION);
  }
  static final routersList = [
    GoRoute(
        path: JUCARD_MAIN,
        builder: (context, state) {
          return MSXCardMain();
        }),
    GoRoute(
        path: JUCARD_APPLY,
        builder: (context, state) {
          String? status = state.queryParams['status'];
          String? hint = state.queryParams['hint'] ;
          String? applicationId=state.queryParams['applicationId'];
          return MSXApplyJuCard(
            status: status,
            errorHint: hint,
            applicationId: applicationId
          );
        }),
    GoRoute(
        path: JUCARD_RECORDS,
        builder: (context, state) {
          return MSXCardApplyRecords();
        }),
    GoRoute(
        path: JUCARD_CAPITAL_RECORDS,
        builder: (context, state) {
          String cardId = state.queryParams['cardId'] ??'';
          return MSXCardCapitalRecords(cardId: cardId,);
        }),
    GoRoute(
        path: JUCARD_APPLY_SUCCESS,
        builder: (context, state) {
          String? applicationId= state.queryParams['applicationId'];
          return MSXCardApplySuccess(applicationId:applicationId);
        }),
    GoRoute(
        path: JUCARD_LANDING,
        builder: (context, state) {
          return MSXCardNewLandingPage(applyState: -1,);
        }),
    GoRoute(
        path: JUCARD_APPLY_COMPLETE,
        builder: (context, state) {
          return MSXCardApplyComplete();
        }),
    GoRoute(
        path: JUCARD_RECHARGE,
        builder: (context, state) {

          String toAccount = state.queryParams['toAccount'] ??'';
          String cardId = state.queryParams['cardId'] ??'';
          String currency=state.queryParams['currency']??'';
          return MSXCardRechargePage(
            cardId: cardId,
            currency:currency,
            toAccount: toAccount,
          );
        }),
    GoRoute(
        path: JUCARD_TRADE_AUTHORIZATION,
        builder: (context, state) {
          String cardId = state.queryParams['cardId'] ??'';
          String actionNo=state.queryParams['actionNo']??'';
           String transactionAmount=state.queryParams['transactionAmount']??'';
           String transactionCurrency=state.queryParams['transactionCurrency']??'';
           String merchantName=state.queryParams['merchantName']??'';
           String transactionTime=state.queryParams['transactionTime']??'';
           String cardNumber=state.queryParams['cardNumber']??'';
          return MSXCardThreedsAuthorization(cardId:cardId,actionNo:actionNo,transactionAmount:transactionAmount,transactionCurrency:transactionCurrency,merchantName:merchantName,
              transactionTime:transactionTime,cardNumber:cardNumber
          );
        }),

    GoRoute(
        path: JUCARD_QUESTION,
        builder: (context, state) {
          return MSXCardQaPage();
        }),
  ];
}
