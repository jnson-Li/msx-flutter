import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 资金历史划转记录 item：币种+时间、数量、方向三行展示。
class MSXSpotFundsHistoryTransferViewWidget extends StatelessWidget {
  const MSXSpotFundsHistoryTransferViewWidget({
    super.key,
    required this.coinName,
    required this.time,
    required this.amount,
    required this.direction,
  });

  final String coinName;
  final String time;
  final String amount;
  final String direction;

  @override
  Widget build(BuildContext context) {
    // 划转记录区域：第一行币种与时间，随后两行分别展示数量和账户方向。
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: MSXUIConstants.commonPageMargin,
            top: MSXUIConstants.px_14,
            right: MSXUIConstants.commonPageMargin,
            bottom: MSXUIConstants.px_14,
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      coinName.toUpperCase(),
                      style: context.cvColors().textFirst.s16W500,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    time,
                    style: context.font12().copyWith(
                          fontWeight: MSXFontWeightXT.medium,
                          color: context.cvColors().textSecond,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _labelValueRow(
                context,
                label: context.l10n().count,
                value: amount,
              ),
              const SizedBox(height: 10),
              _labelValueRow(
                context,
                label: context.l10n().jc_direction,
                value: direction,
              ),
            ],
          ),
        ),
        MSXCommonDividerLine(
          color: context.cvColors().divideSecondLine,
        ),
      ],
    );
  }

  /// 数量/方向键值行：左侧次要文案，右侧主色数值或账户路径。
  Widget _labelValueRow(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.font14().copyWith(
                color: context.cvColors().textInverseTertiary,
              ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.font14().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ),
      ],
    );
  }
}
