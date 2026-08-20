import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_string_ext.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';

class SignBaseController extends MSXBaseController {
  // final dapp = Get.find<DappController>();
}

abstract class SignBase extends StatefulWidget {
  final String? dappUrlHost;
  final ChainInfo chainInfo;

  const SignBase({
    super.key,
    this.dappUrlHost,
    required this.chainInfo,
  });
}

abstract class SignBaseState<T extends SignBase> extends MSXBaseState<T, SignBaseController> {
  bool loading = false;

  bool rightBtnLoading = false;

  SignBaseController? createController() => SignBaseController();

  Widget buildHeader() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          width: 0.5,
          color: context.cvColors().divideFirstLine,
        ),
      ),
      width: double.infinity,
      alignment: Alignment.center,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.dappUrlHost ?? "",
            style: context
                .font14()
                .copyWith(fontWeight: MSXUIConstants.fontWeight500, color: context.cvColors().textFirst),
          ),
          SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration:
                BoxDecoration(borderRadius: BorderRadius.circular(8), color: context.cvColors().bgThird),
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "${context.l10n().wallet}A",
                  style: context
                      .font14()
                      .copyWith(fontWeight: MSXUIConstants.fontWeight400, color: context.cvColors().textIconRebateHints),
                ),
                SizedBox(width: 24),
                FutureBuilder<String?>(
                    future: MSXWeb3AccountService.ins.getAddress(),
                    builder: (ctx, shotdata) {
                      return SizedBox(
                        width: 140,
                        child: Text(
                          (shotdata.data ?? "").hideMiddle(),
                          maxLines: 1,
                          textAlign: TextAlign.end,
                          overflow: TextOverflow.ellipsis,
                          style: context.font14().copyWith(
                              fontWeight: MSXUIConstants.fontWeight500, color: context.cvColors().textFirst),
                        ),
                      );
                    }),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget buildContent() {
    return Column(
      children: [],
    );
  }

  String getTitle();

  String getRightButtonTitle() {
    return context.l10n().confirm;
  }

  String getLeftButtonTitle() {
    return context.l10n().cancel;
  }

  bool getEnableRightButton() {
    return true;
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: getTitle(),
      titleWidget: null,
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    return Column(
      children: [buildHeader(), Expanded(child: buildContent()), buildButton()],
    ).extStyle(margin: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 12)).onTap(() {
      FocusScopeNode currentFocus = FocusScope.of(context);
      if (!currentFocus.hasPrimaryFocus && currentFocus.focusedChild != null) {
        FocusManager.instance.primaryFocus?.unfocus();
      }
    });
  }

  Widget buildButton() {
    return Row(
      children: [
        Expanded(
          child: MSXCommonButton(
            getLeftButtonTitle(),
            enableTextColor: context.cvColors().textFirst,
            enableBackgroundColor: context.cvColors().bgSecond,
            onTap: () {
              onTapLeft();
            },
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: MSXCommonButton(
            getRightButtonTitle(),
            enable: getEnableRightButton(),
            onTap: () {
              onTapRight();
            },
          ),
        )
      ],
    ).extStyle(margin: const EdgeInsets.fromLTRB(0, 12, 0, 0));
  }

  void onTapRight();

  void onTapLeft() {
    Navigator.of(context).maybePop();
  }
}
