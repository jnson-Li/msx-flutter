import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_apis/web_socket/p2p_chat_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/web_socket_manager.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';

abstract class MSXP2pChatMessageListener {
  void didReceiveP2pChatMessage(MSXP2pMessageItem data);

  void didReceiveP2pChatConnectStatus(bool status);
}

abstract class MSXP2pChatRepository {
  MSXP2pChatRepository({this.delegate});

  MSXP2pChatMessageListener? delegate;

  /// 开始订阅
  void chatLogin() {
    _chatLogin();
  }

  /// 停止订阅
  void chatLogout() {
    _chatLogout();
  }

  ///发送消息
  void sendMsg({String? orderId, String? message, P2pMessageType? type}) {
    _sendMsg(orderId: orderId, message: message, type: type);
  }

  /// otc 聊天登录
  void _chatLogin() {
    _otcChatLoginFollow();
  }

  void _otcChatLoginFollow();

  ///otc 聊天退出
  void _chatLogout() {
    _otcChatLogoutFollow();
  }

  void _otcChatLogoutFollow();

  void _sendMsg({String? orderId, String? message, P2pMessageType? type}) {
    _sendMsgFollow(orderId: orderId, message: message, type: type);
  }

  void _sendMsgFollow({String? orderId, String? message, P2pMessageType? type});

   void leaveServer();

   void initChartWs();
}

class MSXP2pChatWsRepository extends MSXP2pChatRepository with P2pPrivateListener {

  bool _isLoginSuccess = false;

  MSXP2pChatWsRepository({
    super.delegate,
  });

  @override
  void initChartWs() {
    P2pPrivateWsManager().initChatWs();
    P2pPrivateWsManager().addListener(this);
  }

  @override
  void _otcChatLoginFollow() {
    // P2pPrivateWsManager().addOtcChat(P2pPrivateEvent.login);
    P2pPrivateWsManager().addListener(this);
  }

  @override
  void _otcChatLogoutFollow() {
    P2pPrivateWsManager().addOtcChat(P2pPrivateEvent.logout);
    P2pPrivateWsManager().removeListener(this);
  }

  @override
  void networkDidChanged(WebSocketManager manager, bool isConnected) {
     if(isConnected){
       if(MSXUserInfoManager().isLogin()){
         P2pPrivateWsManager().addOtcChat(P2pPrivateEvent.login);
       }
     }else{
       _isLoginSuccess = false;
       delegate?.didReceiveP2pChatConnectStatus(false);
     }
  }

  @override
  void didReceiveP2pChatMessage(
      P2pPrivateWsManager manager, MSXP2pMessageItem otcMessageItem) {
    if (otcMessageItem.receiveUserId.toString() == '0' ||
        otcMessageItem.sendUserId.toString() == '0') {
      otcMessageItem.contentStr?.let((self) {
        final context = Global.navigatorKey.currentContext;
        if(context != null && context.mounted){
          var value = MSXLocalizationUtils.getString(context,self);
          otcMessageItem.contentStr = value;
          delegate?.didReceiveP2pChatMessage(otcMessageItem);
        }
      });
    } else {
      delegate?.didReceiveP2pChatMessage(otcMessageItem);
    }
  }

  @override
  void didReceiveP2pChatLoginSuccess(bool isChatLogin) {
    _isLoginSuccess = isChatLogin;
    delegate?.didReceiveP2pChatConnectStatus(isChatLogin);
  }

  @override
  void _sendMsgFollow(
      {String? orderId, String? message, P2pMessageType? type}) {
    // if(_isLoginSuccess){
      P2pPrivateWsManager().addOtcChat(P2pPrivateEvent.sendMsg,
          orderId: orderId, message: message, type: type);
    // }else{
    //   BuildContext? context = Global.navigatorKey.currentState?.context;
    //   context?.let((self) {
    //     XCMToast.warning(self.l10n().p2p_chat_lose_connect);
    //   });
    // }
  }

  @override
  void leaveServer(){
    P2pPrivateWsManager().leaveServer();
  }

  bool isLoginSuccess(){
    return _isLoginSuccess;
  }
}
