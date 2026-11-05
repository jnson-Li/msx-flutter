import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_small_assets_exchange_history_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_exchange_model.dart';

/// 小币种兑换ju历史记录
class MSXWalletSmallAssetsExchangeHistoryPage extends StatefulWidget {
  const MSXWalletSmallAssetsExchangeHistoryPage({super.key});

  @override
  State<MSXWalletSmallAssetsExchangeHistoryPage> createState() =>
      MSXWalletSmallAssetsExchangeHistoryPageState();
}

class MSXWalletSmallAssetsExchangeHistoryPageState
    extends State<MSXWalletSmallAssetsExchangeHistoryPage> {
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);
  late MSXWalletSmallAssetsExchangeHistoryController _controller;

  @override
  void initState() {
    _controller = Get.put(MSXWalletSmallAssetsExchangeHistoryController());
    _controller.getSmallAssetExchangeList(isRefresh: true, showLoading: true);
    super.initState();
  }

  @override
  void dispose() {
    Get.delete<MSXWalletSmallAssetsExchangeHistoryController>();
    _refreshController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().exchange_record,
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    return GetBuilder(
      init: _controller,
      builder: (controller) => SmartRefresher(
        controller: _refreshController,
        onRefresh: () async {
          await _controller.getSmallAssetExchangeList(isRefresh: true);
          _refreshController.refreshCompleted();
          if (controller.smallAssetExchangeList.length % controller.pageSize ==
              0) {
            _refreshController.resetNoData();
          } else {
            _refreshController.loadNoData();
          }
        },
        onLoading: () async {
          await _controller.getSmallAssetExchangeList();
          _refreshController.loadComplete();
          if (controller.smallAssetExchangeList.length % controller.pageSize ==
              0) {
            _refreshController.resetNoData();
          } else {
            _refreshController.loadNoData();
          }
        },
        enablePullUp: true,
        enablePullDown: true,
        child: _controller.smallAssetExchangeList.isEmpty
            ? const MSXEmptyDataWidget()
            : ListView.builder(
                itemCount: _controller.smallAssetExchangeList.length,
                itemBuilder: (context, index) {
                  return _buildRecordItem(
                      context, _controller.smallAssetExchangeList[index]);
                },
              ),
      ),
    );
  }

  /// 构建记录项
  Widget _buildRecordItem(
      BuildContext context, MSXSmallAssetExchangeRecord record) {
    return Padding(
      padding: const EdgeInsets.all(MSXUIConstants.px_16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 币种
          Text(
            record.currency,
            style: context.cvColors().textFirst.s16W500,
          ),

          const SizedBox(height: MSXUIConstants.px_12),

          // 兑换数量
          _buildInfoRow(
            context,
            context.l10n().exchange_quantity,
            record.amount.toDecimalString(minDigits: 2) ?? '',
          ),

          const SizedBox(height: MSXUIConstants.px_12),

          // 获得JU
          _buildInfoRow(
            context,
            '${context.l10n().obtain}${record.swapCurrency}',
            record.swapAmount.toDecimalString(minDigits: 2) ?? '',
          ),

          const SizedBox(height: MSXUIConstants.px_12),

          // 手续费JU
          _buildInfoRow(
            context,
            "${context.l10n().fee}${record.swapCurrency}",
            record.fee.toDecimalString(minDigits: 2) ?? '',
          ),

          const SizedBox(height: MSXUIConstants.px_12),

          // 时间
          _buildInfoRow(
            context,
            context.l10n().time,
            _formatDateTime(record.createTime),
          ),
        ],
      ),
    );
  }

  /// 构建信息行
  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.cvColors().textSecond.s14W400,
        ),
        Text(
          value,
          style: context.cvColors().textFirst.s14W500,
        ),
      ],
    );
  }

  String _formatDateTime(int longTime) {
    return DateFormat('yyyy-MM-dd HH:mm:ss')
        .format(DateTime.fromMillisecondsSinceEpoch(longTime));
  }
}
