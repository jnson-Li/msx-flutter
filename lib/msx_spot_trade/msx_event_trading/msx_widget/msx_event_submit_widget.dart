import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_routers_host.dart';

///现货交易的下单按钮的封装
class MSXEventSubmitButton extends StatefulWidget {
  const MSXEventSubmitButton(
      {super.key,
        required this.state,
        this.isPause,
        required this.canOnClick,
        required this.callBack,});

  //买入状态还是卖出状态
  final int state;

  //是否是暂停状态，包括升级中，暂停交易等不可点击状态
  final bool? isPause;

  //是否可点击的父组件方法回调
  final ValueGetter<bool> canOnClick;

  //下单按钮的点击回调
  final VoidCallback callBack;

  @override
  State<MSXEventSubmitButton> createState() {
    return MSXTradeSubmitButtonState();
  }
}

class MSXTradeSubmitButtonState extends State<MSXEventSubmitButton>
    with WidgetsBindingObserver {

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        if (widget.isPause == true) {
          return;
        }
        if (MSXUserInfoManager().isLogin()) {
          if (widget.canOnClick()) {
            widget.callBack.call();
          }
        } else {
          pushToLogin();
        }
      },
      child: Container(
        width: double.infinity,
        height: MSXUIConstants.px_36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: widget.state == 0
              ? widget.isPause == true
              ? context.cvColors().positiveA20
              : context.cvColors().positive
              : widget.isPause == true
              ? context.cvColors().negativeA20
              : context.cvColors().negative,
          borderRadius: BorderRadius.circular(MSXUIConstants.px_20),
        ),
        child: Text(
          MSXUserInfoManager().isLogin()
              ? widget.state == 0
              ? context.l10n().event_higher
              : context.l10n().event_lower
              : context.l10n().login,
          style: context.cvColors().white.s14W500,
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    super.dispose();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      setState(() {});
    }
  }
}
