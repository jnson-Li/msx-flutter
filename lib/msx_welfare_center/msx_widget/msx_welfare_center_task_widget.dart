import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWelfareCenterTaskWidget extends StatelessWidget {
  final VoidCallback? taskAction;

  const MSXWelfareCenterTaskWidget({super.key, this.taskAction});

  @override
  Widget build(BuildContext context) {
    return _buildWidget(context);
  }

  Widget _buildWidget(BuildContext context) {
    Widget flexBorder = const MSX_FlexBorder();

    Widget flexStarRow = const MSX_FlexStarRow();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(26, 21, 26, 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            width: 1,
            color: context.cvColors().blackWhiteA8,
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 85,
              decoration: BoxDecoration(
                image: DecorationImage(
                  centerSlice: const Rect.fromLTWH(20, 0, 250, 85),
                  image: AssetImage(
                    context.asset(
                      MsximageAsset.assetWebpMsxWelfareTaskAvailable,
                      noDark: true,
                    ),
                  ),
                ),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        flexStarRow,
                        const SizedBox(width: 10),
                        Text(
                          '超级体验金',
                          style: context.h6().copyWith(
                                color: context.cvColors().textBlack,
                                fontWeight: MSXFontWeightXT.medium,
                              ),
                        ),
                        const SizedBox(width: 10),
                        flexStarRow
                      ],
                    ),
                    Text(
                      '10 USDT',
                      style: TextStyle(
                        fontSize: 24,
                        color: context.cvColors().textBlack,
                        fontWeight: MSXFontWeightXT.medium,
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        flexBorder,
                        const SizedBox(width: 10),
                        Text(
                          '任务截止日期: 2023-5-31',
                          style: context.h6().copyWith(
                                color: context.cvColors().textBlack,
                                fontWeight: MSXFontWeightXT.medium,
                              ),
                        ),
                        const SizedBox(width: 10),
                        flexBorder
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 23),
            Text('合约交易奖励体验金', style: context.h2()),
            const SizedBox(height: 8),
            Text(
              '合约累计交易量超过100000USDT，赠送10USDT,合约累计交易量超过100000USDT，赠送10USDT',
              style: context.h4().copyWith(
                    color: context.cvColors().textSecond,
                  ),
            ),
            const SizedBox(height: 23),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 6,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: LinearProgressIndicator(
                          value: 0.5,
                          backgroundColor: context.cvColors().blackWhiteA8,
                          color: context.cvColors().main,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '0/100000',
                        style: context
                            .h6()
                            .copyWith(color: context.cvColors().blackWhiteA20),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 40),
                InkWell(
                  onTap: taskAction,
                  child: Container(
                    height: 24,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: context.cvColors().main,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: Text(
                      '去做任务',
                      style: context.h4().copyWith(
                          color: context.cvColors().textBlack,
                          fontWeight: MSXFontWeightXT.medium),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class MSX_FlexBorder extends StatelessWidget {
  const MSX_FlexBorder();

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
                width: 1,
                color: context.cvColors().blackA20,
                style: BorderStyle.solid),
          ),
        ),
      ),
    );
  }
}

class MSX_FlexStarRow extends StatelessWidget {
  const MSX_FlexStarRow();

  @override
  Widget build(BuildContext context) {
    Widget flexBorder = const MSX_FlexBorder();
    return Flexible(
      child: Row(
        children: [
          flexBorder,
          const SizedBox(width: 5),
          Image.asset(
            context.asset(MsximageAsset.assetWebpMsxWelfareStar, noDark: true),
            width: 10,
            height: 10,
          ),
          const SizedBox(width: 5),
          flexBorder
        ],
      ),
    );
  }
}
