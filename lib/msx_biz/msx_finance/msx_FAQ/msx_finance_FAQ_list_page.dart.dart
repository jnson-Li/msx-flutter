import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_FAQ/msx_finance_FAQ_item_widget.dart';

class MSXFinanceFAQListPage extends ConsumerStatefulWidget {
  const MSXFinanceFAQListPage({super.key, required this.categoryType});

  final MSXJCFinanceCategoryType categoryType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FinanceFAQListPageState();
}

class MSX_FinanceFAQListPageState extends ConsumerState<MSXFinanceFAQListPage> {
  late List<MSXFinanceFAQItem> _listData;

  void _initData() {
    switch (widget.categoryType) {
      case MSXJCFinanceCategoryType.SIMPLE_EARN:
        _listData = [
          MSXFinanceFAQItem.init(context.l10n().finance_faqSimpleEarn1, context.l10n().finance_faqSimpleEarn1Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSimpleEarn2, context.l10n().finance_faqSimpleEarn2Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSimpleEarn3, context.l10n().finance_faqSimpleEarn3Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSimpleEarn4, context.l10n().finance_faqSimpleEarn4Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSimpleEarn5, context.l10n().finance_faqSimpleEarn5Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSimpleEarn6, context.l10n().finance_faqSimpleEarn6Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSimpleEarn7, context.l10n().finance_faqSimpleEarn7Answer),
        ];
        break;
      case MSXJCFinanceCategoryType.SAVING:
        _listData = [
          MSXFinanceFAQItem.init(context.l10n().finance_faqSavings1, context.l10n().finance_faqSavings1Answer),
          // MSXFinanceFAQItem.init(context.l10n().finance_faqSavings2, context.l10n().finance_faqSavings2Answer),
          // MSXFinanceFAQItem.init(context.l10n().finance_faqSavings3, context.l10n().finance_faqSavings3Answer),
          // MSXFinanceFAQItem.init(context.l10n().finance_faqSavings4, context.l10n().finance_faqSavings4Answer),
          // MSXFinanceFAQItem.init(context.l10n().finance_faqSavings5, context.l10n().finance_faqSavings5Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSavings6, context.l10n().finance_faqSavings6Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSavings7, context.l10n().finance_faqSavings7Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSavings8, context.l10n().finance_faqSavings8Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSavings9, context.l10n().finance_faqSavings9Answer),
        ];
        break;
      case MSXJCFinanceCategoryType.STAKING:
        _listData = [
          MSXFinanceFAQItem.init(context.l10n().finance_launchpool_faqs1, context.l10n().finance_launchpool_faqs1Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqStaking2, context.l10n().finance_faqStaking2Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqStaking3, context.l10n().finance_faqStaking3Answer),
        ];
        break;
      case MSXJCFinanceCategoryType.HASH_RATE:
        _listData = [
          MSXFinanceFAQItem.init(context.l10n().finance_faqCloudMining1, context.l10n().finance_faqCloudMining1Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqCloudMining2, context.l10n().finance_faqCloudMining2Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqCloudMining3, context.l10n().finance_faqCloudMining3Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqCloudMining4, context.l10n().finance_faqCloudMining4Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqCloudMining5, context.l10n().finance_faqCloudMining5Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqCloudMining6, context.l10n().finance_faqCloudMining6Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqCloudMining7, context.l10n().finance_faqCloudMining7Answer),
        ];
        break;
      case MSXJCFinanceCategoryType.COMBO:
        _listData = [
          MSXFinanceFAQItem.init(context.l10n().finance_faqSharkFin1, context.l10n().finance_faqSharkFin1Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSharkFin2, context.l10n().finance_faqSharkFin2Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSharkFin3, context.l10n().finance_faqSharkFin3Answer),
          MSXFinanceFAQItem.init(
              context.l10n().finance_faqSharkFin4_reinvest, context.l10n().finance_faqSharkFin4Answer_reinvest),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSharkFin4, context.l10n().finance_faqSharkFin4Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSharkFin5, context.l10n().finance_faqSharkFin5Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSharkFin6, context.l10n().finance_faqSharkFin6Answer),
          MSXFinanceFAQItem.init(context.l10n().finance_faqSharkFin7, context.l10n().finance_faqSharkFin7Answer),
        ];
        break;
      default:
        _listData = [];
    }
  }

  @override
  Widget build(BuildContext context) {
    _initData();
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: _listData.length,
      //列表项构造器
      itemBuilder: (BuildContext context, int index) {
        final m = _listData[index];
        return MSXFinanceFAQItemWidget(
          index: index,
          title: m.title,
          detail: m.detail,
        );
      },
    );
  }
}
