import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_extension.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';

import 'package:msx/msx_common/msx_text-input-formatter/msx_formatter.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_prefs.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_common_widget.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_dialog/msx_color_select_dialog.dart';
import 'package:msx/generated/jc_assets.dart';

///设置MA,EMA的页面
class MSXMaEmaPage extends ConsumerStatefulWidget {
  final String title;

  const MSXMaEmaPage({super.key, required this.title});

  @override
  ConsumerState<MSXMaEmaPage> createState() => MSX_MaEmaPageState();
}

class MSX_MaEmaPageState extends ConsumerState<MSXMaEmaPage> {
  final listData = <MSXProxyData>[];

  late List<FocusNode> _focusNodes; //焦点监听
  late List<TextEditingController> _controller; //输入监听
  late List<GlobalKey> _key; //用于获取颜色选择弹窗的位置之用

  @override
  void initState() {
    super.initState();
    if (widget.title == 'MA') {
      MSXKlineIndicatorPrefs.getMA().then((value) {
        dealData(value);
      });
    } else {
      MSXKlineIndicatorPrefs.getEMA().then((value) {
        dealData(value);
      });
    }
  }

  void dealData(List<MSXProxyData> value) {
    listData.clear();
    setState(() {
      listData.addAll(value);
    });
    _key = List.generate(listData.length, (index) => GlobalKey());

    _controller =
        List.generate(listData.length, (index) => TextEditingController());
    _controller.forEachIndexed((controller, index) {
      controller.text = listData[index].referenceValue != null
          ? listData[index].referenceValue.toString()
          : '';
      controller.addListener(() {
        if (controller.text.toString() == '0') {
          controller.text = '';
          listData[index].referenceValue = null;
          return;
        }
        if (controller.text.toString().isEmpty) {
          listData[index].referenceValue = null;
          return;
        }
        listData[index].referenceValue = int.parse(controller.text.toString());
      });
    });

    _focusNodes = List.generate(listData.length, (index) => FocusNode());
    _focusNodes.forEachIndexed((node, index) {
      node.addListener(() {
        if (node.hasFocus) {
          _controller[index].selection = TextSelection.fromPosition(
              TextPosition(offset: _controller[index].text.toString().length));
          setState(() {
            listData[index].isChecked = true;
          });
        } else {
          if (listData[index].referenceValue == null) {
            listData[index].referenceValue = 1;
            _controller[index].text = '1';
          }
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: MSXJCAppBar(
          title: widget.title,
          actions: [
            InkWell(
              onTap: () {
                listData.clear();
                setState(() {
                  listData.addAll(MSXDefaultKlineData.getDefaultMaEmaData());
                });
                FocusScope.of(context).unfocus();
                _controller.forEachIndexed((controller, index) {
                  if (listData[index].referenceValue == null) {
                    controller.text = '';
                  } else {
                    controller.text = listData[index].referenceValue.toString();
                  }
                });
              },
              child: Text(
                context.l10n().reset,
                style: context.h3().copyWith(color: context.cvColors().main),
              ),
            )
          ],
        ),
        body: _pageWidget());
  }

  Widget _pageWidget() {
    return SafeArea(
        child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: getListHeadView(context),
        ),
        Expanded(child: _pageList()),
        InkWell(
          onTap: () {
            //确认
            var refUntil = ref.read(klineIndicatorParamsProvider.notifier);
            if (widget.title == 'MA') {
              refUntil.updateMA(listData);
            } else {
              refUntil.updateEMA(listData);
            }

            context.popHybrid();
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: context.cvColors().main,
                borderRadius: const BorderRadius.all(Radius.circular(24))),
            width: double.infinity,
            height: 48,
            child: Text(
              context.l10n().confirm,
              style: context.h3().copyWith(color: context.cvColors().textWhite,fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 30)
      ],
    ));
  }

  //listview组件
  Widget _pageList() {
    return ListView.builder(
        shrinkWrap: true,
        itemCount: listData.length,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Row(
                    children: [
                      MSXCheckbox(
                        value: listData[index].isChecked,
                        noWithText: true,
                        onChanged: (value) {
                          setState(() {
                            value?.let((self) {
                              FocusScope.of(context).unfocus();

                              if (self &&
                                  _controller[index].text.toString().isEmpty) {
                                listData[index].referenceValue = 1;
                                _controller[index].text = '1';
                              }
                              listData[index].isChecked = self;
                            });
                          });
                        },
                      ),
                      const SizedBox(width: 6),
                      Text(widget.title, style: context.h3()),
                    ],
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    width: 74,
                    alignment: Alignment.center,
                    constraints: const BoxConstraints(minHeight: 30),
                    decoration: BoxDecoration(
                        color: context.cvColors().inputBackground,
                        borderRadius:
                            const BorderRadius.all(Radius.circular(3))),
                    child: TextField(
                        controller: _controller[index],
                        focusNode: _focusNodes[index],
                        textAlign: TextAlign.end,
                        keyboardType: const TextInputType.numberWithOptions(),
                        inputFormatters: [
                          MSXNumberTextInputFormatter(
                              maxValue: '999', decimalDigits: 0),
                        ],
                        decoration: const InputDecoration(
                            isCollapsed: true,
                            border: InputBorder.none,
                            counterText: "")),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 1,
                  child: InkWell(
                    key: _key[index],
                    onTap: () {
                      FocusScope.of(context).unfocus();

                      showColorSelectDialog(
                          context: context,
                          top: _key[index].globalPaintBounds?.top,
                          selectColor: listData[index].color,
                          onChanged: (value) {
                            if (value != listData[index].color) {
                              value?.let((self) {
                                setState(() {
                                  listData[index].color = self;
                                });
                              });
                            }
                          });
                    },
                    child: Container(
                      width: 74,
                      height: 30,
                      decoration: BoxDecoration(
                          color: context.cvColors().inputBackground,
                          borderRadius:
                              const BorderRadius.all(Radius.circular(3))),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned(
                              left: 8,
                              child: Container(
                                width: 12,
                                height: 12,
                                color: Color(listData[index].color),
                              )),
                          Positioned(
                              right: 8,
                              top: 0,
                              bottom: 0,
                              child: SvgPicture.asset(
                                  context.asset(
                                      MsximageAsset.assetSvgMsxIconsGrayArrowDownIcon),
                                  width: 8,
                                  height: 4))
                        ],
                      ),
                    ),
                  ),
                )
              ],
            ),
          );
        });
  }
}
