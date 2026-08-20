import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_apis/web_socket/web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/jc_web_socket.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_two_fa_result_obs.dart';

enum P2pMessageType {
  ///文本
  text(1),

  ///图片
  image(2),

  ///视频
  video(3);

  const P2pMessageType(this.value);

  final int value;

  static P2pMessageType? fromString(dynamic value) =>
      P2pMessageType.values.firstOrNullWhere((element) => element.value == value);
}

enum P2pPrivateEvent {
  ///消息
  sendMsg('SENDMSG'),

  ///登录
  login('LOGIN'),

  ///退出
  logout('LOGOUT');

  const P2pPrivateEvent(this.value);

  final String value;

  static P2pPrivateEvent? fromString(dynamic value) =>
      P2pPrivateEvent.values.firstOrNullWhere((element) => element.value == value);
}

class P2pPrivateTopic implements Topic {
  P2pPrivateTopic(this.event);

  /// 订阅的事件
  final P2pPrivateEvent event;

  @override
  String get key => event.value;

  static P2pPrivateTopic? fromString(String value) {
    final event = P2pPrivateEvent.fromString(value);
    if (event != null) {
      return P2pPrivateTopic(event);
    } else {
      return null;
    }
  }
}

class P2pPrivateListener implements Listener {
  //接受到otc聊天的消息
  void didReceiveP2pChatMessage(P2pPrivateWsManager manager, MSXP2pMessageItem otcMessageItem) {}

  //接收到otc聊天登录成功
  void didReceiveP2pChatLoginSuccess(bool isChatLogin) {}

  @override
  void didReceiveResponseData(WebSocketManager manager, int code, String message, String? id) {}

  @override
  void networkDidChanged(WebSocketManager manager, bool isConnected) {}
}

class P2pPrivateWsManager extends WebSocketManager implements MSXStreamHostEventObserver {
  static final P2pPrivateWsManager _manager = P2pPrivateWsManager._internal();

  factory P2pPrivateWsManager() {
    return _manager;
  }

  P2pPrivateWsManager._internal();

  void initChatWs() {
    MSXHostAppRepository().addObserver(this);
    wsService = JCWebSocket(() {
      return '${MSXLineSwitchManager().spotWssUrl}/im';
    }, this);
  }

  @override
  void parseData(Map<String, dynamic> json) {
    String? businessType = json['businessType'];
    String? method = json['method'];
    if (method == 'LOGIN') {
      var msg = json['code'];
      if (msg == 0 || msg == 200) {
        for (var element in listeners) {
          if (element is P2pPrivateListener) {
            element.didReceiveP2pChatLoginSuccess(true);
          }
        }
      } else {
        if (MSXUserInfoManager().isLogin()) {
          P2pPrivateWsManager().addOtcChat(P2pPrivateEvent.login);
        }
      }
    }
    if (businessType != null) {
      if (businessType == 'OTC') {
        final item = MSXP2pMessageItem.fromJson(json);
        for (var element in listeners) {
          if (element is P2pPrivateListener) {
            element.didReceiveP2pChatMessage(this, item);
          }
        }
      }
    }
  }

  @override
  void streamHostChanged(String? host) {
    wsService.rebindServer();
  }

  void leaveServer() {
    wsService.leaveServer();
  }
}
