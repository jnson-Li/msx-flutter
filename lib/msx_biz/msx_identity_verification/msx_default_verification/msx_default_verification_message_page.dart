import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_router/msx_country_code_router.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet2.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_router/msx_identity_verification_routers.dart';
import 'package:msx/generated/jc_assets.dart';

import '../../../msx_common/msx_textfield_widget.dart';

class MSXDefaultVerificationMessagePage extends StatefulWidget {
  const MSXDefaultVerificationMessagePage(
      {super.key,
      required this.verifyCode,
      this.country,
      this.kycLevel,
      this.kycType});

  /// 视频认证数字
  final String verifyCode;

  /// 选取的国家
  final MSXCountry? country;

  /// KYC 等级
  final String? kycLevel;

  /// KYC 类型
  final String? kycType;

  @override
  State<MSXDefaultVerificationMessagePage> createState() =>
      MSX_DefaultVerificationMessagePageState();
}

class MSX_DefaultVerificationMessagePageState
    extends State<MSXDefaultVerificationMessagePage> {
  final _countryController = TextEditingController();
  final _cardController = TextEditingController();
  final _nameController = TextEditingController();
  final _cardIdController = TextEditingController();

  MSXCountry? _country;
  MSXAuthCardType? _cardType;

  @override
  void initState() {
    super.initState();
    _country = widget.country;
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      _countryController.text = _country?.name ?? '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAvailable = _country != null &&
        _cardType != null &&
        _nameController.text.isNotEmpty &&
        _cardIdController.text.isNotEmpty;
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        appBar: MSXJCAppBar(title: context.l10n().copytrade_real_name),
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _inputWidget(
                context,
                enable: false,
                controller: _countryController,
                title: context.l10n().country_area,
                hintText: context.l10n().country_area,
                padding: EdgeInsets.symmetric(horizontal: 20),
              ),
              Container(
                  width: double.infinity,
                  height: 0.5,
                  color: context.cvColors().divideFirstLine),
              _inputWidget(
                context,
                enable: false,
                controller: _cardController,
                title: context.l10n().primary_card_name,
                hintText: context.l10n().primary_card_name,
                isShowArrow: true,
                onClick: _onCardType,
                padding: EdgeInsets.symmetric(horizontal: 20),
              ),
              Container(
                  width: double.infinity,
                  height: 0.5,
                  color: context.cvColors().divideFirstLine),
              _inputWidget(
                context,
                controller: _nameController,
                title: context.l10n().wallet_fiat_name,
                hintText: context.l10n().wallet_fiat_name,
                onChanged: (text) {
                  setState(() {});
                },
                padding: EdgeInsets.symmetric(horizontal: 20),
              ),
              Container(
                  width: double.infinity,
                  height: 0.5,
                  color: context.cvColors().divideFirstLine),
              _inputWidget(
                context,
                controller: _cardIdController,
                title: context.l10n().primary_card_number,
                hintText: context.l10n().primary_card_number,
                onChanged: (text) {
                  setState(() {});
                },
                padding: EdgeInsets.symmetric(horizontal: 20),
              ),
              Container(
                  width: double.infinity,
                  height: 0.5,
                  color: context.cvColors().divideFirstLine),
              const SizedBox(height: 15),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  context.l10n().primary_auth_tips,
                  style: context.h4(),
                ),
              ),
              const SizedBox(height: 40),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: MSXRoundedButton(context.l10n().copytrade_next_step,
                    height: 48,
                    borderRadius: 24,
                    onPressed: isAvailable ? _onNext : null,
                    backgroundColor: isAvailable
                        ? context.cvColors().main
                        : context.cvColors().divideFirstLine,
                    textColor: context.cvColors().textWhite),
              ),
            ],
          ),
        ),
      ),
    );
  }

  _inputWidget(
    BuildContext context, {
    bool enable = true,
    required TextEditingController controller,
    required String title,
    required String hintText,
    bool isShowArrow = false,
    void Function()? onClick,
    ValueChanged<String>? onChanged,
    EdgeInsets? padding,
  }) {
    return Container(
      padding: padding,
      child: InkWell(
        onTap: onClick,
        child: Container(
          height: 60,
          child: Row(
            children: [
              SizedBox(
                width: 80,
                child: Text(title, style: context.h3()),
              ),
              Expanded(
                child: MSXTextFieldWidget(
                  enabled: enable,
                  controller: controller,
                  backgroundColor: Colors.transparent,
                  hintText: hintText,
                  onChanged: onChanged,
                ),
              ),
              Visibility(
                visible: isShowArrow,
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon, noDark: true),
                  width: 8,
                  height: 12,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textIconCommonQuaternary,
                      BlendMode.srcATop),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 切换证件类型
  void _onCardType() {
    const cardTypes = MSXAuthCardType.values;
    showActionChooseBottomSheet2(
      context,
      actions: cardTypes.map((e) => e.title(context)).toList(),
      itemClicked: (value) {
        _cardType = cardTypes[value];
        _cardController.text = _cardType?.title(context) ?? '';
        setState(() {});
      },
    );
  }

  /// 下一步
  void _onNext() {
    FocusManager.instance.primaryFocus?.unfocus();

    final cardType = _cardType?.value;
    final countryId = _country?.id;
    final countryCode = _country?.code;
    if (cardType == null || countryId == null || countryCode == null) return;

    MSXIdentityVerificationRouters.goDefaultVerificationPhotoPage(
      context,
      verifyCode: widget.verifyCode,
      realName: _nameController.text,
      cardType: cardType,
      countryId: countryId,
      countryCode: countryCode,
      cardId: _cardIdController.text,
      kycType: widget.kycType,
      kycLevel: widget.kycLevel,
    );
  }
}
