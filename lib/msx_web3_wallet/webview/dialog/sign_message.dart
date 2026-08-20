import 'dart:convert';
import 'dart:typed_data';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sign_base.dart';
import 'package:solana/base58.dart';
import 'package:wallet_core/plugin/wallet_core.g.dart';

import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_constant/msx_web3_constant.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';

class SignMessageResult {
  late String signedHexData;
}

typedef CloseCallBack = void Function();
typedef ConfirmCallBack = void Function();

enum SignMessageType {
  SMSignPersonalMessageType,
  SMSignMessageType,
  SMSignTypedMessageType_V1, //ETH_SIGN_TYPE_DATA V1
  SMSignTypedMessageType_V3, //ETH_SIGN_TYPE_DATA V3
  SMSignTypedMessageType_V4, //ETH_SIGN_TYPE_DATA V4
  SMSignSolMessageType, //ETH_SIGN_TYPE_DATA V4
  SMSignTronMessageType //ETH_SIGN_TYPE_DATA V4
}

class SignMessage extends SignBase {
  final String hexData;
  final String? rawData;
  final bool isSignPersonal;
  final SignMessageType signType; // 签名类型
  final CloseCallBack closeCallBack;
  final ConfirmCallBack? confirmCallBack;

  const SignMessage({
    super.key,
    required this.hexData,
    required this.isSignPersonal,
    required this.signType,
    this.rawData,
    required super.chainInfo,
    required super.dappUrlHost,
    required this.closeCallBack,
    this.confirmCallBack,
  });

  @override
  State<SignMessage> createState() => _SignMessageState();
}

class _SignMessageState extends SignBaseState<SignMessage> {
  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {});

    if (widget.dappUrlHost != null && widget.dappUrlHost!.isNotEmpty) {
      MSXWeb3EventsTrackUtil.track(MSXConstants.WEB3_PAGE_DAPP_CONNECT_MODAL,
          properties: MSXWeb3EventsTrackUtil.trackSignPage(
            dappHost: MSXCommonUtils.extractHost(widget.dappUrlHost!),
            dappUrl: widget.dappUrlHost!,
          ));
    }

    super.initState();
  }

  @override
  String getTitle() {
    return context.l10n().dapp_sign_msg_title;
  }

  @override
  String getRightButtonTitle() {
    return context.l10n().dapp_sign_msg_right_btn_title;
  }

  @override
  void onTapRight() {
    // tap right 回调
    if (widget.confirmCallBack != null) {
      widget.confirmCallBack!();
    }

    _onTapSignMessage();
  }

  @override
  void onTapLeft() {
    super.onTapLeft();
    widget.closeCallBack();
  }

  @override
  Widget buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Text(context.l10n().dapp_sign_msg_from,
              textAlign: TextAlign.start,
              style: context.font14().copyWith(
                  fontWeight: MSXUIConstants.fontWeight400,
                  color: context.cvColors().textFirst)),
        ),
        SizedBox(height: 8),
        super.buildHeader()
      ],
    );
  }

  @override
  Widget buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Text(context.l10n().dapp_sign_msg_data,
              textAlign: TextAlign.start,
              style: context.font14().copyWith(
                  fontWeight: MSXUIConstants.fontWeight400,
                  color: context.cvColors().textFirst)),
        ),
        Expanded(
            child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              width: 0.5,
              color: context.cvColors().divideFirstLine,
            ),
          ),
          child: _buildMessage(),
        )),
      ],
    );
  }

  Widget _buildMessage() {
    var data = _getShowMessage();
    var children = [
      Text(
        "You are signing:",
        style: context.font16().copyWith(
            color: context.cvColors().textFirst,
            fontWeight: MSXUIConstants.fontWeight500),
      ),
      const SizedBox(
        height: 16,
      ),
      Text(
        "MSXMessage:",
        style: context.font16().copyWith(
            color: context.cvColors().textFirst,
            fontWeight: MSXUIConstants.fontWeight500),
      ),
      const SizedBox(
        height: 8,
      ),
      Text(
        data,
        style: context.font14().copyWith(color: context.cvColors().textFirst),
      )
    ];
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  String _getShowMessage() {
    var data = widget.rawData != null
        ? _getRawMessage()
        : widget.isSignPersonal
            ? _getPersonalMessage()
            : _getMessage();
    return data;
  }

  /// signMessage
  String _getMessage() {
    if (widget.signType == SignMessageType.SMSignMessageType) {
      try {
        Uint8List byteList = hexToBytes(widget.hexData);
        String info = '';
        try {
          info = utf8.decode(byteList);
        } catch (e) {
          info = widget.hexData;
        }
        return info;
      } catch (e) {
        return widget.hexData;
      }
    } else {
      return widget.hexData;
    }
  }

  /// signPersonalMessage
  String _getPersonalMessage() {
    try {
      String info = '';
      if (widget.signType == SignMessageType.SMSignTronMessageType) {
        return widget.hexData;
      }

      Uint8List byteList = hexToBytes(widget.hexData);
      try {
        info = utf8.decode(byteList);
      } catch (e) {
        info = 'Invalid Signature Info';
      }
      return info;
    } catch (e) {
      String info = 'Invalid Signature Info';
      return info;
    }
  }

  /// signTypeMessage
  String _getRawMessage() {
    return widget.rawData ?? "";
  }

  void _onTapSignMessage() {
    //弹出密码弹窗
    MSXWeb3AccountService.ins.getPwd(context).then((psw) {
      MSXWeb3AccountService.ins
          .getPrivateKey(pwd: psw, type: widget.chainInfo.chainType)
          .then((privateKey) {
        if (widget.chainInfo.isEvm) {
          signEthMessage(privateKey);
        } else {
          signOtherMessage(privateKey);
        }
      }).catchError((err) {
        XCMToast.error(context.l10n().error_psw);
      });
    });
  }

  void signEthMessage(String privateKey) async {
    if (widget.signType == SignMessageType.SMSignPersonalMessageType) {
      try {
        String signedHexData = await WalletCoreApi().ethSignMessage(
            privateKey: privateKey,
            messageType: "message",
            chainId: widget.chainInfo.chainId.toString(),
            message: _getPersonalMessage());
        signedHexData = "0x$signedHexData";

        MSXWeb3EventsTrackUtil.track(MSXConstants.WEB3_EVENT_DAPP_SIGN_REQUEST,
            properties: MSXWeb3EventsTrackUtil.trackSignProperties(
              signType: "personal_sign",
              signMsg: _getPersonalMessage(),
            ));

        Navigator.pop(
            context, SignMessageResult()..signedHexData = signedHexData);
      } catch (e) {
        Navigator.pop(context, e);
      }
    } else if (widget.signType == SignMessageType.SMSignTypedMessageType_V4) {
      try {
        String signedHexData = await WalletCoreApi().ethSignMessage(
            privateKey: privateKey,
            messageType: "typedMessage",
            chainId: widget.chainInfo.chainId.toString(),
            message: _getMessage());
        signedHexData = "0x$signedHexData";

        MSXWeb3EventsTrackUtil.track(MSXConstants.WEB3_EVENT_DAPP_SIGN_REQUEST,
            properties: MSXWeb3EventsTrackUtil.trackSignProperties(
              signType: "eth_signTypedData_v4",
              signMsg: _getMessage(),
            ));

        Navigator.pop(
            context, SignMessageResult()..signedHexData = signedHexData);
      } catch (e) {
        Navigator.pop(context, e);
      }
    } else {
      Navigator.pop(context);
    }
  }

  void signOtherMessage(String privateKey) async {
    if (widget.signType == SignMessageType.SMSignSolMessageType) {
      try {
        String signature = await WalletCoreApi().solSignMessage(
            privateKey: privateKey, message: _getPersonalMessage());
        final hexRes = "${bytesToHex(base58decode(signature))}";

        MSXWeb3EventsTrackUtil.track(MSXConstants.WEB3_EVENT_DAPP_SIGN_REQUEST,
            properties: MSXWeb3EventsTrackUtil.trackSignProperties(
              signType: "personal_sign",
              signMsg: _getPersonalMessage(),
            ));

        Navigator.pop(context, SignMessageResult()..signedHexData = hexRes);
      } catch (e) {
        Navigator.pop(context, e);
      }
    } else if (widget.signType == SignMessageType.SMSignTronMessageType) {
      try {
        String signedHexData = await WalletCoreApi().tronSignMessage(
            privateKey: privateKey, message: _getPersonalMessage());
        signedHexData = "0x$signedHexData";

        MSXWeb3EventsTrackUtil.track(MSXConstants.WEB3_EVENT_DAPP_SIGN_REQUEST,
            properties: MSXWeb3EventsTrackUtil.trackSignProperties(
              signType: "personal_sign",
              signMsg: _getPersonalMessage(),
            ));

        Navigator.pop(
            context, SignMessageResult()..signedHexData = signedHexData);
      } catch (e) {
        Navigator.pop(context, e);
      }
    } else {
      Navigator.pop(context);
    }
  }
}
