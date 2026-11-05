import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_picker.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/flutter_cupertino_datetime_picker/src/date_picker_constants.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_common/msx_cexpay_commons_params.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_controller/msx_cexpay_remittance_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_model/msx_cexpay_remittance_model.dart';

class MSXJpRemiitanceAddBank extends StatefulWidget {
  const MSXJpRemiitanceAddBank(this.type, {super.key, this.model});

  final MSXRemittanceModel? model;
  final String? type;

  @override
  State<MSXJpRemiitanceAddBank> createState() => MSXJpRemiitanceAddBankState();
}

class MSXJpRemiitanceAddBankState extends State<MSXJpRemiitanceAddBank> {
  MSXRemittanceModel? model;
  MSXJpRemittanceController? _mController;
  MSXPaymentType? _paymentType;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<MSXJpRemittanceController>()) {
      _mController = Get.find<MSXJpRemittanceController>(); // 若未懒加载
    } else {
      _mController = Get.put(MSXJpRemittanceController());
    }
    if (widget.model != null) {
      model = widget.model;
    } else {
      model = MSXRemittanceModel();
    }
    _paymentType =
        _mController?.paymentTypes.firstWhereOrNull((payment) => payment.type == widget.type);
    model?.type = widget.type;
    model?.cardBrand = widget.type == ALIPAY ? ALIPAYBRANK : BANKBRANK;
    model?.fiat = _mController?.fiat.value.currency;
    model?.channelId = _mController?.channel.value.channelId;
    _mController?.isAddCardCanNext(model);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: widget.type == ALIPAY
            ? (widget.model == null
                ? context.l10n().msx_pay_remiitance_add_alipay
                : context.l10n().msx_pay_remittance_update_alipay)
            : (widget.model == null
                ? context.l10n().msx_pay_remittance_add_bank
                : context.l10n().msx_pay_remittance_update_bank),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(children: [
                  _buildBankItem(context.l10n().msx_pay_rremittance_first_name, model?.lastName,
                      context.l10n().msx_pay_remittance_english_pinyin,
                      formatter: FilteringTextInputFormatter.allow(
                          getNonChineseExp(reg: _paymentType?.regexMap?[FIRSTNAME])),
                      onChangeListener: (value) {
                    model?.lastName = value;
                    _mController?.isAddCardCanNext(model);
                  }),
                  const SizedBox(
                    height: 20,
                  ),
                  _buildBankItem(context.l10n().msx_pay_remittance_last_name, model?.firstName,
                      context.l10n().msx_pay_remittance_english_pinyin,
                      formatter: FilteringTextInputFormatter.allow(
                          getNonChineseExp(reg: _paymentType?.regexMap?[LASTNAME])),
                      onChangeListener: (value) {
                    model?.firstName = value;
                    _mController?.isAddCardCanNext(model);
                  }),
                  const SizedBox(
                    height: 20,
                  ),
                  _buildBankItem(
                      widget.type == ALIPAY
                          ? context.l10n().msx_pay_remittance_alipay_account
                          : context.l10n().msx_pay_remittaance_bank_account,
                      model?.cardNum,
                      widget.type == ALIPAY
                          ? context.l10n().msx_pay_remittance_alipay_payment_collection
                          : context.l10n().msx_pay_remittance_bank_payment_collection,
                      formatter: FilteringTextInputFormatter.allow(widget.type == ALIPAY
                          ? getAlipayExp(reg: _paymentType?.regexMap?[CARDNUM])
                          : getNumExp(reg: _paymentType?.regexMap?[CARDNUM])),
                      onChangeListener: (value) {
                    model?.cardNum = value;
                    _mController?.isAddCardCanNext(model);
                  }, showHideIcon: widget.type == ALIPAY),
                  const SizedBox(
                    height: 20,
                  ),
                  _buildBankItem(context.l10n().msx_pay_remittance_certificate_num,
                      model?.certificateNum, context.l10n().msx_pay_remittance_certificate_num,
                      formatter: FilteringTextInputFormatter.allow(
                          getNumExp(reg: _paymentType?.regexMap?[CERTIFICATENUM])),
                      onChangeListener: (value) {
                    model?.certificateNum = value;
                    _mController?.isAddCardCanNext(model);
                  }),
                  const SizedBox(
                    height: 20,
                  ),
                  _buildBirthDay(context.l10n().msx_pay_remittance_birthday, model?.birthDay,
                      context.l10n().msx_pay_remittance_birthday, (birthDay) {
                    setState(() {
                      model?.birthDay = birthDay;
                      _mController?.isAddCardCanNext(model);
                    });
                  }),
                  const SizedBox(
                    height: 20,
                  ),
                  _buildBankItem(context.l10n().msx_pay_remittance_city, model?.city,
                      context.l10n().msx_pay_remittance_english_pinyin,
                      formatter: FilteringTextInputFormatter.allow(
                          getNonChineseExp(reg: _paymentType?.regexMap?[CITY])),
                      onChangeListener: (value) {
                    model?.city = value;
                    _mController?.isAddCardCanNext(model);
                  }),
                  const SizedBox(
                    height: 20,
                  ),
                  _buildBankItem(context.l10n().msx_pay_remittance_address, model?.address,
                      context.l10n().msx_pay_remittance_english_pinyin,
                      formatter: FilteringTextInputFormatter.allow(
                          getNonChineseExp(reg: _paymentType?.regexMap?[ADDRESS])),
                      onChangeListener: (value) {
                    model?.address = value;
                    _mController?.isAddCardCanNext(model);
                  }),
                  const SizedBox(
                    height: 20,
                  ),
                  MSXCommonDividerLine(
                    lineHeight: 0.5,
                    color: context.cvColors().borderSubtle,
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  _buildMethodDes(),
                ]),
              ),
            ),
            Obx(
              () => Padding(
                padding: const EdgeInsets.only(bottom: MSXUIConstants.px_12),
                child: MSXCommonButton(
                  context.l10n().confirm,
                  enable: _mController?.addBankCanNext.value ?? false,
                  onTap: () {
                    if (widget.model != null) {
                      _mController?.updateBandCard(context, model ?? MSXRemittanceModel());
                    } else {
                      _mController?.addBankCard(context, model ?? MSXRemittanceModel());
                    }
                  },
                ),
              ),
            )
          ],
        ).intoPadding(
          padding: EdgeInsetsGeometry.only(
              left: MSXUIConstants.commonPageMarginPro,
              right: MSXUIConstants.commonPageMarginPro,
              top: MSXUIConstants.px_12,
              bottom: kJCScreenUtil.sheetBottomPadding),
        ),
      ),
    );
  }

  RegExp getNonChineseExp({String? reg}) {
    return RegExp(reg ?? r'[a-zA-Z0-9!\-,.\ ]');
  }

  RegExp getNumExp({String? reg}) {
    return RegExp(reg ?? r'[a-zA-Z0-9]');
  }

  RegExp getAlipayExp({String? reg}) {
    return RegExp(reg ?? r'[a-zA-Z0-9!@.]');
  }

  Widget _buildBirthDay(
      String key, String? value, String hint, ValueChanged<String>? onSelectDate) {
    return InkWell(
      onTap: () {
        showDatePickerForDate(
          context,
          dateFormat: 'yyyy,MM,dd',
          minDateTime: DateTime.parse(DATE_PICKER_MIN_DATETIME),
          maxDateTime: DateTime.now(),
          onConfirmBlock: (date, indexes) {
            if (onSelectDate != null) {
              onSelectDate(DateFormat('yyyy-MM-dd').format(date));
            }
          },
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            key,
            style: context.cvColors().textFirst.s14W400,
          ),
          const SizedBox(
            height: 4,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_8),
            height: MSXUIConstants.px_48,
            decoration: BoxDecoration(
                color: context.cvColors().bgInput,
                borderRadius: BorderRadius.circular(MSXUIConstants.px_6)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(
                value ?? hint,
                style: value.isNotNullOrEmpty
                    ? context.cvColors().textFirst.s14W500
                    : context.cvColors().textSecond.s14W500,
              ),
              context.walletDropDownImage()
            ]),
          )
        ],
      ),
    );
  }

  ///构建输入款子项
  Widget _buildBankItem(String key, String? value, String hint,
      {FilteringTextInputFormatter? formatter,
      TextInputType? textInputType,
      ValueChanged<String>? onChangeListener,
      bool? showHideIcon}) {
    var textEditingController = TextEditingController();
    if (value.isNotNullOrEmpty) {
      textEditingController.text = value ?? '';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              key,
              style: context.cvColors().textFirst.s14W400,
            ),
            Visibility(
                visible: showHideIcon ?? false,
                child: InkWell(
                  onTap: () {
                    showCommonTipsBottomSheetDialog(context,
                        title: context.l10n().hint,
                        content: context.l10n().msx_pay_remittance_alipay_hint);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: SvgPicture.asset(
                      context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonTips),
                      colorFilter:
                          ColorFilter.mode(context.cvColors().textThird, BlendMode.srcIn),
                    ),
                  ),
                ))
          ],
        ),
        const SizedBox(
          height: 4,
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_8),
          height: MSXUIConstants.px_48,
          decoration: BoxDecoration(
              color: context.cvColors().bgInput,
              borderRadius: BorderRadius.circular(MSXUIConstants.px_6)),
          child: TextField(
              keyboardType: textInputType,
              inputFormatters: [
                if (formatter != null) formatter,
              ],
              controller: textEditingController,
              style: context.cvColors().textFirst.s14W500,
              onChanged: (text) {
                if (onChangeListener != null) {
                  onChangeListener(text);
                }
              },
              decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: hint,
                  hintStyle: context
                      .font14()
                      .copyWith(color: context.cvColors().textIconCommonQuaternary))),
        )
      ],
    );
  }

  Widget _buildMethodDes() {
    return Padding(
      padding: const EdgeInsets.only(bottom: MSXUIConstants.px_24),
      child: Container(
        padding: const EdgeInsetsGeometry.all(MSXUIConstants.px_12),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MSXUIConstants.px_12),
            color: context.cvColors().layerCard),
        child: Text.rich(
          TextSpan(children: [
            if (widget.type == BANK)
              TextSpan(
                  text: '${context.l10n().msx_pay_remittance_bank_instructions}\n\n',
                  style: context.cvColors().textFirst.s12W500),
            if (widget.type == BANK)
              TextSpan(
                  text: context.l10n().msx_pay_remittance_bank_instructions_des,
                  style: context.cvColors().textThird.s12W400),
            if (widget.type == ALIPAY)
              TextSpan(
                  text: '${context.l10n().msx_pay_remittance_alipay_instructions}\n\n',
                  style: context.cvColors().textFirst.s12W500),
            if (widget.type == ALIPAY)
              TextSpan(
                  text: context
                      .l10n()
                      .msx_pay_remittance_alipay_instructions_des_two
                      .replaceFirst('2', '1')
                      .replaceFirst('3', '2')
                      .replaceFirst('4', '3'),
                  style: context.cvColors().textThird.s12W400)
          ]),
        ),
      ),
    );
  }
}
