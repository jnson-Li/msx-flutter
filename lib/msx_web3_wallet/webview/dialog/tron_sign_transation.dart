import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sign_base.dart';
import 'package:wallet_core/plugin/wallet_core.g.dart';

class SignResult {
  late String txId;
}

typedef CloseCallBack = void Function();

class TronSignTransactionDialog extends SignBase {
  final Map<String, dynamic> data;
  final CloseCallBack closeCallBack;

  const TronSignTransactionDialog({
    super.key,
    required this.data,
    super.dappUrlHost,
    required super.chainInfo,
    required this.closeCallBack,
  });

  @override
  State<TronSignTransactionDialog> createState() =>
      _SignTransactionDialogState();
}

class _SignTransactionDialogState
    extends SignBaseState<TronSignTransactionDialog> {
  late String txID;
  late dynamic transaction;
  late String rawData;

  @override
  void initState() {
    transaction = widget.data["transaction"] ?? {};
    txID = transaction["txID"] ?? "";
    rawData = transaction["raw_data_hex"] ?? "";
    super.initState();
  }

  _onTapSignTransaction() async {
    MSXLoading.show();
    try {
      MSXLoading.dismiss();
      MSXWeb3AccountService.ins.getPwd(context).then((psw) {
        MSXWeb3AccountService.ins
            .getPrivateKey(pwd: psw, type: MSXChainType.tron)
            .then((privateKey) {
          setState(() {
            rightBtnLoading = true;
          });
          WalletCoreApi()
              .tronSignTxId(privateKey: privateKey, txId: txID)
              .then((res) {
            setState(() {
              rightBtnLoading = false;
            });
            Navigator.pop(context, SignResult()..txId = res);
          }).catchError((e) {
            setState(() {
              rightBtnLoading = false;
            });
            Navigator.pop(context, e);
          });
        }).catchError((err) {
          XCMToast.error(context.l10n().error_psw);
        });
      });
    } catch (e) {
      MSXLoading.dismiss();
    }
  }

  @override
  Widget buildContent() {
    return _buildTransaction();
  }

  Widget _buildTransaction() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n().futures_contract_info,
            style: context.font14().copyWith(
                fontWeight: MSXUIConstants.fontWeight500,
                color: context.cvColors().textIconRebateHints)),
        const SizedBox(height: 12),
        Expanded(
            child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              width: 0.5,
              color: context.cvColors().divideFirstLine,
            ),
          ),
          child: SingleChildScrollView(
            child: Text(rawData),
          ),
        ))
      ],
    );
  }

  @override
  String getTitle() {
    return context.l10n().dapp_request_title;
  }

  @override
  void onTapRight() async {
    _onTapSignTransaction();
  }

  @override
  void onTapLeft() {
    super.onTapLeft();
    widget.closeCallBack();
  }

  @override
  bool getEnableRightButton() {
    return true;
  }
}
