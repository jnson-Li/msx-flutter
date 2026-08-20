import 'dart:convert';
import 'dart:typed_data';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sign_base.dart';
import 'package:solana/base58.dart';
import 'package:solana/encoder.dart' as solana_encoder;
import 'package:solana/solana.dart' as solana;
import 'package:wallet_core/plugin/wallet_core.g.dart';
import 'package:on_chain/on_chain.dart';

class SignResult {
  late String txId;
}

typedef CloseCallBack = void Function();

class SolSignTransactionDialog extends SignBase {
  final Map<String, dynamic>? data;
  final List<dynamic>? dataList;
  final CloseCallBack closeCallBack;
  final bool isReown;

  const SolSignTransactionDialog({
    super.key,
    this.data,
    this.dataList,
    this.isReown = false,
    super.dappUrlHost,
    required super.chainInfo,
    required this.closeCallBack,
  });

  @override
  State<SolSignTransactionDialog> createState() =>
      _SignTransactionDialogState();
}

class _Instructions {
  String programId;
  String data;

  _Instructions(this.programId, this.data);
}

class _SignTransactionDialogState
    extends SignBaseState<SolSignTransactionDialog> {
  String? raw;
  String? rawMessage;
  dynamic data;
  List<_Instructions> _transactionList = [];

  @override
  void initState() {
    if (widget.data != null) {
      raw = widget.data?["raw"] ?? "";
      rawMessage = widget.data?["rawMessage"] ?? "";
      data = widget.data?["data"] ?? {};
      decodeTransaction();
    } else if (widget.dataList != null) {
      decodeTransactionList();
    }

    super.initState();
  }

  void decodeTransaction() {
    SolanaTransaction transaction =
        SolanaTransaction.deserialize(base64Decode(raw!));
    var list = transaction.message.compiledInstructions;
    var accountKeys = transaction.message.accountKeys;
    _transactionList = list.map((i) {
      String programId = accountKeys[i.programIdIndex].address;
      String data = base58encode(i.data);
      return _Instructions(programId, data);
    }).toList();
    setState(() {});
  }

  void decodeTransactionList() {
    if (widget.dataList != null) {
      _transactionList = [];
      for (var d in widget.dataList!) {
        var raw = d["raw"];
        List<_Instructions> transactionList = [];
        SolanaTransaction transaction =
            SolanaTransaction.deserialize(base64Decode(raw!));
        var list = transaction.message.compiledInstructions;
        var accountKeys = transaction.message.accountKeys;
        transactionList = list.map((i) {
          String programId = accountKeys[i.programIdIndex].address;
          String data = base58encode(i.data);
          return _Instructions(programId, data);
        }).toList();
        _transactionList.addAll(transactionList);
      }
      setState(() {});
    }
  }

  _onTapSignTransactionList() async {
    MSXWeb3AccountService.ins.getPwd(context).then((psw) {
      MSXWeb3AccountService.ins
          .getPrivateKey(pwd: psw, type: MSXChainType.sol)
          .then((privateKey) {
        setState(() {
          rightBtnLoading = true;
        });
        List<dynamic> list = widget.dataList ?? [];
        var futures = list.map((d) {
          var raw = d["raw"];
          return WalletCoreApi()
              .solSignTx(privateKey: privateKey, encodedTx: raw!);
        }).toList();
        Future.wait(futures).then((res) {
          setState(() {
            rightBtnLoading = false;
          });
          var resList = res;
          Navigator.pop(context, resList);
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
  }

  _onTapSignTransaction() async {
    MSXWeb3AccountService.ins.getPwd(context).then((psw) {
      MSXWeb3AccountService.ins
          .getPrivateKey(pwd: psw, type: MSXChainType.sol)
          .then((privateKey) {
        setState(() {
          rightBtnLoading = true;
        });
        WalletCoreApi()
            .solSignTx(privateKey: privateKey, encodedTx: raw!)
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
  }
  _onTapSignTransactionForReown() async {
    MSXWeb3AccountService.ins.getPwd(context).then((psw) {
      MSXWeb3AccountService.ins
          .getPrivateKey(pwd: psw, type: MSXChainType.sol)
          .then((privateKey) async{
        setState(() {
          rightBtnLoading = false;
        });
        final fullKey = base58decode(privateKey);
        final privateKeyBytes = Uint8List.fromList(fullKey.sublist(0, 32));
        var keyPair = await solana.Ed25519HDKeyPair.fromPrivateKeyBytes(
          privateKey: privateKeyBytes,
        );
        final transactionBytes = base64.decode(raw!);
        final signedTx = solana_encoder.SignedTx.fromBytes(
          transactionBytes,
        );
        final signature = await keyPair.sign(
          signedTx.compiledMessage.toByteArray(),
        );
        Navigator.pop(context, signature.toBase58());
      }).catchError((err) {
        XCMToast.error(context.l10n().error_psw);
      });
    });
  }

  @override
  Widget buildContent() {
    return _buildTransaction();
  }

  Widget _buildInstruction(_Instructions instruction) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          width: 0.5,
          color: context.cvColors().divideFirstLine,
        ),
      ),
      width: double.infinity,
      alignment: Alignment.center,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SizedBox(
                width: 70,
                child: Text(
                  "ProgramId",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.font14().copyWith(
                      fontWeight: MSXUIConstants.fontWeight500,
                      color: context.cvColors().textIconRebateHints),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                  child: Text(
                instruction.programId,
                textAlign: TextAlign.end,
                style: context.font12().copyWith(
                    fontWeight: MSXUIConstants.fontWeight400,
                    color: context.cvColors().textFirst),
              )),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SizedBox(
                width: 70,
                child: Text(
                  "Data",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.font14().copyWith(
                      fontWeight: MSXUIConstants.fontWeight500,
                      color: context.cvColors().textIconRebateHints),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                  child: Text(
                instruction.data,
                textAlign: TextAlign.end,
                style: context.font14().copyWith(
                    fontWeight: MSXUIConstants.fontWeight400,
                    color: context.cvColors().textFirst),
              )),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTransaction() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
            child: ListView.builder(
          itemBuilder: (context, index) {
            var instruction = _transactionList[index];
            return _buildInstruction(instruction);
          },
          itemCount: _transactionList.length,
        )),
      ],
    );
  }

  @override
  String getTitle() {
    return context.l10n().dapp_request_title;
  }

  @override
  void onTapRight() async {
    if (widget.isReown) {
      _onTapSignTransactionForReown();
    } else {
      if (widget.dataList?.isNotEmpty == true) {
        _onTapSignTransactionList();
        return;
      }
      _onTapSignTransaction();
    }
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
