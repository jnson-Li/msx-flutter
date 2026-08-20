import 'dart:io';
import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';

class MSXPersonalEditNickNamePage extends StatefulWidget {
  const MSXPersonalEditNickNamePage({
    super.key,
  });

  @override
  State<MSXPersonalEditNickNamePage> createState() =>
      MSXPersonalEditNickNamePageState();
}

class MSXPersonalEditNickNamePageState extends State<MSXPersonalEditNickNamePage> {
  final TextEditingController _controller = TextEditingController();

  String nickName = "";
  int nickNameLength = 0;

  @override
  void initState() {
    super.initState();
    _getOTCUserInfo();
    _controller.addListener(() {
      final text = _controller.text;
      setState(() {
        nickNameLength = text.length;
      });
    });
  }

  void _getOTCUserInfo() {
    MSXP2pRepository().getP2pUserInfo().then((value) {
      if (value != null && value.simple != null) {
        if (value.simple?.nickName != null &&
            value.simple?.nickName?.isNotNullOrBlank == true) {
          setState(() {
            nickName = value.simple?.nickName ?? "";
            nickNameLength = nickName.length;
            _controller.text = nickName;
          });
        }
      }
    });
  }

  void _updateNickName() {
    if (_controller.text.isNullOrBlank) {
      XCMToast.error(context.l10n().otc_nickname_not_empty);
      return;
    }
    MSXP2pRepository()
        .updateP2pUserNickName(nickName: _controller.text)
        .then((value) {
      XCMToast.success(context.l10n().success);
      context.popHybrid(true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: MSXJCAppBar(title: context.l10n().otc_edit_nickname),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          FocusScope.of(context).unfocus();
        },
        child: Column(
          children: [
            Container(
              width: MediaQuery.of(context).size.width,
              padding: const EdgeInsets.only(
                  top: 28, left: 20, right: 20, bottom: 14),
              // decoration: BoxDecoration(color: context.cvColors().mainA10),
              child: Text(context.l10n().otc_edit_nickname_tips,
                  style: context.font12().copyWith(
                      color: context.cvColors().textSecond)),
            ),
            const SizedBox(
              height: 20,
            ),
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(
                  left: 20,
                  right: 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.only(left: 12, right: 12),
                      decoration: BoxDecoration(
                          color: context.cvColors().bgSecond,
                          borderRadius:
                              const BorderRadius.all(Radius.circular(8))),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                              child: TextField(
                            controller: _controller,
                            maxLines: 1,
                            textInputAction: TextInputAction.next,
                            textAlign: TextAlign.start,
                            style: context.font16().copyWith(
                                color: context.cvColors().textFirst,
                                fontWeight: MSXFontWeightXT.medium),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              hintStyle: context.font16().copyWith(
                                  color: context.cvColors().blackWhiteA20,
                                  fontWeight: FontWeight.w400),
                              hintText: "",
                            ),
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(20),
                              // 限制最多输入 20 个字符
                            ],
                          )),
                          Text('$nickNameLength/20',
                              style: context.font16().copyWith(
                                  color: context
                                      .cvColors()
                                      .textSecond,
                                  fontWeight: FontWeight.w500))
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: InkWell(
                onTap: () {
                  _updateNickName();
                },
                child: Container(
                  height: 48,
                  margin: EdgeInsets.only(
                      left: 20, right: 20, bottom: Platform.isIOS ? 36 : 20),
                  decoration: BoxDecoration(
                    color: context.cvColors().main,
                    borderRadius: BorderRadius.circular(24), // 设置圆角半径
                  ),
                  alignment: Alignment.center,
                  child: Text(context.l10n().confirm,
                      style: context.font16().copyWith(
                          color: context.cvColors().textFirstWhiteBlack,
                          fontWeight: FontWeight.w500)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
