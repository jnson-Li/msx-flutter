import 'dart:convert';

import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_code_main_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_security_authentication_item_view.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_security_authentication_progress_card_view.dart';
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
  /// 当前展示的验证项列表（可能被 PassKey 模式替换为单项）
  late List<MSXFaItemModel?> listData = [];

  /// 后端返回的完整 2FA 验证项模型
  late MSXFaAuthItemsModel data;

  /// 验证项对应的 Widget 列表
  late List<Widget> viewChildren = [];

  /// 已完成验证的项数，用于进度展示
  int checkedItem = 0;

  /// 通行密钥是否可用（服务端开启 + 设备支持）
  bool passKeyCanUse = false;

  /// 通行密钥底部切换文案
  String passKeyStr = "";

  /// 需要验证的总项数
  int totalCheck = 0;

  @override
  void initState() {
    super.initState();
    getData();
  }

  /// 初始化：解析后端验证项数据，检测 PassKey 可用性并构建验证项列表
  void getData() {
    /// 将后端返回的 JSON 字符串解析为验证项模型
    Map<String, dynamic> jsonMap = {};
    try {
      jsonMap = json.decode(widget.securityResp);
    } catch (e) {
      logger.e('$e');
    }
    setState(() {
      data = MSXFaAuthItemsModel.fromMap(jsonMap);
    });

    /// 检测设备是否支持通行密钥（PassKey），支持则优先展示
    passkeysEnable().then((value) {
      if (!mounted) return;
      setState(() {
        passKeyCanUse = (data.passkeyEnable == true && value);
        getSecurityAuthenticationItem(isShowPasskey: true);
      });
    });
  }

  /// 根据 PassKey 状态构建验证项列表
  /// PassKey 模式：仅展示一个 PassKey 验证项；普通模式：展示所有后端返回的验证项
  void getSecurityAuthenticationItem(
      {bool isShowPasskey = false, bool passkeyStatus = false}) {
    viewChildren.clear();

    // PassKey 可用且处于 PassKey 展示模式时，仅构建 PassKey 单项
    if (data.passkeyEnable == true && passKeyCanUse && isShowPasskey) {
      var dataBean = MSXFaItemModel(
          priority: 100,
          validateItemType: MSXValidateItemType.passKey,
          codeType: data.faItems?[0].codeType,
          status: passkeyStatus);
      setState(() {
        listData = [dataBean];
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
      });
    } else {
      // 普通模式：遍历所有验证项（邮箱/手机/谷歌等）构建列表
      setState(() {
        if (data.faItems != null && data.faItems!.isNotEmpty) {
          listData = data.faItems!;
        }
        for (var element in listData) {
          viewChildren.add(MSXSecurityAuthenticationItemView(
            bean: element,
            itemTap: () {
              // 已验证的项不可重复点击
              if (element != null && element.status != true) {
                _goCodePage(context, element);
              }
            },
          ));
        }
        totalCheck = listData.length;
        passKeyStr = context.l10n().pass_key_complete_verification;
      });
    }
  }

  /// 点击验证项后跳转验证码输入页，完成后更新该项状态
  /// PassKey 返回 String 类型的 faResultId，普通验证项返回 bool 表示是否通过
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
            widget.loginType?.value,
            faBizTypeName: widget.faBizType.name),
        extra: item);
    if (!mounted) return;
    if (result == null) return;

    if (item.validateItemType == MSXValidateItemType.passKey) {
      // PassKey 验证通过：标记该项完成，直接用返回的 faResultId 完成业务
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
      // 普通验证项通过：更新对应项状态，全部通过后触发最终验证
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
        });
        // 重建验证项列表（内部会调用 setState）
        getSecurityAuthenticationItem(
            isShowPasskey: false, passkeyStatus: false);
        // 所有验证项均通过，向服务端换取最终凭证
        if (data.faItems?.where((itt) => itt.status == true).length ==
            listData.length) {
          getFaResultV2(false, "");
        }
      }
    }
  }

  /// 所有验证项完成后，向服务端换取最终验证凭证
  /// PassKey 走专用通道，普通验证项走通用 getFaResultV2 接口
  void getFaResultV2(bool passKey, String? faResultId) async {
    if (passKey) {
      // PassKey 验证通过，直接用 faResultId 完成业务流程
      getPassKeyResult(
          widget.faBizType, faResultId ?? "", context, widget.ifCloseLastPage);
    } else {
      // 所有普通验证项通过后，用 faCheckId 换取最终凭证
      getFaResultV2Utils(widget.faBizType, data.faCheckId ?? "", context,
          widget.ifCloseLastPage);
    }
  }

  @override
  Widget build(BuildContext context) {
    // faType == 1：服务端指定为单一验证流，直接进入验证码输入页（如登录场景）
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
                  // 标题：安全验证
                  const SizedBox(height: MSXUIConstants.px_20),
                  Text(context.l10n().security_auth,
                      style: context.cvColors().textFirst.s26W600),
                  const SizedBox(height: MSXUIConstants.px_16),
                  // 进度提示卡片：请完成以下安全验证 1/2
                  MsxSecurityAuthenticationProgressCardView(
                    checkedItem: checkedItem,
                    totalCheck: totalCheck,
                  ),
                  const SizedBox(height: MSXUIConstants.px_16),
                  // 验证项列表：邮箱/手机/谷歌/PassKey 等
                  Column(
                    children: viewChildren,
                  ),
                  // PassKey 可用时底部显示切换链接，点击切换 PassKey 与普通验证项展示
                  if (data.passkeyEnable == true && passKeyCanUse)
                    InkWell(
                      onTap: () {
                        if (passKeyStr == context.l10n().pass_key_cannot_used) {
                          // 当前是 PassKey 不可用状态，切换回普通验证项列表
                          getSecurityAuthenticationItem(isShowPasskey: false);
                        } else {
                          // 当前是普通验证项列表，切换到 PassKey 展示
                          getSecurityAuthenticationItem(isShowPasskey: true);
                        }
                      },
                      child: Text(passKeyStr,
                          style: context
                              .font16()
                              .copyWith(color: context.cvColors().textBrand)),
                    )
                ],
              ),
            ),
          );
  }
}
