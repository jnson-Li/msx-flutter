import 'package:dartx/dartx.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';

import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';

import 'package:msx/msx_user_center/msx_repository/msx_user_center_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXCloseAccountPage extends StatefulWidget {
  const MSXCloseAccountPage({super.key});

  @override
  State<MSXCloseAccountPage> createState() => MSX_CloseAccountPageState();
}

class MSX_CloseAccountPageState extends State<MSXCloseAccountPage> {
  /// 后果已读
  bool _isCheckConsequence = false;

  /// 资产已读
  bool _isCheckAsset = false;

  bool get _canDelete => _isCheckConsequence && _isCheckAsset;

  /// 资产
  String? _balance;

  @override
  void initState() {
    super.initState();
    _getBalance();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().close_account),
      body: Column(
        children: [
          _messageWidget(context),
          _bottomWidget(context),
        ],
      ),
    );
  }

  Widget _messageWidget(BuildContext context) {
    return Expanded(
      child: SingleChildScrollView(
        child: Container(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 30),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_20),
                child: Text(
                  context.l10n().disable_content1,
                  style:
                      context.font18().copyWith(fontWeight: MSXFontWeightXT.w500),
                ),
              ),
              _boxWidget(
                context,
                children: [
                  _confirmWidget(context,
                      text: context.l10n().disable_content2, isShowIcon: true),
                  _confirmWidget(context,
                      text: context.l10n().disable_content3, isShowIcon: true),
                  _confirmWidget(context,
                      text: context.l10n().disable_content4, isShowIcon: true),
                ],
              ),
              const SizedBox(height: 20),
              MSXCommonDividerLine(),
              const SizedBox(height: 30),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: MSXUIConstants.px_20),
                child: Text(
                  context.l10n().disable_content5,
                  style:
                      context.font18().copyWith(fontWeight: MSXFontWeightXT.w500),
                ),
              ),
              _boxWidget(
                context,
                children: [
                  _confirmWidget(
                    context,
                    text: context.l10n().disable_content6,
                  ),
                  _confirmWidget(
                    context,
                    text: context.l10n().disable_content7,
                  ),
                  _confirmWidget(
                    context,
                    text: context.l10n().disable_content8,
                  ),
                  _confirmWidget(
                    context,
                    text: context.l10n().disable_content9,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.l10n().disable_content10,
                    style: context
                        .font14()
                        .copyWith(color: context.cvColors().textIconBrandRed),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomWidget(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 10, 20, MediaQuery.of(context).padding.bottom + 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _isCheckConsequence = !_isCheckConsequence;
              });
            },
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SvgPicture.asset(
                  context.asset(
                      _isCheckConsequence
                          ? MsximageAsset.assetSvgMsxIconsRoundSelected
                          : MsximageAsset.assetSvgMsxIconsRoundUnselected,
                      noDark: true),
                  width: MSXUIConstants.px_20,
                  height: MSXUIConstants.px_20,
                  colorFilter: _isCheckConsequence
                      ? null
                      : ColorFilter.mode(
                          context.cvColors().textDisable,
                          BlendMode.srcIn),
                ),
                SizedBox(width: MSXUIConstants.px_10),
                Expanded(
                  child: Text(
                    context.l10n().disable_content11,
                    style: context
                        .font14()
                        .copyWith(fontWeight: MSXFontWeightXT.medium),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: MSXUIConstants.px_15),
          InkWell(
            onTap: () {
              setState(() {
                _isCheckAsset = !_isCheckAsset;
              });
            },
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SvgPicture.asset(
                  context.asset(
                      _isCheckAsset
                          ? MsximageAsset.assetSvgMsxIconsRoundSelected
                          : MsximageAsset.assetSvgMsxIconsRoundUnselected,
                      noDark: true),
                  width: MSXUIConstants.px_20,
                  height: MSXUIConstants.px_20,
                  colorFilter: _isCheckAsset
                      ? null
                      : ColorFilter.mode(
                          context.cvColors().textDisable,
                          BlendMode.srcIn),
                ),
                SizedBox(width: MSXUIConstants.px_10),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final balance = ' ${_balance ?? '0'} USDT';
                      final pattern = EasyRichTextPattern(
                        targetString: balance,
                        style: context.font14().copyWith(
                            fontWeight: MSXFontWeightXT.regular,
                            color: context.cvColors().textIconBrandRed),
                      );
                      return EasyRichText(
                        context.l10n().disable_content12.format([balance]),
                        defaultStyle: context
                            .font14()
                            .copyWith(fontWeight: MSXFontWeightXT.regular),
                        patternList: [pattern],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: MSXUIConstants.px_24),
          MSXRoundedButton(
            context.l10n().close_account,
            backgroundColor: _canDelete
                ? context.cvColors().textIconBrandRed
                : context.cvColors().buttonDisabledColor,
            textColor: context.cvColors().textWhite,
            height: MSXUIConstants.px_48,
            borderRadius: MSXUIConstants.px_24,
            onPressed: () {
              if (_canDelete) {
                showBasicDialog(
                  context: context,
                  title: context.l10n().risk_warning,
                  content: context.l10n().risk_tip_content,
                  negativeText: context.l10n().keep_account,
                  positiveText: context.l10n().close_account_btn,
                  positiveOnPressed: () {
                    context.popHybrid();
                    getFaCheckItem(
                            faBizType: MSXFaBizType.closeAccount.value,
                            faCheckId: null,
                            userName: null)
                        .then((value) {
                      MSXSecurityAuthenticationRouters()
                          .flutterPushToAuth(context,
                              faBizType: MSXFaBizType.closeAccount,
                              model: value,
                              puzzleValidateString: "")
                          .then((faResultId) {
                        if (faResultId != null && faResultId.isNotNullOrBlank) {
                          _closeAccount(faResultId: faResultId);
                        }
                      });
                    });
                  },
                );
              }
            },
          ),
        ],
      ),
    );
  }

  /// 获取总资产
  void _getBalance() {
    MSXHomeRepository().balanceTotal().then((value) {
      setState(() {
        _balance = value?.totalUsdtAmount
            ?.toDecimalString(minDigits: 4, mode: MSXRoundingMode.floor);
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 关闭账号
  void _closeAccount({required String faResultId}) {
    MSXSecurityCenterRepository()
        .closeAccount(faResultId: faResultId)
        .then((value) {
      XCMToast.success(context.l10n().account_closed_suc);
      MSXUserCenterRepository().logoutClearData();
      context.popToRoot();
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  Widget _confirmWidget(BuildContext context,
      {required String text, bool? isShowIcon}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(0, MSXUIConstants.px_10, 0, MSXUIConstants.px_10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Visibility(
            visible: isShowIcon ?? false,
            child: SvgPicture.asset(
              context.asset(
                MsximageAsset.assetSvgMsxIconsIconChecked,
              ),
              colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst, BlendMode.srcATop),
            ),
          ),
          Visibility(
              visible: isShowIcon ?? false, child: const SizedBox(width: 8)),
          Expanded(
            child: Text(
              text,
              style: context
                  .font14()
                  .copyWith(color: context.cvColors().textFirst),
            ),
          ),
        ],
      ),
    );
  }

  Widget _boxWidget(BuildContext context,
      {List<Widget> children = const <Widget>[]}) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          MSXUIConstants.px_20, MSXUIConstants.px_20, MSXUIConstants.px_20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
