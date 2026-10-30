import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_auth_transactions_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_transaction_records_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_cashback_records_widget.dart';

import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_tabs_indicator.dart';

class MSXXCardTabsWidget extends StatelessWidget {
  const MSXXCardTabsWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Get.isDarkMode
                ? const Color(0xFF2B2E33)
                : const Color(0xFFEBEDF1),
            width: 1.0,
          ),
        ),
      ),
      child: TabBar(
        padding: const EdgeInsets.symmetric(horizontal: 8.0),
        isScrollable: true,
        labelPadding: const EdgeInsets.symmetric(horizontal: 8.0),
        indicator: FixedUnderlineTabIndicator(
          width: 16.0,
          height: 3.0,
          color: context.cvColors().textFirst, // match text color
        ),
        labelColor: context.cvColors().textFirst,
        unselectedLabelColor: context.cvColors().textSecond,
        labelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        unselectedLabelStyle:
            const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        dividerColor: Colors.transparent,
        tabAlignment: TabAlignment.start,
        tabs: [
          Tab(text: context.l10n().xcard_auth_transactions),
          Tab(text: context.l10n().xcard_transaction_records),
          Tab(text: context.l10n().xcard_card_cashback),
        ],
      ),
    );
  }
}

class MSXXCardTabsViewWidget extends StatelessWidget {
  const MSXXCardTabsViewWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return TabBarView(
      children: [
        _buildAuthTransactionsContent(context),
        _buildTransactionRecordsContent(context),
        _buildCardCashbackContent(context),
      ],
    );
  }

  Widget _buildAuthTransactionsContent(BuildContext context) {
    return Obx(() {
      final controller = Get.find<MSXXcardController>();
      if (controller.cardList.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: MSXEmpty(title: context.l10n().no_data),
        );
      }
      final activeCard = controller.cardList[controller.activeCardIndex.value];
      final cardNo = activeCard['card_no']?.toString();
      if (cardNo == null || cardNo.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: MSXEmpty(title: context.l10n().no_data),
        );
      }
      return MSXXCardAuthTransactionsWidget(
        key: ValueKey('auth_transactions_$cardNo'),
        cardNo: cardNo,
      );
    });
  }

  Widget _buildTransactionRecordsContent(BuildContext context) {
    return Obx(() {
      final controller = Get.find<MSXXcardController>();
      if (controller.cardList.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: MSXEmpty(title: context.l10n().no_data),
        );
      }
      final activeCard = controller.cardList[controller.activeCardIndex.value];
      final cardNo = activeCard['card_no']?.toString();
      if (cardNo == null || cardNo.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: MSXEmpty(title: context.l10n().no_data),
        );
      }
      return MSXXCardTransactionRecordsWidget(
        key: ValueKey('transaction_records_$cardNo'),
        cardNo: cardNo,
      );
    });
  }

  Widget _buildCardCashbackContent(BuildContext context) {
    return Obx(() {
      final controller = Get.find<MSXXcardController>();
      if (controller.cardList.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: MSXEmpty(title: context.l10n().no_data),
        );
      }
      final activeCard = controller.cardList[controller.activeCardIndex.value];
      final cardNo = activeCard['card_no']?.toString();
      if (cardNo == null || cardNo.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: MSXEmpty(title: context.l10n().no_data),
        );
      }
      return MSXXCardCashbackRecordsWidget(
        key: ValueKey('cashback_records_$cardNo'),
        cardNo: cardNo,
      );
    });
  }
}
