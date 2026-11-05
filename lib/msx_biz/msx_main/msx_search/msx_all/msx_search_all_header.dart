import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_wallets/msx_index.dart';

class MSXSearchAllHeader extends StatefulWidget {
  const MSXSearchAllHeader({
    super.key,
    required this.controller,
  });

  final TextEditingController controller;

  @override
  State<MSXSearchAllHeader> createState() => MSX_JuSearchAllHeaderState();
}

class MSX_JuSearchAllHeaderState extends State<MSXSearchAllHeader> {
  /// 精准匹配的币种，不为空则显示入金按钮
  String matchToken = '';

  final MSXCurrencyConfigRepository repository = MSXCurrencyConfigRepository();

  @override
  void initState() {
    super.initState();

    widget.controller.addListener(_listenFunc);
  }

  @override
  void dispose() {
    super.dispose();

    widget.controller.removeListener(_listenFunc);
  }

  void _listenFunc() {
    String text = widget.controller.text;
    if (text.isNotEmpty) {
      final config = repository.getCurrencyConfig(currency: text);
      if (config != null) {
        setState(() {
          matchToken = config.currency ?? "";
        });
      } else {
        matchToken = "";
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Visibility(
      visible: matchToken.isNotEmpty,
      child: Column(
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () {
                    FocusScope.of(context).requestFocus(FocusNode());
                    if (MSXUserInfoManager().isLogin() == false) {
                      pushToLogin();
                    } else {
                      String path = MSXWalletsRouters.rechargeMain(
                        matchToken,
                        MSXRechargeFromAccountType.spot,
                      );
                      context.push(path);
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    height: MSXUIConstants.px_48,
                    alignment: Alignment.center,
                    margin: const EdgeInsets.only(
                      left: MSXUIConstants.px_16,
                      right: MSXUIConstants.px_16,
                    ),
                    decoration: BoxDecoration(
                      color: context.cvColors().bgSecond,
                      borderRadius: BorderRadius.circular(MSXUIConstants.px_24),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxWalletsWalletDeposit,noDark: true,),
                          width: 24,
                          height: 24,
                          colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          context.l10n().wallet_recharge +
                              " " +
                              matchToken.toUpperCase(),
                          style: context.cvColors().textFirst.s14W500,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
