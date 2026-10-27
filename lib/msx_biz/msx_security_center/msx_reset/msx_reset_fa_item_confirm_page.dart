import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXResetFaItemConfirmPage extends StatefulWidget {
  const MSXResetFaItemConfirmPage({
    super.key,
    required this.faBizType,
    this.faCheckId,
  });

  final MSXFaBizType faBizType;
  final String? faCheckId;

  @override
  State<MSXResetFaItemConfirmPage> createState() =>
      MSX_ResetFaItemConfirmPageState();
}

class MSX_ResetFaItemConfirmPageState extends State<MSXResetFaItemConfirmPage> {
  final _repository = MSXSecurityCenterRepository();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MSXJCAppBar(title: ' '),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 100),
                    SvgPicture.asset(
                      width: 60,
                      height: 60,
                      context.assetNoDark(
                          MsximageAsset.assetSvgMsxSecurityResetpwdTip),
                      // colorFilter: ColorFilter.mode(
                      //     context.cvColors().main, BlendMode.srcATop),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      context.l10n().reset_confim_title,
                      textAlign: TextAlign.center,
                      style: context
                          .font21()
                          .copyWith(fontWeight: MSXFontWeightXT.medium),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      context.l10n().reset_confirm_tip,
                      textAlign: TextAlign.center,
                      style: context
                          .font15()
                          .copyWith(color: context.cvColors().textSecond),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: MSXCommonButton(
                        context.l10n().cancel,
                        height: 48,
                        borderRadius: 24,
                        enableBackgroundColor:
                            context.cvColors().btnSoft,
                        textStyle: TextStyle(
                          color: context.cvColors().textFirst
                        ),
                        onTap: () {
                          context.popHybrid();
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MSXCommonButton(
                        context.l10n().confirm,
                        height: 48,
                        borderRadius: 24,
                        btnStyle: MSXCommonButtonStyle.black,
                        onTap: () {
                          _doConfirm();
                        },
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: MediaQuery.of(context).padding.bottom),
            ],
          ),
        ],
      ),
    );
  }

  void _doConfirm() {
    MSXLoading.show();
    _repository
        .getFaCheckItem(
            faBizType: widget.faBizType.value, faCheckId: widget.faCheckId)
        .then((value) {
      MSXLoading.dismiss();
      if (value == null) return;
      if (value.faAuthItems().isEmpty) {
        // 无验证项时直接校验结果
        final faCheckId = value.faCheckId;
        if (faCheckId != null) {
          _checkFa(
            faBizType: widget.faBizType,
            faCheckId: faCheckId,
            isAnswer: value.isAnswer,
          );
        }
      } else {
        // 有验证项时进行验证（验证页已与常规业务合并，通过 faBizType 区分）
        MSXSecurityCenterRouters.goFaItemCheckPage(
          context,
          faBizType: widget.faBizType,
          model: value,
          isAnswer: value.isAnswer,
          useLargeTitle: 1,
        );
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  /// 验证安全项
  void _checkFa(
      {required MSXFaBizType faBizType,
      required String faCheckId,
      int? isAnswer}) {
    MSXLoading.show();
    _repository
        .getFaResult(faBizType: faBizType.value, faCheckId: faCheckId)
        .then((value) {
      MSXLoading.dismiss();
      if (value == null) return;
      switch (faBizType) {
        case MSXFaBizType.resetGa:
        case MSXFaBizType.notLoginResetGa:
          if (isAnswer == 1) {
            // 答题
            MSXSecurityCenterRouters.goResetFaItemAnswerPage(
              context,
              faBizType: faBizType,
              faResultId: value,
              faCheckId: faCheckId,
            );
          } else {
            // 不答题
            MSXSecurityCenterRouters.goResetFaItemKycPage(
              context,
              faBizType: faBizType,
              faResultId: value,
              faCheckId: faCheckId,
            );
          }
          break;
        default:
          // 重置
          MSXSecurityCenterRouters.goResetFaItemSetPage(context,
              faBizType: faBizType,
              faResultId: value,
              faCheckId: faCheckId,
              isAnswer: isAnswer);
          break;
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }
}
