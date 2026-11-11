import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_apply.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_apply_records.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_apply_state.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_apply_success.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_capital_records.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_main.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_new_landing.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_qa_page.dart';
import 'package:msx/msx_pay/msx_card/msx_pages/msx_cexcard_threeds_authorization.dart';

class MSXCardRouters {
  static const MSX_CARD_MAIN = '/jucard/main';
  static const MSX_CARD_APPLY = '/jucard/apply';
  static const MSX_CARD_RECORDS = '/jucard/records';
  static const MSX_CARD_CAPITAL_RECORDS = '/jucard/capital_records';
  static const MSX_CARD_APPLY_SUCCESS = '/jucard/apply_success';
  static const MSX_CARD_LANDING = '/jucard/landing';
  static const MSX_CARD_APPLY_COMPLETE = '/jucard/apply_compelte';
  static const MSX_CARD_TRADE_AUTHORIZATION = '/jucard/authorization';

  static const MSX_CARD_QUESTION = '/jucard/question';

  static void startMSXCardMainPage(BuildContext context) {
    context.push(MSX_CARD_MAIN);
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

  static void startMSXCardLanding(BuildContext context) {
    context.push(MSX_CARD_LANDING);
  }

  ///申请完成
  static startMSXCardApplyComplete(BuildContext context) {
    context.pushReplacement(MSX_CARD_APPLY_COMPLETE);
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
