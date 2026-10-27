import 'dart:io';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:keyboard_actions/keyboard_actions.dart';

class MSXCommonKeyBoardActionWidget extends StatelessWidget {
  final FocusNode focusNode;
  final Widget widget;
  final TapOutsideBehavior behavior;
  final String? centerButtonTitle;
  final String? leftButtonTitle;
  final Function()? finishClickCallback;

  const MSXCommonKeyBoardActionWidget(
    this.focusNode,
    this.widget, {
    super.key,
    this.behavior = TapOutsideBehavior.none,
    this.centerButtonTitle,
    this.leftButtonTitle,
    this.finishClickCallback,
  });

  @override
  Widget build(BuildContext context) {
    if (Platform.isAndroid) {
      return widget;
    }
    return KeyboardActions(
      disableScroll: true,
      tapOutsideBehavior: behavior,
      config: KeyboardActionsConfig(
        keyboardBarColor: context.cvColors().bgThird,
        keyboardActionsPlatform: KeyboardActionsPlatform.IOS,
        nextFocus: false,
        actions: [
          KeyboardActionsItem(
            focusNode: focusNode,
            displayArrows: false,
            toolbarButtons: [
              (focusNode) {
                return Expanded(
                    child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: MSXUIConstants.px_0_5),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(
                              left: MSXUIConstants.commonPageMargin),
                          child: Text(
                            leftButtonTitle ?? '',
                            style: context.font12(),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          centerButtonTitle ?? '',
                          textAlign: TextAlign.center,
                          style: context.font12(),
                        ),
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: InkWell(
                            onTap: () {
                              finishClickCallback?.call();
                              focusNode.unfocus();
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: MSXUIConstants.commonPageMargin,
                                  vertical: MSXUIConstants.px_8),
                              child: Text(
                                context.l10n().finish,
                                style: context.cvColors().textFirst.s14W400,
                              ),
                            ),
                          ),
                        ),
                      )
                    ],
                  ),
                ));
              },
            ],
          ),
        ],
      ),
      child: widget,
    );
  }
}
