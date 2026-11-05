import 'package:msx/msx_common/msx_exact_money.dart';
import 'dart:async';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_tools.dart';
import 'package:msx/msx_pay/msx_widgets/msx_keyboard/msx_cexpay_custom_numeric_keyword.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_pay/msx_event/msx_cexpay_clean_event.dart';
import 'package:msx/msx_pay/msx_savo/msx_widget/msx_cexpay_deposit_input_bg.dart';
import 'package:msx/msx_pay/msx_savo/msx_widget/msx_cexpay_savo_crypto_list_dialog.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_pay_placehold.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_common/msx_cexpay_commons.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_controller/msx_cexpay_remittance_controller.dart';

class MSXJpRemittanceHome extends StatefulWidget {
  const MSXJpRemittanceHome({super.key, this.isTab});
  ///是否是tab
  final bool? isTab;

  @override
  State<MSXJpRemittanceHome> createState() => MSXJpRemittanceHomeState();
}

class MSXJpRemittanceHomeState extends State<MSXJpRemittanceHome> with AutomaticKeepAliveClientMixin{
  final MSXJpRemittanceController _mController = Get.put(MSXJpRemittanceController());
  final FocusNode _focusNodeForCrypto = FocusNode();
  final FocusNode _focusNodeForFiat = FocusNode();
  StreamSubscription? _cleanSub;

  @override
  void initState() {
    super.initState();
    _mController.getDatas(context);
    _cleanSub=eventBus.on<MSXPayCleanEvent>().listen((event) {
      if(event.isClean&&event.type==MSX_PAY_HOME_REMITTANCE){
        _mController.fiatController.clear();
        _mController.requestFiatLimit(true, '0');
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
    _cleanSub?.cancel();
    Get.delete<MSXJpRemittanceController>();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return _buildMainPage(LifecycleWrapper(
      onLifecycleEvent: _onLifecycleEvent,
      child: Obx(
        () => Container(
          color: context.cvColors().bgFirst,
          child: _buildContent(),
        ),
      ),
    ));
  }

  Widget _buildMainPage(Widget child) {
    return widget.isTab == true
        ? child
        : Scaffold(
            appBar: MSXJCAppBar(title: context.l10n().msx_pay_remiitance, actions: [
              InkWell(
                  onTap: () {
                    context.push(
                        '${MSXPayRouterManifest.MSXPayOrderRecordPage}?index=2');
                  },
                  child: SvgPicture.asset(
                    context
                        .assetNoDark(MsximageAsset.assetSvgMsxJupaySavoDepositRecord),
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcIn),
                  ))
            ]),
            body: child,
          );
  }

  Widget _buildContent() {
    if (_mController.isLoading.value) {
      return const MSXThirdPayPlaceHold();
    }
    return SafeArea(
      child: Container(
        width: double.infinity,
        height: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: MSXUIConstants.px_20,),
            Expanded(
                child: SingleChildScrollView(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.commonPageMarginPro),
                    child: MSXPayDepositInputBg(
                      controller: _mController.cryptoController,
                      model: _mController.cryptoSavoModel?.value,
                      showHideIcon: false,
                      isIconUrl: true,
                      focusNode: _focusNodeForCrypto,
                      autofocus: true,
                      onChange: () {
                        showSavoCryptoist(
                            context,
                            REMITTANCE,
                            _mController.crypto.value,
                            _mController.cryptos, (crypto) {
                          _mController.requestChannels(false, crypto);
                        });
                      },
                      onTextChange: (value) {
                        _mController.requestFiatLimit(false, value);
                      },
                      selectAll: (value) {
                        _mController.cryptoController.text = value;
                        _mController.requestFiatLimit(false, value);
                      },
                    ),
                  ),
                  const SizedBox(
                    height: MSXUIConstants.px_32,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.commonPageMarginPro),
                    child: MSXPayDepositInputBg(
                      controller: _mController.fiatController,
                      model: _mController.fiatSavoModel?.value,
                      showHideIcon: true,
                      hintContent: context.l10n().msx_pay_remittance_fiat_hint,
                      focusNode: _focusNodeForFiat,
                      isIconUrl: false,
                      onChange: () {
                        showSavoFiatList(context, REMITTANCE,
                            _mController.fiat.value, _mController.fiats, (fiat) {
                          _mController.requestChannels(true, fiat);
                        });
                      },
                      onTextChange: (value) {
                        _mController.requestFiatLimit(true, value);
                      },
                    ),
                  ),
                  const SizedBox(
                    height: MSXUIConstants.px_32,
                  )
                ],
              ),
            )),
            const SizedBox(
              height: MSXUIConstants.px_8,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.commonPageMarginPro),
              child: Container(
                height: MSXUIConstants.px_64,
                padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: MSXUIConstants.px_16),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(MSXUIConstants.px_12),
                    border: Border.all(
                        color: context.cvColors().borderSubtle,
                        width: MSXUIConstants.px_1)),
                child: _buildPaymentChannel(),
              ),
            ),
            const SizedBox(
              height: MSXUIConstants.px_12,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.commonPageMarginPro),
              child: MSXCommonButton(
                height: MSXUIConstants.px_52,
                enable: _mController.payCanNext.value,
                enableTextColor:context.cvColors().white,
                disableTextColor: context.cvColors().textDisable,
                enableBackgroundColor: context.cvColors().main,
                disableBackgroundColor: context.cvColors().bgDisable,
                context.l10n().msx_pay_next,
                onTap: () {
                  _mController.hanlderOrderLimit(context);
                },
              ),
            ),
            const SizedBox(height: MSXUIConstants.px_12,),
            Container(child: MSXPayCustomNumericKeyword(
              null,
              buttonColor: context.cvColors().bgFirst,
              onKeyPressed: (value) {
                if (_focusNodeForFiat.hasFocus) {
                  String text = getTextFromKeyword(
                      _mController.fiatController.text, value,
                      maxDecimalDigits:
                          _mController.fiatSavoModel?.value?.precision ?? 4);
                  if (_mController.fiatSavoModel?.value?.isShowAvailable ??
                      false) {
                    if ((text.toDoubleOrNull() ?? 0.0) >=
                        ((_mController.fiatSavoModel?.value?.avaiableAmount ??
                                    '0.0')
                                .toDoubleOrNull() ??
                            0.0)) {
                      text =
                          _mController.fiatSavoModel?.value?.avaiableAmount ??
                              '0.0';
                    }
                  }
                  _mController.fiatController.text = text;
                  _mController.requestFiatLimit(true, text);
                } else {
                  String text = getTextFromKeyword(
                      _mController.cryptoController.text, value,
                      maxDecimalDigits:
                          _mController.cryptoSavoModel?.value?.precision ?? 4);
                  if (_mController.cryptoSavoModel?.value?.isShowAvailable ??
                      false) {
                    if ((text.toDoubleOrNull() ?? 0.0) >=
                        ((_mController.cryptoSavoModel?.value?.avaiableAmount ??
                                    '0.0')
                                .toDoubleOrNull() ??
                            0.0)) {
                      text =
                          _mController.cryptoSavoModel?.value?.avaiableAmount ??
                              '0.0';
                    }
                  }
                  _mController.cryptoController.text = text;
                  _mController.requestFiatLimit(false, text);
                }
              },
            )),
            const SizedBox(height: MSXUIConstants.px_12),
          ],
        ),
      ),
    );
  }

  ///构建支付渠道
  Widget _buildPaymentChannel() {
    return InkWell(
      onTap: () {
        showModalBottomSheet(
            isScrollControlled: true,
            isDismissible: true,
            context: context,
            enableDrag: true,
            barrierColor: context.cvColors().toastBackground,
            backgroundColor: context.cvColors().bgFirst,
            shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
            builder: (context) {
              return SafeArea(
                child: MSXPayChannelWidget(controller: _mController,),
              );
            });
      },
      child: Obx(() {
        var channel = _mController.channel.value;
        return Row(
          children: [
            SizedBox(
              width: MSXUIConstants.px_32,
              height: MSXUIConstants.px_32,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(MSXUIConstants.px_32),
                child: MSXJCNetWorkImage(
                  channel.icon ?? '',
                  fit: BoxFit.contain,
                  placeholderWidget: Container(
                    color: context.cvColors().inputBackground,
                  ),
                  isCircle: true,
                ),
              ),
            ),
            const SizedBox(
              width: MSXUIConstants.px_12,
            ),
            Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Text(
                      _mController.channels.value?.isNotEmpty != true
                          ? context.l10n().msx_pay_no_channel
                          : channel.channel ?? '',
                      style: context.cvColors().textFirst.s14W500.copyWith(height: 1),
                    ),
                    if (_mController.channels.value?.isNotEmpty == true &&
                        _mController.channels.first == channel)
                      const SizedBox(
                        width: MSXUIConstants.px_4,
                      ),
                    if (_mController.channels.value?.isNotEmpty == true &&
                        _mController.channels.first == channel)
                      Container(
                        decoration: BoxDecoration(
                          color: context.cvColors().yellow,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 1),
                        child: Text(
                          context.l10n().msx_pay_best_exchange_rate,
                          style: context.cvColors().black.s10W500,
                        ),
                      )
                  ],
                ),
                const SizedBox(
                  height: MSXUIConstants.px_2,
                ),
                Text(
                  _mController.channels.value?.isNotEmpty != true
                      ? context.l10n().msx_pay_no_channel_tip
                      : '1 ${_mController.crypto.value.currency} ≈ ${channel.cryptoFiatRate} ${_mController.fiat.value.currency}',
                  style: context.cvColors().textThird.s12W400,
                ),
              ],
            )),
            const SizedBox(
              width: MSXUIConstants.px_12,
            ),
              Text(
                context.l10n().msx_pay_other_channel,
                style: context.cvColors().textSecond.s12W400,
              ),
              SizedBox(
                height: MSXUIConstants.px_20,
                width: MSXUIConstants.px_20,
                child: Center(
                    child: SvgPicture.asset(
                  context.assetNoDark(MsximageAsset.assetSvgMsxJupayJuPayArrowNext),
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst, BlendMode.srcIn),
                )),
              )
          ],
        );
      }),
    );
  }

  Decimal? transferDecimal(String value) {
    return msxMoneyDecimal(value);
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        if (!_mController.isLoading.value) _mController.refreshAvalibleAmount();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  bool get wantKeepAlive => true;
}

///支付渠道弹窗
class MSXPayChannelWidget extends StatelessWidget {
  final MSXJpRemittanceController controller;

  const MSXPayChannelWidget({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: MSXCommonDialogHeaderWidget(),
          ),
          const SizedBox(
            height: MSXUIConstants.px_14,
          ),
          Text(
            context.l10n().msx_pay_remittance_payment_channel,
            style: context.cvColors().textFirst.s18W600,
          ),
          const SizedBox(
            height: MSXUIConstants.px_4,
          ),
          ...controller.channels.value.mapIndexed((index, channel) {
            return GestureDetector(
              child: Obx(() {
                return Container(
                  margin: const EdgeInsetsDirectional.only(top: MSXUIConstants.px_12),
                  padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: MSXUIConstants.px_16,
                      vertical: MSXUIConstants.px_16),
                  child: Row(
                    children: [
                      Container(
                        width: MSXUIConstants.px_32,
                        height: MSXUIConstants.px_32,
                        child: ClipRRect(
                          borderRadius:
                              BorderRadius.circular(MSXUIConstants.px_32),
                          child: MSXJCNetWorkImage(
                            channel.icon ?? '',
                            fit: BoxFit.contain,
                            placeholderWidget: Container(
                              color: context.cvColors().inputBackground,
                            ),
                            isCircle: true,
                          ),
                        ),
                      ),
                      const SizedBox(
                        width: MSXUIConstants.px_12,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  channel.channel ?? '',
                                  style: context
                                      .cvColors()
                                      .textFirst
                                      .s16W500
                                      .copyWith(height: 1),
                                ),
                                if (index == 0)
                                  const SizedBox(
                                    width: MSXUIConstants.px_4,
                                  ),
                                if (index == 0)
                                  Container(
                                    decoration: BoxDecoration(
                                      color: context.cvColors().yellow,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4, vertical: 1),
                                    child: Text(
                                      context.l10n().msx_pay_best_exchange_rate,
                                      style: context
                                          .cvColors()
                                          .black
                                          .s10W500,
                                    ),
                                  )
                              ],
                            ),
                            const SizedBox(height: MSXUIConstants.px_2,),
                            Text(
                              '1 ${controller.crypto.value.currency} ≈ ${channel.cryptoFiatRate} ${controller.fiat.value.currency}',
                              style: context.cvColors().textThird.s12W400,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  decoration: BoxDecoration(
                      border: Border.all(
                          color: controller.channel.value == channel
                              ? context.cvColors().borderInput
                              : context.cvColors().borderSubtle,
                          width: MSXUIConstants.px_1),
                      borderRadius: BorderRadius.circular(MSXUIConstants.px_12)),
                );
              }),
              onTap: () {
                controller.changePayChannel(index);
                Navigator.pop(context);
              },
            );
          }),
        ],
      ),
      padding: const EdgeInsets.only(
        left: MSXUIConstants.px_16,
        right: MSXUIConstants.px_16,
        bottom: MSXUIConstants.px_8,
      ),
    );
  }
}