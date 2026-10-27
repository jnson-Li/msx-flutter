import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_quick_message/msx_P2p_quick_message_controller.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_quick_message/msx_model/msx_p2p_quick_message_model.dart';

class MSXP2pQuickMessageEditPage extends StatefulWidget {
  final MSXP2pQuickMessageModel message;

  const MSXP2pQuickMessageEditPage({Key? key, required this.message})
      : super(key: key);

  @override
  State<MSXP2pQuickMessageEditPage> createState() =>
      MSX_P2pQuickMessageEditPageState();
}

class MSX_P2pQuickMessageEditPageState extends State<MSXP2pQuickMessageEditPage> {
  late TextEditingController _controller;
  final quickMessageController = Get.find<MSXP2pQuickMessageController>();

  static const int maxLength = 500;
  var _text = '';

  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.message.content ?? '');
    _text = widget.message.content ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: widget.message.tradeType == TradeType_sell
            ? context.l10n().c2c_sell_order
            : context.l10n().c2c_buy_order,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4), // 控制右边距
            child: InkWell(
              onTap: () async {
                if (widget.message.id == null || widget.message.id! < 0) {
                  MSXLoading.show();
                  final result = await quickMessageController.addQuickMessages(
                      widget.message.tradeType!, _text);
                  MSXLoading.dismiss();
                  if (result != null) {
                    quickMessageController.refreshQuickMessages();
                    context.pop();
                  }
                } else {
                  // old text equal new text then pop not update
                  if (_text == widget.message.content) {
                    context.pop();
                    return;
                  }

                  MSXLoading.show();
                  final result = await quickMessageController
                      .updateQuickMessages(widget.message.id!, _text);
                  MSXLoading.dismiss();
                  if (result) {
                    widget.message.content = _text;
                    if (widget.message.tradeType == TradeType_sell) {
                      quickMessageController.sellQuickMessage.value =
                          widget.message;
                    } else {
                      quickMessageController.buyQuickMessage.value =
                          widget.message;
                    }
                    context.pop();
                  }
                }
              },
              child: Text(
                context.l10n().c2c_done,
                style:
                    context.font15().copyWith(fontWeight: MSXFontWeightXT.medium),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
        child: Column(
          children: [
            Expanded(
              child: TextField(
                cursorColor: context.cvColors().textFirst,
                controller: _controller,
                autofocus: true,
                maxLength: maxLength,
                maxLines: null,
                style: context
                    .cvColors()
                    .textSecond
                    .s14W500
                    .copyWith(height: 19.8 / 14),
                decoration: InputDecoration(
                  hintText: context.l10n().c2c_input_buy_message,
                  hintStyle: context.cvColors().textDisable.s14W400,
                  border: InputBorder.none,
                  counterText: '', // 不在输入框下方显示字数
                ),
                onChanged: (value) {
                  _text = value;
                  setState(() {}); // 更新字数显示
                },
              ),
            ),
            Align(
                alignment: Alignment.bottomRight,
                child: Row(
                  children: [
                    Expanded(child: Container()),
                    Text(
                      '${_controller.text.length}',
                      style: context.font14().copyWith(
                          height: 19.6 / 14,
                          fontWeight: MSXFontWeightXT.regular,
                          color: _controller.text.length >= 500
                              ? context.cvColors().red
                              : context.cvColors().textDisable),
                    ),
                    Text(
                      '/$maxLength',
                      style: context.font14().copyWith(
                          height: 19.6 / 14,
                          fontWeight: MSXFontWeightXT.regular,
                          color: context.cvColors().textDisable),
                    ),
                  ],
                )),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
