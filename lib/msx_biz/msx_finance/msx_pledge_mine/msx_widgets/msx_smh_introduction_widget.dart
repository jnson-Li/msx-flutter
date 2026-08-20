import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';

class MSXJCSmhIntroductionWidget extends ConsumerStatefulWidget {
  const MSXJCSmhIntroductionWidget({
    super.key,
    required this.productsItem,
  });

  //
  final MSXJCFinancialProductsItem? productsItem;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCSmhIntroductionWidgetState();
  }
}

class MSX_JCSmhIntroductionWidgetState extends ConsumerState<MSXJCSmhIntroductionWidget> {
  //
  MSXJCFinanceProductType? get _productType {
    return MSXJCFinanceProductType.fromValue(widget.productsItem?.productType) ?? MSXJCFinanceProductType.HASH_RATE;
  }

  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    List<Widget> columnChildren = [
      rowTwoTitleWidget(
        context: context,
        leftTitle: context.l10n().kms_introduction, // "项目介绍",
      ),
      const SizedBox(
        height: 20,
      ),
    ];
    columnChildren.add(
      _introductionWidget(),
    );
    return Column(
      children: columnChildren,
    );
  }

  Widget _introductionWidget() {
    List<String> values = [];
    List<String> titles = [];
    if (_productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      titles = [
        context.l10n().entry_name, // "项目名称",
        context.l10n().total_amount, // "币种总量",
        context.l10n().consensus_mechanism, // "共识机制",
        context.l10n().uptime, // "主网上线时间",
        context.l10n().token_allocation, //  "代币分配",
        context.l10n().project_financing, // "项目融资",
        context.l10n().mining_cycle, // "挖矿周期",
        context.l10n().mining_rules, // "挖矿规则",
        context.l10n().revenue_rules, // "收益规则",
      ];
      values = [
        context.l10n().entry_name_value,
        context.l10n().total_amount_value,
        context.l10n().consensus_mechanism_value,
        "2023-07-14",
        context.l10n().token_allocation_value,
        context.l10n().project_financing_value,
        context.l10n().mining_cycle_value,
        context.l10n().mining_rules_value,
        context.l10n().revenue_rules_value,
      ];
    } else if (_productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      titles = [
        context.l10n().entry_name,           // "项目名称",
        context.l10n().total_amount,         // "币种总量",
        context.l10n().consensus_mechanism,  // "共识机制",
        context.l10n().uptime,               // "主网上线时间",
        context.l10n().token_allocation,     // "代币分配",
        context.l10n().kas_mine_machines,    // "挖矿机器",
        context.l10n().mining_rules,         // "挖矿规则",
        context.l10n().revenue_rules,        // "收益规则",
      ];
      values = [
        context.l10n().kas_entry_name_value,
        context.l10n().kas_total_amount_value,
        context.l10n().kas_consensus_mechanism_value,
        "2021-11-01",
        context.l10n().kas_token_allocation_value,
        context.l10n().kas_mine_machines_value,
        context.l10n().kas_mining_rules_value,
        context.l10n().kas_revenue_rules_value,
      ];
    }

    List<Widget> columnChildren = [];
    for (int index = 0; index < titles.length; index++) {
      columnChildren.add(
        _cellWidget(
          title: titles[index],
          value: values[index],
        ),
      );
      columnChildren.add(
        const SizedBox(height: 1,),
      );
    }
    return Container(
      width: kJCScreenUtil.screenWidth - 16 * 2,
      padding: const EdgeInsets.only(left: 1, right: 1, top: 1, bottom: 1),
      decoration: BoxDecoration(
        color: context.cvColors().bgInputBoxBg,
      ),
      child: Column(
        children: columnChildren,
      ),
    );
  }

  Widget _cellWidget({
    required String? title,
    required String? value,
  }) {
    double leftWidth = 80;
    return Container(
      width: kJCScreenUtil.screenWidth - 16 * 2 - 2,
      constraints: const BoxConstraints(minHeight: 40),
      color: context.cvColors().bgFirst,
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: leftWidth,
              padding: const EdgeInsets.only(left: 10, right: 10),
              constraints: const BoxConstraints(minHeight: 40),
              alignment: Alignment.center,
              child: Text(
                  title ?? "",
                  textAlign: TextAlign.center,
                  style: context.h4().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXAppInfoManager().languageIsChinese() ? FontWeight.w600 : FontWeight.w500,
                    height: 1,
                  ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  )
              ),
            ),
            Expanded(
                child: Container(
                  width: 1,
                  color: context.cvColors().bgInputBoxBg,
                )
            ),
            Container(
              width: kJCScreenUtil.screenWidth - 16 * 2 - 3 - leftWidth,
              padding: const EdgeInsets.only(left: 10, right: 10, top: 10, bottom: 10),
              constraints: const BoxConstraints(minHeight: 40),
              alignment: Alignment.centerLeft,
              child: Text(
                  value ?? "",
                  textAlign: TextAlign.left,
                  style: context.h4().copyWith(
                    color: context.cvColors().textSecond,
                    fontWeight: FontWeight.w400,
                    height: 1,
                  ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  )
              ),
            ),
          ],
        ),
      ),
    );
  }
}
