import 'package:dartx/dartx.dart';
import 'package:msx/msx_pay/msx_aeon/msx_pay_aeon_enter_amount_page.dart';
import 'package:msx/msx_pay/msx_aeon/msx_pay_aeon_pay_confirm_page.dart';
import 'package:msx/msx_pay/msx_gateway/msx_pay_gateway_confirm_pay_page.dart';
import 'package:msx/msx_pay/msx_gateway/msx_pay_gateway_transfer_info_page.dart';
import 'package:msx/msx_pay/msx_krw/msx_bank/msx_pay_krw_add_bank_page.dart';
import 'package:msx/msx_pay/msx_krw/msx_bank/msx_pay_krw_bank_manage_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_arg/msx_pay_order_arg.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_info/msx_pay_order_record_krw_info_page.dart';
import 'package:msx/msx_pay/msx_deposit/msx_page/msx_pay_order_confirm_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_arg/msx_pay_transfer_arg.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_info/msx_pay_transfer_payment_info_page.dart';
import 'package:msx/msx_pay/msx_vnd/msx_order/msx_pay_vnd_confirm_order_page.dart';
import 'package:msx/msx_pay/msx_vnd/msx_order/msx_pay_vnd_order_detail_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_main/msx_pay_main_page.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_pay/msx_aeon/msx_pay_payment_order_info_page.dart';
import 'package:msx/msx_pay/msx_krw/msx_appeal/msx_pay_krw_appeal_page.dart';
import 'package:msx/msx_pay/msx_krw/msx_model/msx_pay_krw_model.dart';
import 'package:msx/msx_pay/msx_krw/msx_order/msx_pay_krw_confirm_order_page.dart';
import 'package:msx/msx_pay/msx_krw/msx_order/msx_pay_krw_order_detail_page.dart';
import 'package:msx/msx_pay/msx_savo/msx_pages/msx_cexpay_savo_band_manager_page.dart';
import 'package:msx/msx_pay/msx_savo/msx_pages/msx_cexpay_savo_deposit_page.dart';
import 'package:msx/msx_pay/msx_savo/msx_pages/msx_cexpay_savo_order.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_card/msx_pay_card_management_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_enter_amount_page_args.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_cexpay_transfer_by_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_info/msx_pay_order_record_info_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_pay_order_record_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_receive/msx_pay_qr_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_receive/msx_pay_qr_setting_receive_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_setting/msx_pay_confirm_pay_pwd_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_setting/msx_pay_limit_payment_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_setting/msx_pay_setting_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_setting/msx_pay_setting_pay_pwd_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_setting/msx_pay_setting_payment_order_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_info/msx_pay_transfer_record_info_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_pay_enter_amount_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_pay_transfer_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_pay_transfer_record_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_cexpay_transfer_confirm_order_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_main/msx_cexpay_assets_detail_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_model/msx_cexpay_remittance_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_page/msx_cexpay_remittance_add_bank.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_page/msx_cexpay_remittance_bank_cards.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_page/msx_cexpay_remittance_confirm_order.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_page/msx_cexpay_remittance_home.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_page/msx_cexpay_remittance_order_detail.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_page/msx_cexpay_remittance_payment_type.dart';
import 'package:msx/msx_pay/msx_pay/msx_user/msx_pay_personal_center_page.dart';


class MSXPayRouters {
  static final List<GoRoute> juPayRoutes = [
    GoRoute(
      path: '/ju_pay_home',
      builder: (context, state) {
        String? qrcode = state.queryParams['qrcode'];
        int defaultPageIndex = int.tryParse(state.queryParams['defaultPageIndex'] ?? '0') ?? 0;
        return MSXPayMainPage(qrcode: qrcode, defaultPageIndex: defaultPageIndex);
      },
      routes: [
        GoRoute(
          path: 'receive',
          builder: (context, state) => const MSXPayQrPage(),
        ),
        GoRoute(
          path: 'transfer',
          builder: (context, state) {
            String type = state.queryParams['type'] ?? '';
            final args = state.extra as MSXPayTransferByModel;
            return MSXPayTransferPage(args, type);
          },
        ),
        // GoRoute(
        //   path: 'topup',
        //   builder: (context, state) => const MSXPayHomePage(),
        // ),
        // GoRoute(
        //   path: 'redpacket',
        //   builder: (context, state) => const MSXPayHomePage(),
        // ),
        GoRoute(
          path: 'enter_amount',
          builder: (context, state) {
            final args = state.extra as MSXPayEnterAmountPageArgs?;
            return MSXPayEnterAmountPage(enterAmoutPageArgs: args);
          },
        ),
        GoRoute(
          path: 'qr',
          builder: (context, state) => const MSXPayQrPage(),
        ),
        GoRoute(
          path: 'user_center',
          builder: (context, state) => const MSXPayPersonalCenterPage(),
        ),
        GoRoute(
          path: 'setting',
          builder: (context, state) => const MSXPaySettingPage(),
        ),
        GoRoute(
          path: 'setting_pwd',
          builder: (context, state) {
            String? faResultId = state.queryParams['faResultId'];
            return MSXPaySettingPayPwdPage(
              faResultId: faResultId ?? '',
            );
          },
        ),
        GoRoute(
          path: 'setting_payment_order',
          builder: (context, state) => const MSXPayPaymentOrderPage(),
        ),
        GoRoute(
          path: 'confirm_pwd',
          builder: (context, state) {
            String pin = state.queryParams['pin'] ?? '';
            String? faResultId = state.queryParams['faResultId'];
            return MSXPayConfirmPayPwdPage(
              pin: pin,
              faResultId: faResultId ?? '',
            );
          },
        ),
        GoRoute(
          path: 'transaction_record',
          builder: (context, state) => const MSXPayTransferRecordPage(),
        ),
        GoRoute(
          path: 'qr_setting_receive',
          builder: (context, state) => const MSXPayQrSettingReceivePage(),
        ),
        GoRoute(
          path: 'limit_payment',
          builder: (context, state) => const MSXPayLimitPaymentPage(),
        ),
        GoRoute(
          path: 'transaction_record_info',
          builder: (context, state) {
            final args = state.extra as MSXPayTransactionRecordInfoArgs;
            return MSXPayTransferRecordInfoPage(
              args: args,
            );
          },
        ),
        GoRoute(
          path: 'transaction_payment_info',
          builder: (context, state) {
            final args = state.extra as MSXPayTransactionRecordInfoArgs;
            return MSXPayTransferPaymentInfoPage(
              args: args,
            );
          },
        ),
        GoRoute(
          path: 'order_record',
          builder: (context, state) {
            final backPath = state.queryParams['backPath'];
            int index = state.queryParams['index']?.toIntOrNull()??0;

            return MSXPayOrderRecordPage(backPath: backPath,index: index,);
          },
        ),
        GoRoute(
          path: 'order_record_info',
          builder: (context, state) {
            final args = state.extra as MSXPayOrderRecordInfoArgs;
            return MSXPayOrderRecordInfoPage(
              args: args,
            );
          },
        ),
        GoRoute(
          path: 'order_payment_info',
          builder: (context, state) {
            final args = state.extra as MSXPayPaymentOrderInfoArgs;
            return MSXPayPaymentOrderInfoPage(
              args: args,
            );
          },
        ),
        GoRoute(
          path: 'savo_buy',
          builder: (context, state) {
            String? cryptoCurrency = state.queryParams['cryptoCurrency'];
            String? fiatAmount = state.queryParams['fiatAmount'];
            String? fiatCurrency = state.queryParams['fiatCurrency'];
            String? channel=state.queryParams['channel'];
            return MSXSavoDepositPage(
              cryptoCurrency: cryptoCurrency,
              fiatAmount: fiatAmount,
              fiatCurrency: fiatCurrency,
              channel: channel,
            );
          },
        ),
        GoRoute(
            path: 'savo_order',
            builder: (context, state) {
              return const MSXPaySavoOrder();
            }),
        GoRoute(
            path: "deposit_confirm_order",
            builder: (context, state) {
              String? channelCode = state.queryParams['channelCode'] ?? "";
              dynamic extra = state.extra;
              return MSXPayOrderConfirmPage(channelCode: channelCode,extra: extra,);
            }),
        GoRoute(
          path: 'card_management',
          builder: (context, state) {
            return const MSXPayCardManagementPage();
          },
        ),
        GoRoute(
          path: 'savo_bank_card',
          builder: (context, state) {
            int? channelId = state.queryParams['channelId']?.toIntOrNull() ?? 0;
            String? currency = state.queryParams['currency'];
            return MSXPaySavoBankManager(
              channelId: channelId,
              currency: currency,
            );
          },
        ),
        GoRoute(
          path: 'aeon_enter_amount',
          builder: (context, state) {
            return MSXJpAeonEnterAmountPage();
          },
        ),
        GoRoute(
          path: 'aeon_pay_confirm',
          builder: (context, state) {
            return MSXJpAeonPayConfirmPage();
          },
        ),
        GoRoute(
          path: 'krw_manage_bank',
          builder: (context, state) {
            return const MSXPayKrwBankManagePage();
          },
        ),
        GoRoute(
          path: 'krw_add_bank_card',
          builder: (context, state) {
            return const MSXPayKrwAddBankPage();
          },
        ),
        GoRoute(
          path: 'krw_order_appeal',
          builder: (context, state) {
            final args = state.extra as MSXPayOrderRecordInfoArgs;
            return MSXPayKrwAppealPage(
              args: args,
            );
          },
        ),
        GoRoute(
          path: 'krw_confirm_order',
          builder: (context, state) {
            final args = state.extra as MSXKrwPaymentModel;
            return MSXPayKrwConfirmOrderPage(args);
          },
        ),
        GoRoute(
          path: 'krw_order',
          builder: (context, state) {
            String? txId = state.queryParams['txId'] ?? '';
            String? channelCode = state.queryParams['channelCode'] ?? '';
            MSXPayOrderRecordInfoArgs? args =
                (state.extra != null) ? (state.extra as MSXPayOrderRecordInfoArgs) : null;
            return MSXPayKrwOrderDetail(txId, channelCode, args);
          },
        ),
        GoRoute(
          path: 'vnd_order',
          builder: (context, state) {
            String? orderData = state.extra?.toString();
            String? channelCode = state.queryParams['channelCode'] ?? '';
            return MSXPayVndOrderDetailPage(
              orderInfo: orderData,
              channelCode: channelCode,
            );
          },
        ),
        GoRoute(
          path: 'vnd_confirm_order',
          builder: (context, state) {
            final args = state.extra as MSXKrwPaymentModel?;
            return MSXPayVndConfirmOrderPage(args);
          },
        ),
        GoRoute(
          path: 'krw_order_info',
          builder: (context, state) {
            final args = state.extra as MSXPayOrderRecordInfoArgs;
            return MSXPayOrderRecordKrwInfoPage(
              args: args,
            );
          },
        ),
        GoRoute(
          path: 'gateway_confirm_pay',
          builder: (context, state) {
            final args = state.extra as MSXPayEnterAmountPageArgs?;
            return MSXPayGatewayConfirmPayPage(enterAmountPageArgs: args);
          },
        ),
        GoRoute(
          path: 'gateway_transfer_info',
          builder: (context, state) {
            final args = state.extra as MSXPayTransactionRecordInfoArgs?;
            return MSXPayGatewayTransferInfoPage(args: args);
          },
        ),
        GoRoute(
          path: 'remittance_home',
          builder: (context, state) {
            return const MSXJpRemittanceHome();
          },
        ),
        GoRoute(
          path: 'remittance_band_cards',
          builder: (context, state) {
            String? type = state.queryParams['type'] ?? '';
            int? isManagerCard =
                int.tryParse(state.queryParams['isManagerCard'] ?? "0");
            return MSXJpRemittanceBankCard(type,
                isManagerCard: isManagerCard == 1);
          },
        ),
        GoRoute(
          path: 'remittance_add_bank_card',
          builder: (context, state) {
            String? type = state.queryParams['type']?? '';
            MSXRemittanceModel? args;
            if(state.extra!=null) {
              args= state.extra as MSXRemittanceModel;
            }
            return MSXJpRemiitanceAddBank(type,model: args,);
          },
        ),
        GoRoute(
          path: 'remittance_confirm_order',
          builder: (context, state) {
            return const MSXJpRemittanceConfirmOrder();
          },
        ),
        GoRoute(
          path: 'remittance_order_detail',
          builder: (context, state) {
            String? orderId = state.queryParams['orderId']??'';
            String  txId=state.queryParams['txId']??'';
            return MSXJpRemittanceOrderDettail(orderId,txId);
          },
        ),
        GoRoute(
          path: 'remittance_payment_type',
          builder: (context, state) {
            return const MSXJpRemittancePaymentType();
          },
        ),
        GoRoute(
          path: 'confirm_payment',
          builder: (context, state) {
            final args = state.extra as MSXPayEnterAmountPageArgs?;
            return MSXPayTransferConfirmOrderPage(enterAmoutPageArgs: args);
          },
        ),GoRoute(
          path: 'assets_detail',
          builder: (context, state) {
            return const MSXPayAssetsDetailPage();
          },
        )
      ],
    ),
  ];
}

class MSXPayRouterManifest {
  static const juPayHome = '/ju_pay_home';
  static const juPayScan = '$juPayHome/scan';
  static const juPayPay = '$juPayHome/pay';
  static const juPayReceive = '$juPayHome/receive';
  static const juPayTransfer = '$juPayHome/transfer';
  static const juPayTopup = '$juPayHome/topup';
  static const juPayRedpacket = '$juPayHome/redpacket';
  static const juPayEnterAmount = '$juPayHome/enter_amount';
  static const juPayQrPage = '$juPayHome/qr';
  static const juPayUserCenterPage = '$juPayHome/user_center';
  static const juPaySettingPage = '$juPayHome/setting';
  static const MSXPaySettingPayPwdPage = '$juPayHome/setting_pwd';
  static const MSXPayPaymentOrderPage = '$juPayHome/setting_payment_order';
  static const MSXPayConfirmPayPwdPage = '$juPayHome/confirm_pwd';
  static const MSXPayTransferRecordPage = '$juPayHome/transaction_record';
  static const MSXPayQrSettingReceivePage = '$juPayHome/qr_setting_receive';
  static const MSXPayLimitPaymentPage = '$juPayHome/limit_payment';
  static const MSXPayTransferRecordInfoPage = '$juPayHome/transaction_record_info';
  static const MSXPayTransferPaymentInfoPage = '$juPayHome/transaction_payment_info';
  static const MSXPayOrderRecordPage = '$juPayHome/order_record';
  static const MSXPayOrderRecordInfoPage = '$juPayHome/order_record_info';
  static const JuPayOrderPaymentInfoPage = '$juPayHome/order_payment_info';
  static const JuPaySavoBuy = '$juPayHome/savo_buy';
  static const MSXPaySavoOrder = '$juPayHome/savo_order';
  static const JuPaySavoBankCard = '$juPayHome/savo_bank_card';
  static const MSXPayCardManagementPage = '$juPayHome/card_management';
  static const JuPayAEONEnterAmountPage = '$juPayHome/aeon_enter_amount';
  static const JuPayAEONPayConfirmPage = '$juPayHome/aeon_pay_confirm';
  static const MSXPayKrwBankManagePage = '$juPayHome/krw_manage_bank';
  static const JuPayKrwAddBankCardPage = '$juPayHome/krw_add_bank_card';
  static const MSXPayKrwAppealPage = '$juPayHome/krw_order_appeal';
  static const JuPayConfirmOrderlPage = '$juPayHome/krw_confirm_order';
  static const JuPayOrderlPage = '$juPayHome/krw_order';
  static const JuPayKrwOrderInfoPage = '$juPayHome/krw_order_info';
  static const MSXPayGatewayConfirmPayPage = '$juPayHome/gateway_confirm_pay';
  static const MSXPayGatewayTransferInfoPage = '$juPayHome/gateway_transfer_info';
  static const JuPayRemittanceHomePage = '$juPayHome/remittance_home';
  static const JuPayRemittanceBandCardsPage = '$juPayHome/remittance_band_cards';
  static const JuPayRemittanceAddBankCard = '$juPayHome/remittance_add_bank_card';
  static const JuPayRemittanceConfirmOrder = '$juPayHome/remittance_confirm_order';
  static const JuPayRemittanceOrderDetail = '$juPayHome/remittance_order_detail';
  static const JuPayRemittancePaymentType = '$juPayHome/remittance_payment_type';
  static const JuPayVndOrderPage = '$juPayHome/vnd_order';
  static const MSXPayVndConfirmOrderPage = '$juPayHome/vnd_confirm_order';
  static const JuPayConfirmPayment = '$juPayHome/confirm_payment';
  static const JuPayAssetsDetail = '$juPayHome/assets_detail';
  static const JuPayDepositConfirmOrder = '$juPayHome/deposit_confirm_order';

}
