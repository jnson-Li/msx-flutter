import 'dart:convert';
import 'dart:core';

import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_user_center/msx_widget/msx_security_center_tab_page.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:gesture_password_widget/gesture_password_widget.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';

enum MSX_GestureOpenStatus {
  /// 打开页面
  initialStart,

  /// 首次设置
  initialSetUp,

  /// 再次确认
  reconfirm,
}

enum MSX_GestureErrorStatus {
  //无
  normal,

  /// 太短
  tooShort,

  /// 再次确认错误
  reconfirmError,

  /// 成功
  success,
}

class MSXGesturePasswordPage extends StatefulWidget {
  const MSXGesturePasswordPage(
      {super.key, required this.type, this.isLoginForGuide = false});

  final MSXGesturePasswordType type;

  //是否是登录或注册之后的引导
  final bool isLoginForGuide;

  @override
  State<MSXGesturePasswordPage> createState() => MSX_GesturePasswordPageState();
}

class MSX_GesturePasswordPageState extends State<MSXGesturePasswordPage>
    with LifecycleAware, LifecycleMixin {


  /// 手势密码最小长度
  final int _minLength = 5;

  /// 开启状态
  var _openStatus = MSX_GestureOpenStatus.initialStart;
  var _errorStatus = MSX_GestureErrorStatus.normal;
  String? _initialSetUp;

  String? _gestureKey;

  int _errorCount = 0;

  bool _isChecked = false;

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:

        final value = MSXMMKVUtil.getString(MSXMmkvKeyConstants.kGesturePasswordValueKey,defaultValue:"")!;
          setState(() {
            _gestureKey = value.aesDecrypt();
          });

        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        if (_isChecked) {
          MSXLoginRepository().setPromptForLocalAuth(select: _isChecked);
        }
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget titleWidget;
    List<int>? answer;
    switch (widget.type) {
      case MSXGesturePasswordType.open:
        titleWidget = _openTitleWidget(context);
        answer = null;
        break;
      case MSXGesturePasswordType.close:
      case MSXGesturePasswordType.auth:
        _openStatus = MSX_GestureOpenStatus.initialSetUp;
        titleWidget = _closeTitleWidget(context);
        final key = _gestureKey;
        if (key != null) {
          answer = json.decode(key).cast<int>();
        }
    }
    Widget contentWidget = _contentWidget(context, answer);
    return Scaffold(
      appBar: const MSXJCAppBar(title: ' '),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: SizedBox(
                width: kJCScreenUtil.screenWidth,
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    titleWidget,
                    const SizedBox(height: 62),
                    contentWidget,
                  ],
                ),
              ),
            ),
          ),
          Visibility(
            visible: widget.isLoginForGuide,
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.only(bottom: 32),
              child: MSXCheckboxView(
                title: context.l10n().jc_cancel_tips,
                textStyle:
                    context.h3().copyWith(color: context.cvColors().main),
                value: _isChecked,
                isCenter: true,
                onChanged: (value) {
                  value?.let((self) {
                    setState(() {
                      _isChecked = self;
                    });
                  });
                },
              ),
            ),
          )
        ],
      ),
    );
  }

  /// 启动content widget
  Widget _contentWidget(BuildContext context, List<int>? answer) {
    String title;
    Color titleColor;
    switch (_errorStatus) {
      case MSX_GestureErrorStatus.normal:
        title = "";
        titleColor = context.cvColors().red;
        break;
      case MSX_GestureErrorStatus.tooShort:
        title = context.l10n().pattern4.format([_minLength.toString()]);
        titleColor = context.cvColors().red;
        break;
      case MSX_GestureErrorStatus.reconfirmError:
        title = context.l10n().pattern5;
        titleColor = context.cvColors().red;
        break;
      case MSX_GestureErrorStatus.success:
        title = context.l10n().pattern2;
        titleColor = context.cvColors().main;
        break;
    }
    if (_openStatus == MSX_GestureOpenStatus.initialStart) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: InkWell(
          onTap: () {
            _openStatus = MSX_GestureOpenStatus.initialSetUp;
            setState(() {});
          },
          child: Column(
            children: [
              SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxSecurityGestureLogo,noDark: true)),
              const SizedBox(height: 40),
              Text(
                context.l10n().set_gesture_password,
                style: context.h2().copyWith(
                    fontWeight: MSXFontWeightXT.regular,
                    color: context.cvColors().textFirst),
              ),
            ],
          ),
        ),
      );
    } else {
      return Column(
        children: [
          const SizedBox(height: 30),
          Padding(
            padding: const EdgeInsetsGeometry.symmetric(horizontal: 16),
            child: Text(
              title,
              style: context.font15().copyWith(
                    color: titleColor,
                    fontWeight: MSXFontWeightXT.medium,
                  ),
            ),
          ),
          GesturePasswordWidget(
            lineColor: context.cvColors().main,
            errorLineColor: context.cvColors().red,
            lineWidth: 3,
            singleLineCount: 3,
            identifySize: 80,
            minLength: _minLength,
            errorItem: Container(
              width: 25,
              height: 25,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.cvColors().red,
                borderRadius: BorderRadius.circular(50),
              ),
            ),
            normalItem: Container(
              width: 25,
              height: 25,
              decoration: BoxDecoration(
                color: context.cvColors().bgTagGrey,
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            selectedItem: Container(
              width: 25,
              height: 25,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.cvColors().main,
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            color: context.cvColors().bgFirst,
            onHitPoint: () {
              HapticFeedback.selectionClick();
            },
            answer: answer,
            onComplete: (data) {
              final result = data.mapNotNull((element) => element).toList();
              switch (widget.type) {
                case MSXGesturePasswordType.open:
                  _onOpenComplete(result);
                  break;
                case MSXGesturePasswordType.close:
                  _onCloseComplete(result);
                  break;
                case MSXGesturePasswordType.auth:
                  // TODO: Handle this case.
                  break;
              }
            },
          )
        ],
      );
    }
  }

  /// 开启标题 widget
  Widget _openTitleWidget(BuildContext context) {
    String title;
    switch (_openStatus) {
      case MSX_GestureOpenStatus.initialStart:
        title = context.l10n().set_gestures;
        break;
      case MSX_GestureOpenStatus.initialSetUp:
        title = context.l10n().draw_unlock_pattern;
        break;
      case MSX_GestureOpenStatus.reconfirm:
        title = context.l10n().pattern1;
        break;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Text(
            title,
            style: context.display2().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: MSXFontWeightXT.medium,
                ),
          ),
          const SizedBox(height: 5),
          Text(
            context.l10n().set_gestures_tip,
            style: context.font15().copyWith(
                fontWeight: MSXFontWeightXT.regular,
                color: context.cvColors().textFirst),
          ),
        ],
      ),
    );
  }

  /// 关闭标题 widget
  Widget _closeTitleWidget(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Text(
            context.l10n().draw_unlock_pattern,
            style: context.display2().copyWith(fontWeight: MSXFontWeightXT.medium),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  /// 开启时结果处理
  void _onOpenComplete(List<int> result) {
    _errorStatus = MSX_GestureErrorStatus.normal;
    if (result.length < 5) {
      _errorStatus = MSX_GestureErrorStatus.tooShort;
    } else {
      switch (_openStatus) {
        case MSX_GestureOpenStatus.initialSetUp:
          _initialSetUp = result.toString();
          _openStatus = MSX_GestureOpenStatus.reconfirm;
          break;
        case MSX_GestureOpenStatus.reconfirm:
          final gestureResult = result.toString();
          if (_initialSetUp == gestureResult) {
            // FIXME: 原生存储与flutter存储需要统一
            /// 设置成功
            _errorStatus = MSX_GestureErrorStatus.success;
            final encrypt = gestureResult.aesEncrypt();
            if (encrypt != null) {


              MSXMMKVUtil.setString(MSXMmkvKeyConstants.kGesturePasswordValueKey, encrypt);
              context.popHybrid();
            }
          } else {
            _errorStatus = MSX_GestureErrorStatus.reconfirmError;
          }
          break;
        case MSX_GestureOpenStatus.initialStart:
          break;
      }
    }
    setState(() {});
  }

  /// 关闭时结果处理
  void _onCloseComplete(List<int> result) {
    if (result.length < 5) {
      return;
    } else {
      final userResult = result.toString();
      if (userResult == _gestureKey) {
        // FIXME: 原生存储与flutter存储需要统一
        /// 比对成功


        MSXMMKVUtil.remove(MSXMmkvKeyConstants.kGesturePasswordValueKey);
        context.popHybrid();
      } else {
        _errorCount++;
        if (_errorCount >= 5) {
          context.popHybrid();
        }
      }
    }
  }
}
