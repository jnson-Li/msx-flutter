import 'dart:convert';

import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_code_main_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_security_authentication_item_view.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_center_utils.dart';

class MSXSecurityAuthenticationNewPage extends StatefulWidget {
  const MSXSecurityAuthenticationNewPage(
      {super.key,
      required this.faBizType,
      required this.securityResp,
      this.puzzleValidateString,
      this.ifCloseLastPage,
      this.withdrawData,
      this.loginType});

  /// 业务类型
  final MSXFaBizType faBizType;

  /// 2fa检查项JSON字符串
  final String securityResp;

  /// 极验
  final String? puzzleValidateString;

  /// 是否关闭上一个页面
  final bool? ifCloseLastPage;

  /// 提现数据
  final String? withdrawData;

  /// 登录类型
  final MSXLoginType? loginType;

  @override
  State<MSXSecurityAuthenticationNewPage> createState() =>
      MSX_SecurityAuthenticationNewPageState();
}

class MSX_SecurityAuthenticationNewPageState
    extends State<MSXSecurityAuthenticationNewPage> {
  late List<MSXFaItemModel?> listData = [];
  late MSXFaAuthItemsModel data;
  late List<Widget> viewChildren = [];

  ///已经验证的验证项
  int checkedItem = 0;

  /// 通行密钥是否可用
  bool passKeyCanUse = false;

  ///是否展示的是通行密钥的选项
  bool showPassKeyItem = false;

  ///通行密钥文案
  String passKeyStr = "";

  ///通行密钥文案是否显示
  bool showPassKey = false;

  ///需要验证的项
  int totalCheck = 0;

  @override
  void initState() {
    super.initState();
    getData();
  }

  ///获取需要验证的验证项
  void getData() {
    /// 解析2fa验证项
    Map<String, dynamic> jsonMap = {};
    try {
      jsonMap = json.decode(widget.securityResp);
    } catch (e) {
      logger.e('$e');
    }
    setState(() {
      data = MSXFaAuthItemsModel.fromMap(jsonMap);
    });

    /// 安全密钥是否可用
    passkeysEnable().then((value) {
      setState(() {
        passKeyCanUse = (data.passkeyEnable == true && value);
        getSecurityAuthenticationItem(isShowPasskey: true);
      });
    });
  }

  /// 验证项布局
  void getSecurityAuthenticationItem(
      {bool isShowPasskey = false, bool passkeyStatus = false}) {
    viewChildren.clear();
    if (data.passkeyEnable == true && passKeyCanUse && isShowPasskey) {
      var dataBean = MSXFaItemModel(
          priority: 100,
          validateItemType: MSXValidateItemType.passKey,
          codeType: data.faItems?[0].codeType,
          status: passkeyStatus);
      setState(() {
        List<MSXFaItemModel?> list = [];
        list.add(dataBean);
        listData = list;
        viewChildren.add(MSXSecurityAuthenticationItemView(
          bean: dataBean,
          itemTap: () {
            if (dataBean.status != true) {
              _goCodePage(context, dataBean);
            }
          },
        ));
        totalCheck = 1;
        passKeyStr = context.l10n().pass_key_cannot_used;
        showPassKey = true;
      });
    } else {
      setState(() {
        if (data.faItems != null && data.faItems!.isNotEmpty) {
          listData = data.faItems!;
        }
        for (var element in listData) {
          viewChildren.add(MSXSecurityAuthenticationItemView(
            bean: element,
            itemTap: () {
              if (element != null && element.status != true) {
                _goCodePage(context, element);
              }
            },
          ));
        }
        totalCheck = listData.length;
        passKeyStr = context.l10n().pass_key_complete_verification;
        showPassKey = false;
      });
    }
  }

  ///前往验证码输入页面
  void _goCodePage(BuildContext context, MSXFaItemModel item) async {
    var type = MSXValidateItemType.fromInt(item.validateItemType) ??
        MSXValidateItemType.email;
    final result = await context.push(
        MSXSecurityAuthenticationRouters.securityAuthenticationCodePage(
            widget.securityResp,
            type.value,
            widget.faBizType.value,
            widget.puzzleValidateString,
            widget.withdrawData,
            widget.loginType?.value),
        extra: item);
    if (!mounted) return;
    if (result == null) return;
    if (item.validateItemType == MSXValidateItemType.passKey) {
      listData
          .firstWhereOrNull(
              (element) => element?.validateItemType == item.validateItemType)
          ?.status = true;
      setState(() {
        checkedItem = listData.where((itt) => itt?.status == true).length;
      });
      getSecurityAuthenticationItem(isShowPasskey: true, passkeyStatus: true);
      if (result is String) {
        getFaResultV2(true, result);
      }
    } else {
      if (result is bool) {
        setState(() {
          data.faItems
              ?.firstWhereOrNull((element) =>
                  element.validateItemType == item.validateItemType)
              ?.status = result;
          listData
              .firstWhereOrNull((element) =>
                  element?.validateItemType == item.validateItemType)
              ?.status = result;
          checkedItem =
              data.faItems?.where((itt) => itt.status == true).length ?? 0;
          getSecurityAuthenticationItem(
              isShowPasskey: false, passkeyStatus: false);
        });
        if (data.faItems?.where((itt) => itt.status == true).length ==
            listData.length) {
          getFaResultV2(false, "");
        }
      }
    }
  }

  ///验证项输入完成进行验证
  void getFaResultV2(bool passKey, String? faResultId) async {
    if (passKey) {
      /// 通行密钥完成，不请求getFaResultV2
      getPassKeyResult(
          widget.faBizType, faResultId ?? "", context, widget.ifCloseLastPage);
    } else {
      getFaResultV2Utils(widget.faBizType, data.faCheckId ?? "", context,
          widget.ifCloseLastPage);
    }
  }

  @override
  Widget build(BuildContext context) {
    return (data.faType == 1 &&
            data.faItems != null &&
            (data.faItems?.isNotEmpty == true))
        ? MSXSecurityAuthenticationCodeMainPage(
            securityResp: widget.securityResp,
            item: null,
            type: null,
            faBizType: widget.faBizType,
            puzzleValidateString: widget.puzzleValidateString)
        : Scaffold(
            appBar: const MSXJCAppBar(),
            body: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: MSXUIConstants.px_20),
                  Text(context.l10n().security_auth,
                      style: context.cvColors().textFirst.s26W600),
                  const SizedBox(height: MSXUIConstants.px_8),
                  Text(context.l10n().first_verify,
                      style: context.cvColors().textThird.s12W400),
                  const SizedBox(height: MSXUIConstants.px_8),
                  Text("$checkedItem/$totalCheck",
                      style: context.cvColors().main.s26W600),
                  const SizedBox(height: 30),
                  Column(
                    children: viewChildren,
                  ),
                  if (data.passkeyEnable == true && passKeyCanUse)
                    InkWell(
                      onTap: () {
                        if (passKeyStr == context.l10n().pass_key_cannot_used) {
                          getSecurityAuthenticationItem(isShowPasskey: false);
                        } else {
                          getSecurityAuthenticationItem(isShowPasskey: true);
                        }
                      },
                      child: Text(passKeyStr,
                          style: context
                              .font16()
                              .copyWith(color: context.cvColors().main)),
                    )
                ],
              ),
            ),
          );
  }
}
