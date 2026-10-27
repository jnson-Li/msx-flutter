import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_style.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'dart:io';

import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_security_authentication_other_popup_item_page.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';

class MSXSecurityAuthenticationOtherPage extends ConsumerStatefulWidget {
  const MSXSecurityAuthenticationOtherPage(
      {super.key, required this.listData, required this.onChoose, this.confirmSelection = false});

  final List<MSXFaItemModel> listData;
  final bool confirmSelection;
  final Function(MSXFaItemModel) onChoose;

  @override
  ConsumerState<MSXSecurityAuthenticationOtherPage> createState() =>
      MSX_SecurityAuthenticationOtherPage();
}

class MSX_SecurityAuthenticationOtherPage
    extends ConsumerState<MSXSecurityAuthenticationOtherPage> {
  int _selected = 0;
  late List<MSXFaItemModel?> mData = [];
  late List<Widget> viewChildren = [];

  @override
  void initState() {
    super.initState();
    getData();
  }

  void getData() {
    mData = widget.listData;
    setState(() {
      for (var element in widget.listData) {
        viewChildren.add(MSXSecurityAuthenticationOtherPopupItemPage(
            bean: element,
            itemTap: () {
              widget.onChoose(element);
              // 关闭弹窗
              context.pop();
            }));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.confirmSelection) return _authChoices();
    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20.0),
          topRight: Radius.circular(20.0),
        ),
        color: context.cvColors().bgFirst,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, Platform.isAndroid ? 20 : 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MSXCommonDialogHeaderWidget(
              title: context.l10n().select_one_verify,
            ),
            const SizedBox(
              height: 20,
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: viewChildren,
            )
          ],
        ),
      ),
    );
  }
  // 点选仅更新本地选中态，确认按钮才切换验证项，关闭弹层不改变当前方式。
  Widget _authChoices() => Container(
    decoration: BoxDecoration(color: context.cvColors().bgFirst,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16))),
    child: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(context.l10n().auth_switch_method,
            style: context.cvColors().textFirst.s18W500)),
          IconButton(key: const ValueKey('auth-method-close'),
            onPressed: () => context.pop(), icon: const Icon(Icons.close, size: 20)),
        ]),
        const SizedBox(height: 16),
        for (var i = 0; i < widget.listData.length; i++) Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(key: ValueKey('auth-method-$i'), onTap: () => setState(() => _selected = i),
            child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8), border: Border.all(
                color: _selected == i ? context.cvColors().textFirst : context.cvColors().divideFirstLine)),
              child: Row(children: [
                SvgPicture.asset(widget.listData[i].validateItemType?.asset(context) ?? '', width: 24, height: 24,
                  colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn)),
                const SizedBox(width: 12),
                Expanded(child: Text(widget.listData[i].validateItemType == MSXValidateItemType.email
                  ? context.l10n().email_auth : widget.listData[i].validateItemType?.title(context) ?? '',
                  style: context.cvColors().textFirst.s16W400)),
              ])))),
        const SizedBox(height: 12),
        msxAuthButton(context, context.l10n().jc_sure, key: const ValueKey('auth-method-confirm'),
          enable: widget.listData.isNotEmpty, onTap: () {
            final selected = widget.listData[_selected];
            context.pop();
            widget.onChoose(selected);
          }),
      ]))));
}
