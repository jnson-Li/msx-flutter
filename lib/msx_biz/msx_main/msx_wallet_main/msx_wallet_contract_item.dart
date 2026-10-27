import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_image.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dashed_underline_painter.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_contract_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_contract_model.dart';

class MSXWalletContractItemWidget extends StatefulWidget {
  const MSXWalletContractItemWidget(
      {super.key,
      required this.futuresLogo,
      required this.futuresName,
      required this.sort,
      required this.accountEquityAmount,
      required this.freeMarginAmount,
      required this.bonus,
      required this.coupon,
      required this.isShowAsset,
      required this.type,
      this.copyTradeAmount});

  @override
  State<MSXWalletContractItemWidget> createState() => MSXWalletContractItemWidgetState();

  //名称
  final String futuresName;

  //logo
  final String futuresLogo;

  //币种权重
  final int sort;

  //保证金余额
  final String accountEquityAmount;

  // 跟单子账户余额
  final String? copyTradeAmount;

  //体验金
  final String bonus;

  //可用保证金
  final String freeMarginAmount;

  //抵扣金
  final String coupon;

  // 合约类型
  final String type;

  final bool isShowAsset;

  factory MSXWalletContractItemWidget.createCoinItem(
      MSXWalletContractCoinModel model, bool showAsset, String contractType,
      {Key? key}) {
    final precision = model.precision ?? 8;
    return MSXWalletContractItemWidget(
      key: key,
      futuresLogo: model.futuresLogo ?? "",
      futuresName: model.futuresName ?? "Btc",
      sort: model.sort ?? 1,
      accountEquityAmount: (model.totalAmount ?? "0")
              .toDecimalString(minDigits: precision, scale: precision, mode: MSXRoundingMode.floor) ??
          getZeroAssetText(),
      freeMarginAmount: (model.amount ?? "0")
              .toDecimalString(minDigits: precision, scale: precision, mode: MSXRoundingMode.floor) ??
          getZeroAssetText(),
      bonus: (model.bonus ?? "0")
              .toDecimalString(minDigits: precision, scale: precision, mode: MSXRoundingMode.floor) ??
          getZeroAssetText(),
      coupon: (model.coupon ?? "0")
              .toDecimalString(minDigits: precision, scale: precision, mode: MSXRoundingMode.floor) ??
          getZeroAssetText(),
      isShowAsset: showAsset,
      copyTradeAmount: (model.copyTradingBalance ?? "0")
              .toDecimalString(minDigits: precision, scale: precision, mode: MSXRoundingMode.floor) ??
          getZeroAssetText(),
      type: contractType,
    );
  }
}

class MSXWalletContractItemWidgetState extends State<MSXWalletContractItemWidget> {
  MSXWalletContractItemWidgetState();

  final GlobalKey _key1 = GlobalKey();
  final GlobalKey _key2 = GlobalKey();
  final GlobalKey _key3 = GlobalKey();
  final GlobalKey _key4 = GlobalKey();
  final GlobalKey _key5 = GlobalKey();
  final GlobalKey _key6 = GlobalKey();
  double? _width1 = 0.0;
  double? _width2 = 0.0;
  double? _width3 = 0.0;
  double? _width4 = 0.0;
  double? _width5 = 0.0;
  double? _width6 = 0.0;
  final MSXWalletContractController _mController = Get.find<MSXWalletContractController>();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _getWidth();
    });
  }

  void showDiaLog(String contentText) {
    showCommonTipsBottomSheetDialog(
      context,
      title: context.l10n().hint,
      content: contentText,
      useInverseButtonStyle: true,
    );
  }

  void _getWidth() {
    setState(() {
      _width1 = _key1.currentContext?.size?.width;
      _width2 = _key2.currentContext?.size?.width;
      _width3 = _key3.currentContext?.size?.width;
      _width4 = _key4.currentContext?.size?.width;
      _width5 = _key5.currentContext?.size?.width;
      _width6 = _key6.currentContext?.size?.width;
    });
  }

  //虚线下划线文案提示
  Widget _underLineText(
      {required String content,
      required String title,
      required GlobalKey key,
      required double? width}) {
    return InkWell(
        onTap: () {
          showDiaLog(content);
        },
        child: Stack(
          children: [
            Text(
              title,
              style: content.isNotEmpty
                  ? context.cvColors().textThird.s12W400
                  : context.font12().copyWith(fontWeight: FontWeight.w500),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: -1,
              child: CustomPaint(
                painter: MSXDashedUnderlinePainter(
                  color: context.cvColors().textThird,
                  strokeWidth: 2,
                  dashWidth: 3,
                  dashSpace: 2,
                ),
                size: const Size(double.infinity, 1),
              ),
            )
          ],
        ));
  }

  @override
  Widget build(BuildContext context) {
    final primaryTextStyle = context.cvColors().textFirst.s14W400;
    final tertiaryTextStyle = context.cvColors().textThird.s12W400;

    List<Widget> amountTwoWidgets = [
      Obx(() => Text(
          _mController.balanceModel.value.isShowAsset.value == true
              ? widget.accountEquityAmount
              : getHideAssetText(),
          style: primaryTextStyle,
          textAlign: TextAlign.start))
    ];
    if (widget.freeMarginAmount.isNotNullOrBlank) {
      amountTwoWidgets.addAll([
        const SizedBox(height: 5),
        Obx(() => Text(
            _mController.balanceModel.value.isShowAsset.value == true
                ? widget.freeMarginAmount
                : getHideAssetText(),
            style: primaryTextStyle,
            textAlign: TextAlign.start))
      ]);
    }

    List<Widget> amountThreeWidgets = [
      Obx(() => Text(
          _mController.balanceModel.value.isShowAsset.value == true
              ? widget.coupon
              : getHideAssetText(),
          style: primaryTextStyle,
          textAlign: TextAlign.start)),
    ];
    amountThreeWidgets.addAll([
      const SizedBox(height: 5),
      Column(
        children: [
          Obx(() => Text(
              _mController.balanceModel.value.isShowAsset.value == true
                  ? widget.bonus
                  : getHideAssetText(),
              style: primaryTextStyle,
              textAlign: TextAlign.start)),
        ],
      ),
    ]);

    List<Widget> fourthWidgets = [
      Obx(() => Text(
          _mController.balanceModel.value.isShowAsset.value
              ? widget.copyTradeAmount ?? ''
              : getHideAssetText(),
          style: primaryTextStyle,
          textAlign: TextAlign.start))
    ];

    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          SizedBox(
            width: MSXUIConstants.px_28,
            height: MSXUIConstants.px_28,
            child: MSXJCNetWorkImage(
              widget.futuresLogo,
              isCircle: true,
              fit: BoxFit.fill,
              placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
            ),
          ),
          const SizedBox(width: MSXUIConstants.px_12),
          Text(widget.futuresName.toUpperCase(),
              style: context.cvColors().textFirst.s16W500, textAlign: TextAlign.start),
        ],
      ),
      const SizedBox(height: MSXUIConstants.px_14),
      [
        _underLineText(
            title: context.l10n().flutter_wallets_margin_balance,
            content: context.l10n().flutter_wallets_margin_balance_remind,
            key: _key3,
            width: _width3),
        _underLineText(
            title: context.l10n().flutter_wallets_futures_net_balance,
            content: context.l10n().flutter_wallets_futures_net_balance_remind,
            key: _key4,
            width: _width4)
      ].intoRow(mainAxisAlignment: MainAxisAlignment.spaceBetween),
      const SizedBox(height: MSXUIConstants.px_2),
      amountTwoWidgets.intoRow(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
      ),
      const SizedBox(height: MSXUIConstants.px_12),

      const SizedBox(height: MSXUIConstants.px_12),
      [
        MSXCommonUnderLineText(
            text: context.l10n().flutter_wallet_deductions,
            textStyle: tertiaryTextStyle,
            alertContent: context.l10n().futures_coupom_tips,
            useInverseButtonStyle: true),
        _underLineText(
            title: context.l10n().futures_contract_bill,
            content: context.l10n().trial_bonus_illustrate,
            key: _key5,
            width: _width5)
      ].intoRow(mainAxisAlignment: MainAxisAlignment.spaceBetween),
      const SizedBox(height: MSXUIConstants.px_2),
      amountThreeWidgets.intoRow(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
      ),
      // const SizedBox(height: MSXUIConstants.px_12),
      // [Text(context.l10n().copy_trade_balance, style: tertiaryTextStyle)]
      //     .intoRow(mainAxisAlignment: MainAxisAlignment.spaceBetween),
      // fourthWidgets.intoRow(
      //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
      // ),
    ]
        .intoColumn(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start)
        .intoPadding(
          padding: const EdgeInsets.only(
              left: MSXUIConstants.commonPageMarginPro, right: MSXUIConstants.commonPageMarginPro),
        );
  }
}

class MSXWalletContractItemShimmerWidget extends StatelessWidget {
  const MSXWalletContractItemShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return [
      [
        Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: context.cvColors().white,
              borderRadius: const BorderRadius.all(Radius.circular(15.0)),
            )).intoShimmer(context),
        const SizedBox(width: 6),
        Container(width: 80, height: 12, color: context.cvColors().white).intoShimmer(context),
      ].intoRow(mainAxisAlignment: MainAxisAlignment.start),
      const SizedBox(height: 6),
      [
        [
          Container(width: 80, height: 12, color: context.cvColors().white).intoShimmer(context),
          const SizedBox(height: 8),
          Container(width: 120, height: 12, color: context.cvColors().white).intoShimmer(context)
        ].intoColumn(crossAxisAlignment: CrossAxisAlignment.start),
        [
          Container(width: 80, height: 12, color: context.cvColors().white).intoShimmer(context),
          const SizedBox(height: 8),
          Container(width: 120, height: 12, color: context.cvColors().white).intoShimmer(context)
        ].intoColumn(crossAxisAlignment: CrossAxisAlignment.end),
      ].intoRow(mainAxisAlignment: MainAxisAlignment.spaceBetween),
    ].intoColumn(mainAxisAlignment: MainAxisAlignment.spaceBetween).intoContainer(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(
                    width: 1,
                    color: context.cvColors().inputBackground,
                    style: BorderStyle.solid))));
  }
}

class MSXWalletContractHeaderShimmerWidget extends StatelessWidget {
  const MSXWalletContractHeaderShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return [
      Container(width: 130, height: 20, color: context.cvColors().white).intoShimmer(context),
      const SizedBox(height: 10),
      Container(width: 120, height: 20, color: context.cvColors().white).intoShimmer(context),
      const SizedBox(height: 10),
      Container(width: 160, height: 20, color: context.cvColors().white).intoShimmer(context),
      const SizedBox(height: 20),
      [
        Container(width: 60, height: 20, color: context.cvColors().white).intoShimmer(context),
        Container(width: 60, height: 20, color: context.cvColors().white).intoShimmer(context),
        Container(width: 60, height: 20, color: context.cvColors().white).intoShimmer(context),
      ].intoRow(mainAxisAlignment: MainAxisAlignment.spaceBetween),
    ]
        .intoColumn(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start)
        .intoContainer(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                border: Border(
                    bottom: BorderSide(
                        width: 1,
                        color: context.cvColors().inputBackground,
                        style: BorderStyle.solid))));
  }
}
