import 'dart:io';

import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_security_authentication_other_popup_item_page.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';

class MSXSecurityAuthenticationOtherPage extends ConsumerStatefulWidget {
  const MSXSecurityAuthenticationOtherPage(
      {super.key, required this.listData, required this.onChoose});

  final List<MSXFaItemModel> listData;
  final Function(MSXFaItemModel) onChoose;

  @override
  ConsumerState<MSXSecurityAuthenticationOtherPage> createState() =>
      MSX_SecurityAuthenticationOtherPage();
}

class MSX_SecurityAuthenticationOtherPage
    extends ConsumerState<MSXSecurityAuthenticationOtherPage> {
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
}
