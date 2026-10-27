import 'package:dartx/dartx.dart';
import 'package:msx/msx_local_auth/msx_local_auth_manger.dart';
import 'package:msx/msx_local_auth/msx_widget/msx_local_auth.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_change_verify_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_single_input_widget.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXWeb3SecurityPage extends StatefulWidget {
  const MSXWeb3SecurityPage({
    super.key,
  });

  @override
  State<MSXWeb3SecurityPage> createState() => MSX_Web3SecurityPageState();
}

class MSXWeb3SecurityPageController extends MSXBaseController {
  BuildContext context;
  RxInt biometricIndex = 0.obs;

  MSXWeb3SecurityPageController(this.context) {
    biometricIndex.value = MSXWeb3AccountService.ins.getBiometricIndex();
  }

  /// 点击列表行
  void onTapListRow({
    required MSXWeb3SecurityRowType type,
  }) {
    switch (type) {
      case MSXWeb3SecurityRowType.verify:
        _onClickEnable();
        break;
      case MSXWeb3SecurityRowType.resetPwd:
        _showInputPswDialog();
        break;
    }
  }

  _onClickEnable() async {
    bool canCheckBiometrics = await MSXLocalAuth().canCheckBiometrics();
    MSXCommonDialogWidget.show(
        context: context,
        child: MSXChangeVerifyWidget(
          canCheckBiometrics: canCheckBiometrics,
        )).then((value) {
      var index = MSXWeb3AccountService.ins.getBiometricIndex();
      if (value == index) {
        return;
      }
      if (value == 1) {
        MSXCommonDialogWidget.show(
            context: context,
            child: MSXSingleInputWidget(
              confirmCallback: (psw) {
                MSXWeb3AccountService.ins
                    .getPrivateKey(pwd: psw)
                    .then((privateKey) {
                  MSXLocalAuthManager()
                      .authenticate(context, fromWeb3: true)
                      .then((success) {
                    if (success) {
                      MSXWeb3AccountService.ins.savePwd(psw).then((res) {
                        if (res) {
                          MSXWeb3AccountService.ins.setBiometricIndex(1);
                          biometricIndex.value = 1;
                          XCMToast.success(context.l10n().set_success);
                        } else {
                          XCMToast.error(context.l10n().verify_failure);
                        }
                      });
                    } else {
                      XCMToast.error(context.l10n().verify_failure);
                    }
                  });
                }).catchError((err) {
                  XCMToast.error(context.l10n().error_psw);
                });
              },
            ));
      } else if (value == 0) {
        MSXLocalAuthManager()
            .authenticate(context, fromWeb3: true)
            .then((success) {
          if (success) {
            MSXCommonDialogWidget.show(
                context: context,
                child: MSXSingleInputWidget(
                  confirmCallback: (psw) {
                    MSXWeb3AccountService.ins
                        .getPrivateKey(pwd: psw)
                        .then((privateKey) {
                      MSXWeb3AccountService.ins.setBiometricIndex(0);
                      biometricIndex.value = 0;
                      XCMToast.success(context.l10n().set_success);
                    }).catchError((err) {
                      XCMToast.error(context.l10n().error_psw);
                    });
                  },
                ));
          } else {
            XCMToast.error(context.l10n().verify_failure);
          }
        });
      }
    });
  }

  Future _showInputPswDialog() {
    return showModalBottomSheet(
        isScrollControlled: true,
        isDismissible: true,
        context: context,
        backgroundColor: context.cvColors().bgFirst,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
        builder: (context) {
          return SafeArea(
              child: SingleChildScrollView(
                  child: Container(
                      child: Column(
            children: [
              // Center(
              //   child: SizedBox(
              //     height: 16.0,
              //     child: SvgPicture.asset(
              //       context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
              //     ),
              //   ),
              // ),
              InkWell(
                onTap: () {
                  Navigator.pop(context);
                  context.push(MSXWeb3WalletsRouters.web3WalletResetPsw);
                },
                child: Container(
                  padding: const EdgeInsets.all(20),
                  alignment: Alignment.center,
                  child: Text(
                    context.l10n().reset_psw,
                    style: context.font16(),
                  ),
                ),
              ),
              Container(
                height: 8,
                color: context.cvColors().bgCommonQuaternary,
              ),
              InkWell(
                onTap: () {
                  Navigator.pop(context);
                },
                child: Container(
                  padding: const EdgeInsets.all(20),
                  alignment: Alignment.center,
                  child: Text(
                    context.l10n().cancel,
                    style: context.font16(),
                  ),
                ),
              )
            ],
          ))));
        });
  }
}

class MSX_Web3SecurityPageState
    extends MSXWalletBaseState<MSXWeb3SecurityPage, MSXWeb3SecurityPageController> {
  @override
  void onInit() {}

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(title: context.l10n().web3_settings_security);
  }

  @override
  Widget buildBody(BuildContext context) {
    return Column(
      children: [
        _listWidget(),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _listWidget() {
    var list = MSXWeb3SecurityRowType.values.toList();
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: list.length,
      itemBuilder: (context, index) {
        final type = list[index];
        final title = type.getTitle(context);
        if (type == MSXWeb3SecurityRowType.verify) {
          return Obx(() {
            var biometricIndex = controller.biometricIndex.value;
            String value = biometricIndex == 0
                ? context.l10n().web3_pwd_verify
                : context.l10n().web3_biometric;
            return InkWell(
              onTap: () {
                controller.onTapListRow(type: type);
              },
              child: _rowWidget(context, title: title, value: value),
            );
          });
        } else {
          return InkWell(
            onTap: () {
              controller.onTapListRow(type: type);
            },
            child: _rowWidget(context, title: title, value: ''),
          );
        }
      },
    );
  }

  Widget _rowWidget(
    BuildContext context, {
    required String title,
    String? value,
  }) {
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          const SizedBox(width: MSXUIConstants.px_20),
          Text(
            title,
            style: context.font14().copyWith(fontWeight: FontWeight.w500),
          ),
          const Spacer(),
          if (value.isNotNullOrEmpty)
            Text(
              '$value',
              style: context
                  .font14()
                  .copyWith(color: context.cvColors().textThird),
            ),
          const SizedBox(width: 16),
          SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxUserArrowRight, noDark: true),
              colorFilter: ColorFilter.mode(
                  context.cvColors().textThird, BlendMode.srcATop)),
          const SizedBox(width: MSXUIConstants.px_20),
        ],
      ),
    );
  }

  @override
  MSXWeb3SecurityPageController createController() {
    return MSXWeb3SecurityPageController(context);
  }
}

enum MSXWeb3SecurityRowType {
  // 验证方式
  verify,
  //更改密码
  resetPwd;

  String getTitle(BuildContext context) {
    switch (this) {
      case MSXWeb3SecurityRowType.verify:
        return context.l10n().web3_verify_method;
      case MSXWeb3SecurityRowType.resetPwd:
        return context.l10n().change_pwd;
    }
  }
}
