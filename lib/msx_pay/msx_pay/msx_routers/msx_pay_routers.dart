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
  static final List<GoRoute> msxPayRoutes = [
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
  static const msxPayHome = '/ju_pay_home';
  static const msxPayScan = '$msxPayHome/scan';
  static const msxPayPay = '$msxPayHome/pay';
  static const msxPayReceive = '$msxPayHome/receive';
  static const msxPayTransfer = '$msxPayHome/transfer';
  static const msxPayTopup = '$msxPayHome/topup';
  static const msxPayRedpacket = '$msxPayHome/redpacket';
  static const msxPayEnterAmount = '$msxPayHome/enter_amount';
  static const msxPayQrPage = '$msxPayHome/qr';
  static const msxPayUserCenterPage = '$msxPayHome/user_center';
  static const msxPaySettingPage = '$msxPayHome/setting';
  static const MSXPaySettingPayPwdPage = '$msxPayHome/setting_pwd';
  static const MSXPayPaymentOrderPage = '$msxPayHome/setting_payment_order';
  static const MSXPayConfirmPayPwdPage = '$msxPayHome/confirm_pwd';
  static const MSXPayTransferRecordPage = '$msxPayHome/transaction_record';
  static const MSXPayQrSettingReceivePage = '$msxPayHome/qr_setting_receive';
  static const MSXPayLimitPaymentPage = '$msxPayHome/limit_payment';
  static const MSXPayTransferRecordInfoPage = '$msxPayHome/transaction_record_info';
  static const MSXPayTransferPaymentInfoPage = '$msxPayHome/transaction_payment_info';
  static const MSXPayOrderRecordPage = '$msxPayHome/order_record';
  static const MSXPayOrderRecordInfoPage = '$msxPayHome/order_record_info';
  static const MSXPayOrderPaymentInfoPage = '$msxPayHome/order_payment_info';
  static const MSXPaySavoBuy = '$msxPayHome/savo_buy';
  static const MSXPaySavoOrder = '$msxPayHome/savo_order';
  static const MSXPaySavoBankCard = '$msxPayHome/savo_bank_card';
  static const MSXPayCardManagementPage = '$msxPayHome/card_management';
  static const MSXPayAEONEnterAmountPage = '$msxPayHome/aeon_enter_amount';
  static const MSXPayAEONPayConfirmPage = '$msxPayHome/aeon_pay_confirm';
  static const MSXPayKrwBankManagePage = '$msxPayHome/krw_manage_bank';
  static const MSXPayKrwAddBankCardPage = '$msxPayHome/krw_add_bank_card';
  static const MSXPayKrwAppealPage = '$msxPayHome/krw_order_appeal';
  static const MSXPayConfirmOrderlPage = '$msxPayHome/krw_confirm_order';
  static const MSXPayOrderlPage = '$msxPayHome/krw_order';
  static const MSXPayKrwOrderInfoPage = '$msxPayHome/krw_order_info';
  static const MSXPayGatewayConfirmPayPage = '$msxPayHome/gateway_confirm_pay';
  static const MSXPayGatewayTransferInfoPage = '$msxPayHome/gateway_transfer_info';
  static const MSXPayRemittanceHomePage = '$msxPayHome/remittance_home';
  static const MSXPayRemittanceBandCardsPage = '$msxPayHome/remittance_band_cards';
  static const MSXPayRemittanceAddBankCard = '$msxPayHome/remittance_add_bank_card';
  static const MSXPayRemittanceConfirmOrder = '$msxPayHome/remittance_confirm_order';
  static const MSXPayRemittanceOrderDetail = '$msxPayHome/remittance_order_detail';
  static const MSXPayRemittancePaymentType = '$msxPayHome/remittance_payment_type';
  static const MSXPayVndOrderPage = '$msxPayHome/vnd_order';
  static const MSXPayVndConfirmOrderPage = '$msxPayHome/vnd_confirm_order';
  static const MSXPayConfirmPayment = '$msxPayHome/confirm_payment';
  static const MSXPayAssetsDetail = '$msxPayHome/assets_detail';
  static const MSXPayDepositConfirmOrder = '$msxPayHome/deposit_confirm_order';

}
