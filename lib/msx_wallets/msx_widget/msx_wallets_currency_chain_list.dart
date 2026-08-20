import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_common_tip_widget.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_wallets/msx_wallets_const.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_tag.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';

import 'package:msx/msx_web3_wallet/msx_widget/msx_security_center/msx_softnote_textfield_widget.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:msx/generated/jc_assets.dart';

typedef ShowCurrencyChainListCallBack = Function(
    MSXWalletsChainInfoModel model, MSXWalletsWithdrawFee? fee);

enum MSXShowChainType { recharge, withdraw, rechargeFast, withdrawAddress }

Future showCurrencyChainList(
    BuildContext context,
    List<MSXWalletsChainInfoModel> list,
    MSXShowChainType type,
    MSXWalletsChainInfoModel? current,
    ShowCurrencyChainListCallBack callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXShowCurrencyChainListDialog(
            list: list, current: current, type: type, callBack: callBack);
      });
}

// ignore: must_be_immutable
class MSXShowCurrencyChainListDialog extends StatefulWidget {
  List<MSXWalletsChainInfoModel> list;
  MSXWalletsChainInfoModel? current;
  ShowCurrencyChainListCallBack callBack;
  MSXShowChainType type;

  MSXShowCurrencyChainListDialog(
      {super.key,
      required this.list,
      required this.current,
      required this.type,
      required this.callBack});

  @override
  State<StatefulWidget> createState() {
    return MSX_ShowCurrencyChainList();
  }
}

class MSX_ShowCurrencyChainList extends State<MSXShowCurrencyChainListDialog> {
  List<MSXWalletsWithdrawFee> feeList = [];
  final _controller = TextEditingController();

  List<MSXWalletsChainInfoModel> chainList = [];

  @override
  void initState() {
    super.initState();
    chainList = widget.list;
    if (widget.type == MSXShowChainType.withdraw ||
        widget.type == MSXShowChainType.withdrawAddress) {
      String currencyId = chainList.first.currencyId?.toString() ?? '';

      MSXWithdrawRepository().getWithdrawFree(currencyId).then((value) => {
            setState(() {
              feeList = value;
              getFeeConvert();
            })
          });
    }
  }

  /// 手续费折合价计算
  getFeeConvert() async {

    for (var fee in feeList) {
      String? feeConvert = MSXAssistPriceRepository().calculateConvertPriceSting(
          coin: fee.feeCurrency ?? ' ',
          amount: fee.fee ?? '0',
          fiat: MSXConvertRepository().currency);

      feeConvert = feeConvert?.removeGroupingSeparator() ?? '0';
      double dFeeConvert = double.tryParse(feeConvert) ?? 0;
      if (dFeeConvert < 1) {
        fee.feeConvert = MSXAssistPriceRepository().calculateConvertPriceSting(
            coin: fee.feeCurrency ?? ' ',
            amount: fee.fee ?? '0',
            fiat: MSXConvertRepository().currency);
      } else {
        int decimal = getLegalTenderDecimal(MSXConvertRepository().currency);
        feeConvert = feeConvert.toDecimalString(
                scale: decimal, mode: MSXRoundingMode.round) ??
            '0';
        fee.feeConvert = feeConvert;
      }
      fee.feeConvertUnit = MSXConvertRepository().getLegalTenderUnit();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    double height = chainList.length * 56 + 200;
    if (widget.type == MSXShowChainType.withdraw ||
        widget.type == MSXShowChainType.withdrawAddress) {
      height = chainList.length * 126 + 200;
    }
    if (MediaQuery.of(context).size.height * 0.5 <= height) {
      height = MediaQuery.of(context).size.height * 0.7;
    }
    return Container(
      height: height,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: context.cvColors().bgFirst),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MSXCommonDialogHeaderWidget(),
            SizedBox(height: 16),
            Container(
              alignment: Alignment.centerLeft,
              width: double.infinity,
              child: Text(
                context.l10n().wallet_network_china_select_china,
                style: context.font18().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXUIConstants.fontWeight500),
              ),
            ),
            const SizedBox(height: 20),
            Visibility(
                visible: widget.type == MSXShowChainType.withdrawAddress,
                child: getWithdrawSearch()),
            getSubTitle(),
            const SizedBox(
              height: 10,
            ),
            getChainList()
          ],
        ),
      ),
    );
  }

  Widget getSubTitle() {
    var text = "";
    switch (widget.type) {
      case MSXShowChainType.recharge:
        text =  context.l10n().wallet_network_china_tips;
        break;
      case MSXShowChainType.rechargeFast:
        text =  context.l10n().wallet_network_china_tips;
        break;
      case MSXShowChainType.withdrawAddress:
        text =  context.l10n().choose_china_remind;
        break;
      case MSXShowChainType.withdraw:
        text =  context.l10n().wallet_withdraw_network_china_tips;
        break;
    }
    return MSXCommonTipWidget(tip: text);
  }

  Widget getChainList() {
    return Expanded(
        child: ListView(
      children: chainList.map((e) => _buildItem(e)).toList(),
    ));
  }

  Widget _buildWithdrawItem(MSXWalletsChainInfoModel model) {
    double alpha = 1.0;

    if (widget.type == MSXShowChainType.withdraw ||
        widget.type == MSXShowChainType.withdrawAddress) {
      if (!model.canMatch) {
        alpha = 0.5;
      }
    }

    String chain = model.chain ?? '';
    String protocol = model.protocol ?? '';
    if (protocol.isNotEmpty) {
      chain = "$chain($protocol)";
    }
    final list = feeList.filter(
      (element) {
        return element.chain?.toLowerCase() == model.chain?.toLowerCase();
      },
    ).toList();

    String feeS = '';
    if (list.isNotEmpty) {
      String fee = list.first.fee ?? '';
      String c = (list.first.feeCurrency ?? '').toUpperCase();

      String unit = list.first.feeConvertUnit ?? '';
      String unitConvert = list.first.feeConvert ?? '';

      feeS = '$fee $c (≈$unit$unitConvert)';
    }
    String withdrawMinAmount = model.withdrawMinAmount ?? '';
    withdrawMinAmount =
        withdrawMinAmount + (model.currency?.toUpperCase() ?? '');

    bool isSelect = widget.current?.chainId == model.chainId;

    return InkWell(
      onTap: () {
        if (alpha > 0.5 &&
            (widget.type == MSXShowChainType.withdraw ||
                widget.type == MSXShowChainType.withdrawAddress)) {
          context.pop();
          widget.callBack(model, list.isEmpty ? null : list.first);
        }
      },
      child: Opacity(
        opacity: alpha,
        child: Container(
          width: double.infinity,
          // height: 126,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: isSelect
                  ? Border.all(color: context.cvColors().main, width: 1)
                  : Border.all(
                      color: context.cvColors().divideSecondLine, width: 1)),
          margin: const EdgeInsets.only(top: 8, bottom: 8),
          padding:
              const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    chain,
                    style: context
                        .font16()
                        .copyWith(fontWeight: MSXFontWeightXT.medium),
                  ),
                  suspendWithdrawWidget(model)
                ],
              ),
              const SizedBox(
                height: 6,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().fee,
                    style: context.h8().copyWith(
                        color: context.cvColors().textSecond),
                  ),
                  Text(
                    feeS,
                    style: context.h8().copyWith(
                        color: context.cvColors().textSecond),
                  ),
                ],
              ),
              const SizedBox(
                height: 4,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().wallets_min_amount,
                    style: context.h8().copyWith(
                        color: context.cvColors().textSecond),
                  ),
                  Text(
                    withdrawMinAmount,
                    style: context.h8().copyWith(
                        color: context.cvColors().textSecond),
                  ),
                ],
              ),
              if (model.expectCostTime != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.l10n().wallets_withdraw_arrive_time,
                        style: context.h8().copyWith(
                            fontWeight: MSXFontWeightXT.regular,
                            color: context.cvColors().textDisable),
                      ),
                      Text(
                        '${model.expectCostTime?.toString() ?? '0'} ${context.l10n().futures_mins}',
                        style: context.h8().copyWith(
                            fontWeight: MSXFontWeightXT.medium,
                            color: context.cvColors().textFirst),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItem(MSXWalletsChainInfoModel model) {
    double alpha = 1.0;
    if (widget.type == MSXShowChainType.withdraw) {
      return _buildWithdrawItem(model);
    } else if (widget.type == MSXShowChainType.rechargeFast) {
      if (!model.canDeposit()) {
        alpha = 0.7;
      }
    } else if (widget.type == MSXShowChainType.withdrawAddress) {
      return _buildWithdrawAddressItem(model);
    }

    return InkWell(
      onTap: () {
        if (widget.type == MSXShowChainType.rechargeFast && !model.canDeposit()) {
          return;
        } else {
          context.pop();
          widget.callBack(model, null);
        }
      },
      child: Opacity(
        opacity: alpha,
        child: Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: context.cvColors().divideSecondLine, width: 1)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          margin: EdgeInsets.only(bottom: 12),
          child: Row(
            mainAxisAlignment: getAlignment(model),
            children: [
              getContent(model),
              suspendWidget(model),
            ],
          ),
        ),
      ),
    );
  }

  MainAxisAlignment getAlignment(MSXWalletsChainInfoModel model) {
    switch (widget.type) {
      case MSXShowChainType.recharge:
        if (model.canDeposit()) {
          return MainAxisAlignment.start;
        }
        return MainAxisAlignment.spaceBetween;
      case MSXShowChainType.withdraw:
        if (model.canWithdraw()) {
          return MainAxisAlignment.start;
        }
        return MainAxisAlignment.spaceBetween;
      case MSXShowChainType.withdrawAddress:
        if (model.canDeposit()) {
          return MainAxisAlignment.start;
        }
        return MainAxisAlignment.spaceBetween;
      case MSXShowChainType.rechargeFast:
        if (model.canDeposit()) {
          return MainAxisAlignment.start;
        }
        return MainAxisAlignment.spaceBetween;
    }
  }

  Widget suspendWithdrawWidget(MSXWalletsChainInfoModel model) {
    bool can = model.canWithdraw();

    if (can) {
      return const SizedBox();
    } else {
      return MSXWalletsTag(
        bgColor: context.cvColors().mainA10,
        textColor: context.cvColors().main,
        text: context.l10n().wallet_pause,
      );
    }
  }

  Widget suspendWidget(MSXWalletsChainInfoModel model) {
    bool can = false;
    switch (widget.type) {
      case MSXShowChainType.recharge:
        {
          can = model.canDeposit();
          break;
        }

      case MSXShowChainType.withdraw:
        {
          can = model.canWithdraw();
          break;
        }

      case MSXShowChainType.rechargeFast:
        {
          can = model.canDeposit();
          break;
        }
      case MSXShowChainType.withdrawAddress:
        {
          can = model.canDeposit();
          break;
        }
    }
    if (can) {
      return const SizedBox();
    } else {
      return Container(
        decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.circular(2)),
            color: context.cvColors().redA10),
        padding: const EdgeInsets.only(left: 8, right: 8, top: 3, bottom: 3),
        child: Text(
          context.l10n().wallet_network_china_suspended,
          style: context.h5().copyWith(color: context.cvColors().textError),
        ),
      );
    }
  }

  Widget getContent(MSXWalletsChainInfoModel model) {
    switch (widget.type) {
      case MSXShowChainType.recharge:
        String protolDesc = model.protocol ?? '';
        String chain = model.chain ?? '';
        if (protolDesc.isNotEmpty) {
          chain = "$chain($protolDesc)";
        }
        return Text(
          chain,
          style: context.h2().copyWith(fontWeight: FontWeight.w500),
        );
      case MSXShowChainType.rechargeFast:
        String protolDesc = model.protocol ?? '';
        String chain = model.chain ?? '';
        if (protolDesc.isNotEmpty) {
          chain = "$chain($protolDesc)";
        }
        return Text(
          chain,
          style: context.h2(),
        );
      case MSXShowChainType.withdrawAddress:
        final list = feeList.filter(
          (element) {
            return element.chain?.toLowerCase() == model.chain?.toLowerCase();
          },
        ).toList();

        String feeS = '';
        if (list.isNotEmpty) {
          String fee = list.first.fee ?? '';
          String c = (list.first.currency ?? '').toUpperCase();

          String unit = list.first.feeConvertUnit ?? '';
          String unitConvert = list.first.feeConvert ?? '';

          feeS =
              '${context.l10n().wallet_withdraw_fee_amount_only} $fee $c ≈ $unit $unitConvert';
        }

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              model.chain ?? '',
              style: context.h2().copyWith(fontWeight: FontWeight.w500),
            ),
            const SizedBox(
              height: 4,
            ),
            Text(
              feeS,
              style: context.h4(),
            )
          ],
        );

      case MSXShowChainType.withdraw:
        final list = feeList.filter(
          (element) {
            return element.chain?.toLowerCase() == model.chain?.toLowerCase();
          },
        ).toList();

        String feeS = '';
        if (list.isNotEmpty) {
          String fee = list.first.fee ?? '';
          String c = (list.first.currency ?? '').toUpperCase();

          String unit = list.first.feeConvertUnit ?? '';
          String unitConvert = list.first.feeConvert ?? '';

          feeS =
              '${context.l10n().wallet_withdraw_fee_amount_only} $fee $c ≈ $unit $unitConvert';
        }

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              model.chain ?? '',
              style: context.h2().copyWith(fontWeight: FontWeight.w500),
            ),
            const SizedBox(
              height: 4,
            ),
            Text(
              feeS,
              style: context.h4(),
            )
          ],
        );
    }
  }

  Widget getWithdrawSearch() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: MSXTextFieldWidget(
        height: 40,
        enableClear: true,
        controller: _controller,
        hintText: context.l10n().jc_search,
        textInputAction: TextInputAction.search,
        prefixIcon: Container(
          margin: const EdgeInsets.only(right: 8),
          child: SvgPicture.asset(
            context.assetNoDark(MsximageAsset.assetSvgMsxIconsIconSearch),
            width: 16,
            height: 16,
            colorFilter: ColorFilter.mode(
              context.cvColors().textThird,
              BlendMode.srcATop,
            ),
          ),
        ),
        onChanged: (text) {
          if (widget.type == MSXShowChainType.withdrawAddress) {
            if (text.isEmpty) {
              setState(() {
                chainList = widget.list;
              });
            } else {
              var list = widget.list
                  .filter((element) =>
                      element.chain
                          ?.toLowerCase()
                          .contains(text.toLowerCase()) ==
                      true)
                  .toList();
              setState(() {
                chainList = list;
              });
            }
          }
        },
      ),
    );
  }

  Widget _buildWithdrawAddressItem(MSXWalletsChainInfoModel model) {
    String chain = model.chain ?? '';
    String protocol = model.protocol ?? '';
    if (protocol.isNotEmpty) {
      chain = "$chain($protocol)";
    }
    return InkWell(
      onTap: () {
        if (model.match == true) {
          context.pop();
          widget.callBack(model, null);
        }
      },
      child: Container(
        height: 50,
        width: double.infinity,
        alignment: Alignment.centerLeft,
        child: Text(
          chain,
          style: context.h2().copyWith(
              color: model.match == true
                  ? context.cvColors().textFirst
                  : context.cvColors().textIconCommonQuaternary),
          textAlign: TextAlign.left,
        ),
      ),
    );
  }
}
