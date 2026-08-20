import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_pledge_mine_home_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_FAQ/msx_finance_FAQ_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCLaunchPoolHomePage extends StatefulWidget {
  final int index;
  MSXJCLaunchPoolHomePage({Key? key, required this.index}) : super(key: key);

  @override
  State<MSXJCLaunchPoolHomePage> createState() => MSX_JCLaunchPoolHomePageState();
}

class MSX_JCLaunchPoolHomePageState extends State<MSXJCLaunchPoolHomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().jc_new_coin_mine,
        actions: [
          Row(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: InkWell(
                  onTap: () {
                    if (MSXUserInfoManager().isLogin() == false) {
                      pushToLogin();
                      return;
                    }
                    context.push(MSXFinanceRouters.financeOrderListPage(1));
                  },
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxFinanceTaskSquareNew,
                    colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0).copyWith(right: 16),
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const MSXFinanceFAQPage(categoryType: MSXJCFinanceCategoryType.STAKING),
                      ),
                    );
                  },
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxFinanceQuestionMarkNew,
                    colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop),
                  ),
                ),
              ),
            ],
          )
        ],
      ),
      body: const MSXJCPledgeMineHomePage(index: 0),
    );
  }
} 