import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_security_center/msx_softnote_textfield_widget.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:go_router/go_router.dart';

/// 添加联系方式弹框
void showAddPhoneDialog(
    {required BuildContext context, final AddPhoneCallback? onCompleted}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(MSXUIConstants.px_20))),
      builder: (context) {
        return MSXAddPhoneDialog(onCompleted: onCompleted);
      });
}

typedef AddPhoneCallback = void Function(String phone, bool isTg);

class MSXAddPhoneDialog extends StatefulWidget {
  const MSXAddPhoneDialog({
    super.key,
    this.onCompleted,
  });
  final AddPhoneCallback? onCompleted;
  @override
  State<MSXAddPhoneDialog> createState() => MSX_AddPhoneDialogState();
}

class MSX_AddPhoneDialogState extends State<MSXAddPhoneDialog>
    with SingleTickerProviderStateMixin {
  late TextEditingController _controller;
  late FocusNode _focusNode;

  late TabController? _tabController;
  Color? _borderColor;

  /// 选中的下标
  int _tabIndex = 0;

  /// 联系方式
  String contactInformation = '';

  /// 区号
  String areaCode = '';

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _tabController = TabController(length: 2, vsync: this);
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      if (mounted) {
        setState(() {
          if (_focusNode.hasFocus) {
            _borderColor = context.cvColors().textFirst;
          } else {
            _borderColor = null;
          }
        });
      }
    });
    _tabController?.addListener(() {
      final index = _tabController?.index ?? 0;
      if (mounted) {
        setState(() {
          if (_tabIndex != index) {
            _tabIndex = index;
            areaCode = '';
            contactInformation = '';
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
                MSXUIConstants.px_20,
                0,
                MSXUIConstants.px_20,
                MediaQuery.of(context).viewInsets.bottom + 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.center,
                  child: MSXCommonDialogHeaderWidget(
                    title: context.l10n().c2c_please_add_contact_information,
                  ),
                ),
                SizedBox(
                  height: MSXUIConstants.px_20,
                ),
                TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  indicator: const BoxDecoration(),
                  padding: const EdgeInsets.fromLTRB(0, 0, 0, 0),
                  labelPadding: const EdgeInsets.fromLTRB(0, 0, 16, 0),
                  labelColor: context.cvColors().textFirst,
                  unselectedLabelColor:
                      context.cvColors().textDisable,
                  labelStyle: context.font15().copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                  unselectedLabelStyle: context.font15().copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                  tabs: [
                    context.l10n().c2c_telegram,
                    '邮箱',
                  ].map((e) => Tab(text: e)).toList(),
                ),
                SizedBox(
                  height: MSXUIConstants.px_6,
                ),
                _buildTextFieldWidget(),
                const SizedBox(
                  height: 32,
                ),
                MSXCommonButton(
                  context.l10n().jc_sure,
                  enable: contactInformation.isNotEmpty,
                  onTap: () {
                    widget.onCompleted
                        ?.call(contactInformation, _tabIndex == 0);
                    context.pop();
                  },
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  /// 输入框
  Widget _buildTextFieldWidget() {
    if (_tabIndex == 0) {
      /// telegram输入框
      return MSXTextFieldWidget(
        height: 48,
        backgroundColor: context.cvColors().bgSecond,
        border: Border.all(color: _borderColor ?? Colors.transparent),
        controller: _controller,
        focusNode: _focusNode,
        onChanged: (value) {
          contactInformation = value;
        },
        hintText: context.l10n().c2c_please_telegram_account,
      );
    } else {
      //cici:改成邮箱
      /// 手机号输入框
      return MSXSecurityCenterInputWidget(
        inputType: MSXSecurityCenterInputType.email,
        hintText: context.l10n().please_enter_email_address,
        onChanged: (text) {
          contactInformation = text;
          // if (areaCode.isNullOrEmpty) {
          //   contactInformation = text;
          // } else {
          //   contactInformation = '+${areaCode}${text}';
          // }
        },
      );
    }
  }
}
