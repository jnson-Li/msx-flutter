import 'package:msx/msx_common/msx_common_export.dart';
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
  static const MSX_CARD_MAIN = '/jucard/main';
  static const MSX_CARD_APPLY = '/jucard/apply';
  static const MSX_CARD_RECORDS = '/jucard/records';
  static const MSX_CARD_CAPITAL_RECORDS = '/jucard/capital_records';
  static const MSX_CARD_APPLY_SUCCESS = '/jucard/apply_success';
  static const MSX_CARD_LANDING = '/jucard/landing';
  static const MSX_CARD_APPLY_COMPLETE = '/jucard/apply_compelte';
  static const MSX_CARD_RECHARGE = '/jucard/recharge';
  static const MSX_CARD_TRADE_AUTHORIZATION = '/jucard/authorization';

  static const MSX_CARD_QUESTION = '/jucard/question';

  /// 跳转到 JuPay 主页并选中 JuCard Tab（第二个 Tab，index=1）
  static startMSXCardMainPage(
    BuildContext context,
  ) {
    // 跳转到 MSXPayMainPage 并选中第二个 Tab（MSXCardHomePage）
    context.push('${MSXPayRouterManifest.msxPayHome}?defaultPageIndex=1');
  }

  ///JuCard申请页面
  static startMSXCardApply(BuildContext context,
      {String? status, String? hint,String? applicationId}) {
    context.push('$MSX_CARD_APPLY?status=${status??''}&hint=${hint??''}&applicationId=${applicationId??''}');
  }

  ///JuCard申请记录页面
  static startMSXCardApplyRecords(BuildContext context) {
    context.push(MSX_CARD_RECORDS);
  }

  /// JuCard资金记录
  static startMSXCardCapitalRecords(BuildContext context,String? cardId) {
    context.push('$MSX_CARD_CAPITAL_RECORDS?cardId=$cardId');
  }

  ///申请失败
  static startMSXCardApplySuccess(BuildContext context,String applicationId) {
    context.push('$MSX_CARD_APPLY_SUCCESS?applicationId=$applicationId');
  }

  /// JuCard 落地页 - 跳转到 JuPay 主页并选中 JuCard Tab（第二个 Tab，index=1）
  static startMSXCardLanding(BuildContext context) {
    // 跳转到 MSXPayMainPage 并选中第二个 Tab（MSXCardHomePage）
    context.push('${MSXPayRouterManifest.msxPayHome}?defaultPageIndex=1');
  }

  ///申请完成
  static startMSXCardApplyComplete(BuildContext context) {
    context.pushReplacement(MSX_CARD_APPLY_COMPLETE);
  }
  ///充值
  static startMSXCardRecharge(BuildContext context,String toAccount, String currency,
      String cardId) {
    String path =
        '${MSX_CARD_RECHARGE}?toAccount=$toAccount&currency=$currency&cardId=$cardId';
    context.push(path);
  }

  static startMSXCardAuthorization(BuildContext context,String cardId,String actionNo){
    context.push('${MSX_CARD_TRADE_AUTHORIZATION}?cardId=$cardId&actionNo=$actionNo');
  }
  static startMSXCardQuestion(BuildContext context){
    context.push(MSX_CARD_QUESTION);
  }
  static final routersList = [
    GoRoute(
        path: MSX_CARD_MAIN,
        builder: (context, state) {
          return const MSXCardMain();
        }),
    GoRoute(
        path: MSX_CARD_APPLY,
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
        path: MSX_CARD_RECORDS,
        builder: (context, state) {
          return const MSXCardApplyRecords();
        }),
    GoRoute(
        path: MSX_CARD_CAPITAL_RECORDS,
        builder: (context, state) {
          String cardId = state.queryParams['cardId'] ??'';
          return MSXCardCapitalRecords(cardId: cardId,);
        }),
    GoRoute(
        path: MSX_CARD_APPLY_SUCCESS,
        builder: (context, state) {
          String? applicationId= state.queryParams['applicationId'];
          return MSXCardApplySuccess(applicationId:applicationId);
        }),
    GoRoute(
        path: MSX_CARD_LANDING,
        builder: (context, state) {
          return const MSXCardNewLandingPage(applyState: -1,);
        }),
    GoRoute(
        path: MSX_CARD_APPLY_COMPLETE,
        builder: (context, state) {
          return MSXCardApplyComplete();
        }),
    GoRoute(
        path: MSX_CARD_RECHARGE,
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
        path: MSX_CARD_TRADE_AUTHORIZATION,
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
        path: MSX_CARD_QUESTION,
        builder: (context, state) {
          return const MSXCardQaPage();
        }),
  ];
}
