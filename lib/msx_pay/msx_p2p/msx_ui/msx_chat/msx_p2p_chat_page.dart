import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:flutter_popup/flutter_popup.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:msx/msx_apis/msx_starter/msx_starter_repository.dart';
import 'package:msx/msx_apis/web_socket/p2p_chat_socket_manager.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_image_picker_util.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_permission_utils.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_chat_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_utils/msx_p2p_utils.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_chat/msx_chat_item_widget.dart';

class MSXP2pChatPage extends StatefulWidget {
  const MSXP2pChatPage({super.key, required this.orderId, this.fromPage});

  final String orderId;
  final String? fromPage;

  @override
  MSXP2pChatPageState createState() => MSXP2pChatPageState();
}

class MSXP2pChatPageState extends State<MSXP2pChatPage>
    with LifecycleAware, LifecycleMixin
    implements MSXP2pChatMessageListener {
  final MSXP2pRepository _otcRepository = MSXP2pRepository();

  late final MSXP2pChatRepository _otcChatRepository =
      MSXP2pChatWsRepository(delegate: this);

  final TextEditingController _controller = TextEditingController();

  //订单详情
  MSXP2pOrderDetailModel? _otcOrderDetailModel;

  //服务器时间
  MSXServiceTime? _serviceTime;

  Timer? _timer;

  final MSXImagePickerUtil _imagePickerUtil = MSXImagePickerUtil();

  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  // OtcMessageModel? _otcMessageModel;

  //消息列表
  final List<MSXP2pMessageItem> _list = [];

  int pageNo = 1;
  int pageTotal = 1;
  String _msgId = '0';

  final ScrollController _scrollController = ScrollController();

  MSXP2pOrderStatus? _status; //订单状态
  String? _countDownStr;

  bool? _p2pChatConnectStatus; //p2p聊天登录状态
  int followStatus = 0;
  bool isShowMore = false; //显示关注和拉黑

  @override
  void initState() {
    super.initState();
    _getHistoryMessage();
    _otcChatRepository.initChartWs();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    _chatLogout();
    _otcChatRepository.leaveServer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String? title = MSXUserInfoManager().userId == _otcOrderDetailModel?.sellUserId
        ? _otcOrderDetailModel?.buyUserId ==
                _otcOrderDetailModel?.user?.simple?.userId
            ? _otcOrderDetailModel?.user?.simple?.nickName
            : _otcOrderDetailModel?.ad?.user?.simple?.nickName
        : _otcOrderDetailModel?.sellUserId ==
                _otcOrderDetailModel?.user?.simple?.userId
            ? _otcOrderDetailModel?.user?.simple?.nickName
            : _otcOrderDetailModel?.ad?.user?.simple?.nickName;
    return Scaffold(
      appBar: MSXJCAppBar(
        title: title ?? '  ',
        actions: [
          if (isShowMore)
            CustomPopup(
              showArrow: true,
              contentPadding: const EdgeInsets.only(right: 6),
              barrierColor: Colors.transparent,
              arrowColor: Colors.transparent,
              contentDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: context.cvColors().divideSecondLine, // 边框颜色
                  width: 0.5, // 边框宽度
                ),
              ),
              backgroundColor: context.cvColors().bgFirst,
              content: Container(
                width: 120,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        }
                        MSXLoading.show();
                        MSXP2pRepository()
                            .actionFollowAndBlock(
                                followStatus == 1 ? 0 : 1,
                                _otcOrderDetailModel?.ad?.user?.simple?.userId ??
                                    '')
                            .then((value) {
                          MSXLoading.dismiss();
                          setState(() {
                            if (value ?? false) {
                              if (followStatus == 1) {
                                followStatus = 0;
                              } else {
                                followStatus = 1;
                              }
                            }
                          });
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 10.0, horizontal: 12),
                        child: Text(followStatus == 1
                            ? context.l10n().msx_pay_c2c_cancle_follow
                            : context.l10n().msx_pay_c2c_follow),
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        if (followStatus == 2) {
                          if (Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          }
                          _handlerBlock();
                          return;
                        }
                        showBasicDialog(
                            context: context,
                            title: context.l10n().msx_pay_c2c_block_user,
                            content: context.l10n().msx_pay_c2c_block_user_content,
                            negativeText: context.l10n().cancel,
                            positiveText: context.l10n().confirm,
                            positiveOnPressed: () {
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              }
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              }
                              _handlerBlock();
                            });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 10.0, horizontal: 12),
                        child: Text(followStatus == 2
                            ? context.l10n().msx_pay_c2c_cancle_block
                            : context.l10n().msx_pay_c2c_block),
                      ),
                    ),
                  ],
                ),
              ),
              child: SizedBox(
                width: 20,
                height: 20,
                child: SvgPicture.asset(
                  MsximageAsset.assetSvgMsxP2pMoreIcon,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().iconFillColor, BlendMode.srcIn),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _getBody(context),
      ),
    );
  }

  void _handlerBlock() {
    MSXLoading.show();
    MSXP2pRepository()
        .actionFollowAndBlock(followStatus == 2 ? 0 : 2,
            _otcOrderDetailModel?.ad?.user?.simple?.userId ?? '')
        .then((value) {
      MSXLoading.dismiss();
      if (value ?? false) {
        setState(() {
          if (followStatus == 2) {
            followStatus = 0;
          } else {
            followStatus = 2;
          }
        });
      }
    });
    return;
  }

  Timer? _countDownTimer;
  int seconds = 0;

  //倒计时功能
  void countdown() {
    bool showCountDown = _otcOrderDetailModel?.status?.isShowCounter() ?? false;
    if ((_status == null || _status != _otcOrderDetailModel?.status) &&
        showCountDown) {
      MSXStarterRepository().getServiceTime().then((value) {
        if (mounted) {
          setState(() {
            _serviceTime = value;
          });
          seconds = getSeconds();
          startTimer();
        }
      });
    }
  }

  void startTimer() {
    cancelTimer();
    //设置 1 秒回调一次
    const period = Duration(seconds: 1);
    _countDownTimer = Timer.periodic(period, (timer) {
      //更新界面
      if (mounted) {
        setState(() {
          //秒数减一，因为一秒回调一次
          seconds--;
          _countDownStr = otcCountDownString(seconds);
        });
      }
      if (seconds == 0) {
        // _getData();
        //倒计时秒数为0，取消定时器
        cancelTimer();
      }
    });
  }

  void cancelTimer() {
    if (_countDownTimer != null) {
      _countDownTimer?.cancel();
      _countDownTimer = null;
    }
  }

  String otcCountDownString(int seconds) {
    var times = seconds % 86400;
    int minute = times % 3600 ~/ 60;
    int second = times % 60;
    return '${formatTime(minute)}:${formatTime(second)}';
  }

  //数字格式化，将 0~9 的时间转换为 00~09
  String formatTime(int timeNum) {
    return timeNum < 10 ? "0$timeNum" : timeNum.toString();
  }

  int getSeconds() {
    var startTime = DateTime.fromMillisecondsSinceEpoch(
        _serviceTime?.serverTime ?? DateTime.now().millisecondsSinceEpoch);
    var statusEndTime = _otcOrderDetailModel?.status?.getEndTime(
            serviceTime: _serviceTime?.serverTime ??
                DateTime.now().millisecondsSinceEpoch,
            otcOrderDetailModel: _otcOrderDetailModel) ??
        DateTime.now().millisecondsSinceEpoch;
    var endTime = DateTime.fromMillisecondsSinceEpoch(statusEndTime);
    return DateTimeRange(start: startTime, end: endTime).duration.inSeconds;
  }

  Widget _getBody(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Column(
        children: [_headerBody(), _connectBody(), _centerBody(), _bottomBody()],
      ),
    );
  }

  Widget _connectBody() {
    return Visibility(
        visible: _p2pChatConnectStatus != true,
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          color: context.cvColors().orangeA10,
          child: Text(
            context.l10n().p2p_chat_lose_connect,
            style: context
                .font14()
                .copyWith(color: context.cvColors().textFirst),
          ),
        ));
  }

  Widget _headerBody() {
    bool exceed = _otcOrderDetailModel?.status?.exceed(
            otcOrderDetailModel: _otcOrderDetailModel,
            serviceTime: _serviceTime?.serverTime ??
                DateTime.now().millisecondsSinceEpoch) ==
        false;
    bool showCountDown = _otcOrderDetailModel?.status?.isShowCounter() ?? false;

    MSXOrderBtn orderBtn = _otcOrderDetailModel?.status
            ?.chatButtonType(sellUserId: _otcOrderDetailModel?.sellUserId) ??
        MSXOrderBtn.none;
    String btnContent = orderBtn.getButtonTypeContent(context);
    return InkWell(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  // crossAxisAlignment: CrossAxisAlignment.center,
                  // mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _otcOrderDetailModel?.status?.typeName(context,
                              sellUserId: _otcOrderDetailModel?.sellUserId) ??
                          '',
                      style: context.font14().copyWith(
                            color: context.cvColors().textSecond,
                          ),
                      strutStyle: const StrutStyle(forceStrutHeight: true),
                    ),
                    const SizedBox(width: 10),
                    _otcOrderDetailModel != null && _serviceTime != null
                        ? exceed
                            ? Visibility(
                                visible: showCountDown,
                                child: Text(
                                  _countDownStr ?? '00:00',
                                  style: context.font14().copyWith(
                                      color: context.cvColors().main,
                                      fontWeight: FontWeight.w500),
                                  strutStyle:
                                      const StrutStyle(forceStrutHeight: true),
                                ),
                                // child: CountDownP2p(
                                //   callback: () {
                                //     _getServiceTime();
                                //     _getOrderDetail();
                                //   },
                                //   otcCountDown: true,
                                //   textStyle: context.h2().copyWith(
                                //       color: context.cvColors().main, height: 1),
                                //   textAlign: TextAlign.right,
                                //   currentTime: _serviceTime?.serverTime ?? 0,
                                //   endTime: _otcOrderDetailModel?.status
                                //       ?.getEndTime(
                                //           serviceTime: _serviceTime?.serverTime ??
                                //               DateTime.now()
                                //                   .millisecondsSinceEpoch,
                                //           otcOrderDetailModel:
                                //               _otcOrderDetailModel),
                                // ),
                              )
                            : Visibility(
                                visible: showCountDown,
                                child: Text(
                                  '00:00',
                                  style: context
                                      .font14()
                                      .copyWith(color: context.cvColors().main),
                                  strutStyle:
                                      const StrutStyle(forceStrutHeight: true),
                                ),
                              )
                        : Container(),
                  ],
                ),
                const SizedBox(
                  height: MSXUIConstants.px_6,
                ),
                Row(
                  children: [
                    Text(
                      "${_otcOrderDetailModel?.symbol ?? ''}${_otcOrderDetailModel?.money?.toDecimalString() ?? ''}",
                      style: context.font25().copyWith(
                            // fontSize: 25,
                            fontWeight: FontWeight.w500,
                            color: context.cvColors().textFirst,
                            // height: 36 / 25,
                          ),
                    ),
                  ],
                ),
              ],
            ),
            Visibility(
                visible: orderBtn != MSXOrderBtn.none,
                child: InkWell(
                  onTap: () {
                    if (widget.fromPage != null && widget.fromPage == 'msg') {
                      MSXP2pRouters.goP2pOrderDetail(
                          context, _otcOrderDetailModel?.id);
                    } else {
                      context.popHybrid();
                    }
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                        color: context.cvColors().main,
                        borderRadius: BorderRadius.circular(14)),
                    child: Text(btnContent,
                        style: context.font14().copyWith(
                              color: context.cvColors().textWhite,
                              height: 1,
                            )),
                  ),
                ))
          ],
        ),
      ),
    );
  }

  Widget _centerBody() {
    return Expanded(
        child: Container(
      padding: const EdgeInsets.all(16),
      color: context.cvColors().bgSecond,
      child: SmartRefresher(
          controller: _refreshController,
          enablePullUp: false,
          enablePullDown: pageNo < pageTotal,
          onRefresh: () {
            if (_list.isNotEmpty) {
              pageNo++;
              _msgId = _list[0].messageId.toString();
              _getHistoryMessage();
            } else {
              _refreshController.refreshCompleted();
            }
          },
          child: _list.isEmpty
              ? Container()
              : ListView.builder(
                  itemBuilder: _itemBuilder,
                  controller: _scrollController,
                  shrinkWrap: true,
                  itemCount: _list.length,
                )),
    ));
  }

  Widget _bottomBody() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 20),
      child: Row(
        children: [
          InkWell(
              onTap: () {
                showActionChooseBottomSheet(context, actions: [
                  context.l10n().photograph,
                  context.l10n().videotape,
                  context.l10n().copytrade_photo_album
                ], itemClicked: (value) {
                  switch (value) {
                    case 0:
                      _imagePickerUtil.getImageFromCamera(context,
                          callback: () {
                        (value == 0 ? MSXJCPermission.camera : MSXJCPermission.photos)
                            .permissionSettingPrompt(context);
                      }).then((value) {
                        uploadFile(P2pMessageType.image,
                            file: value, filePath: value.path);
                      });
                      break;
                    case 1:
                      _imagePickerUtil.getVideoFromCamera(context,
                          callback: () {
                        (value == 1 ? MSXJCPermission.camera : MSXJCPermission.photos)
                            .permissionSettingPrompt(context);
                      }).then((value) {
                        uploadFile(P2pMessageType.video,
                            file: value, filePath: value.path);
                      });
                      break;
                    case 2:
                      _imagePickerUtil.getMediaFromGallery().then((value) {
                        MSXP2pTemporaryVariables()
                            .checkFileType(value.path)
                            .then((type) {
                          type?.let((self) {
                            uploadFile(self, file: value, filePath: value.path);
                          });
                        });
                      });
                      break;
                  }
                });
              },
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxP2pOtcImAdd, noDark: true),
                  width: 20,
                  height: 20,
                ),
              )),
          Expanded(
            child: Container(
              height: 42,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: context.cvColors().inputBackground,
                borderRadius: BorderRadius.circular(5),
              ),
              child: TextField(
                  controller: _controller,
                  style: context
                      .h2()
                      .copyWith(color: context.cvColors().textFirst),
                  maxLines: null,
                  textAlign: TextAlign.start,
                  cursorColor: context.cvColors().main,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.all(0),
                    hintText: context.l10n().otc_msg_input,
                    hintStyle: context
                        .h2()
                        .copyWith(color: context.cvColors().textDisable),
                    isCollapsed: true,
                    border: InputBorder.none,
                  )),
            ),
          ),
          InkWell(
              onTap: () {
                if (_controller.text.toString().isNotEmpty) {
                  _sendMsg(
                      message: _controller.text.toString(),
                      type: P2pMessageType.text);
                  _controller.text = '';
                }
              },
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxP2pOtcSendMsg, noDark: true),
                  width: 20,
                  height: 20,
                ),
              )),
        ],
      ),
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    MSXP2pMessageItem? model = _list[index];
    return MSXChatItemWidget(model: model);
  }

  void _getHistoryMessage() {
    _otcRepository
        .getHistoryMessage(orderId: widget.orderId, msgId: _msgId)
        .then((value) {
      _refreshController.refreshCompleted();
      if (_msgId == '0') {
        _list.clear();
        value?.items?.let((self) {
          _list.addAll(self.reversed.toList());
        });
        value?.totalCount?.let((self) {
          if (self % 10 == 0) {
            pageTotal = self ~/ 10;
          } else {
            pageTotal = (self ~/ 10) + 1;
          }
        });
        if (mounted) {
          setState(() {});
        }

        setRead(
            msgId: _list.reversed
                .firstWhereOrNull((element) =>
                    element.receiveUserId.toString() ==
                    MSXUserInfoManager().userId)!
                .messageId
                .toString());

        Future.delayed(const Duration(milliseconds: 500))
            .then((value) => scrollBottom());
      } else {
        value?.items?.let((self) {
          _list.insertAll(0, self.reversed.toList());
        });
        if (mounted) {
          setState(() {});
        }
      }
    }).onError((error, stackTrace) {
      _refreshController.refreshCompleted();
      if (pageNo != 1) {
        pageNo--;
      }
    });
  }

  void setRead({String? msgId}) {
    if (msgId != null) {
      _otcRepository.setRead(msgId: msgId).then((value) {});
    }
  }

  void uploadFile(P2pMessageType type, {File? file, String? filePath}) {
    if (MSXP2pTemporaryVariables().getFileLength(file: file) > 12) {
      XCMToast.warning(context.l10n().file_max_size_limit.format(['12000KB']));
      return;
    }
    MSXLoading.show();
    if (filePath != null) {
      _otcRepository
          .upLoadFile(filePath: filePath, orderId: widget.orderId)
          .then((value) {
        MSXLoading.dismiss();
        if (value != null) {
          try {
            _sendMsg(message: json.encode(value), type: type);
          } catch (e) {}
        }
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
      });
    }
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      if (MSXUserInfoManager().isLogin()) {
        _getData();
      }
    }
    if (event == LifecycleEvent.invisible) {
      _timer?.cancel();
    }
  }

  void _getOrderDetail() {
    _otcRepository.getOrderDetail(id: widget.orderId).then((value) {
      if (mounted) {
        setState(() {
          _otcOrderDetailModel = value;
          isShowMore = (_otcOrderDetailModel?.makeUserId ?? '') ==
              MSXUserInfoManager().userId;
          followStatus =
              _otcOrderDetailModel?.ad?.user?.simple?.followStatus ?? 0;
          countdown();
          _status = _otcOrderDetailModel?.status;
        });
      }
    });
  }

  void _getData() {
    _getOrderDetail();
    _timer = Timer.periodic(const Duration(seconds: 3), (Timer timer) {
      _getOrderDetail();
    });
  }

  //聊天登录
  void _chatLogin() {
    _otcChatRepository.chatLogin();
  }

  //聊天退出
  void _chatLogout() {
    _otcChatRepository.chatLogout();
  }

  //发送消息
  void _sendMsg({String? message, P2pMessageType? type}) {
    if (_p2pChatConnectStatus == true) {
      _otcChatRepository.sendMsg(
          orderId: widget.orderId, message: message, type: type);
    } else {
      XCMToast.warning(context.l10n().p2p_chat_lose_connect);
    }
  }

  @override
  void didReceiveP2pChatConnectStatus(bool status) {
    if (mounted) {
      setState(() {
        _p2pChatConnectStatus = status;
      });
    }
  }

  @override
  void didReceiveP2pChatMessage(MSXP2pMessageItem data) {
    if (widget.orderId == data.orderId.toString()) {
      if (_list.isNotEmpty) {
        if (data.messageId?.toString() != _list.last.messageId.toString()) {
          if (data.type == 3) {
            setState(() {
              _list.add(data);
            });
            VideoThumbnail.thumbnailFile(
                    video: data.contentStr ?? '', imageFormat: ImageFormat.JPEG)
                .then((value) {
              data.videoThumb = value;
              if (!mounted) {
                return;
              }
              for (int i = 0; i < _list.length; i++) {
                if (_list[i].messageId == data.messageId) {
                  _list[i] = data;
                  break;
                }
              }
              setState(() {
                try {} catch (e) {
                  logger.e('$e');
                }
              });
              scrollBottom();
            });
          } else {
            if (!mounted) {
              return;
            }
            setState(() {
              try {
                _list.add(data);
              } catch (e) {
                logger.e('$e');
              }
            });
            scrollBottom();
          }
        }
      } else {
        _list.add(data);
        if (!mounted) {
          return;
        }
        setState(() {});
        scrollBottom();
      }
      if (data.receiveUserId?.toString() == MSXUserInfoManager().userId) {
        setRead(msgId: data.messageId?.toString());
      }
    }
  }

  void scrollBottom() {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOut,
      );
    });
  }
}
