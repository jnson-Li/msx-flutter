import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_pay/msx_pay/msx_widget/msx_adaptive_row_text_widget.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_payment_limit_model.dart';

class MSXPayLimitPaymentPage extends StatefulWidget {
  final MSXUserInfoModel? userInfo;

  const MSXPayLimitPaymentPage({Key? key, this.userInfo}) : super(key: key);

  @override
  State<MSXPayLimitPaymentPage> createState() => MSX_JuPayLimitPaymentPageState();
}

class MSX_JuPayLimitPaymentPageState extends State<MSXPayLimitPaymentPage> {
  @override
  bool _isLoading = true;
  final _networkRepository = MSXPayRepository();
  MSXPayPaymentLimitModel? _data;

  void request() async {
    _isLoading = true;
    _data = await _networkRepository.getPaymentSettings();
    setState(() {
      _isLoading = false;
    });
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    request();
  }

  Widget build(BuildContext context) {
    return Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().msx_pay_payment_limit,
        ),
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0,vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n().msx_pay_limit_single,
                style: context.cvColors().textThird.s12W400,
              ),
              const SizedBox(
                height: 15,
              ),
              Text(
                context.l10n().msx_pay_limit_day,
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXFontWeightXT.medium),
              ),
              const SizedBox(
                height: 12,
              ),
              _isLoading
                  ? MSXAdaptiveRowTextShimmerWidget()
                  : MSXAdaptiveRowTextWidget(
                      leftText: context.l10n().msx_pay_limit_day_tip,
                      rightText: '${_data?.dailyLimit ?? '--'} USDT',
                    ),
              const SizedBox(
                height: 12,
              ),
              _isLoading
                  ? MSXAdaptiveRowTextShimmerWidget()
                  : MSXAdaptiveRowTextWidget(
                      leftText: context.l10n().msx_pay_used,
                      rightText: '${_data?.dailyUseLimit ?? '--'} USDT',
                    ),
              const SizedBox(
                height: 12,
              ),
              _isLoading
                  ? MSXAdaptiveRowTextShimmerWidget()
                  : MSXAdaptiveRowTextWidget(
                      leftText: context.l10n().msx_pay_remaining,
                      rightText: '${_data?.remainingAmount ?? '--'} USDT',
                    ),
              const SizedBox(
                height: 15,
              ),
              Text(
                context.l10n().msx_pay_limit_month,
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXFontWeightXT.medium),
              ),
              const SizedBox(
                height: 12,
              ),
              _isLoading
                  ? MSXAdaptiveRowTextShimmerWidget()
                  : MSXAdaptiveRowTextWidget(
                      leftText: context.l10n().msx_pay_limit_month_tip,
                      rightText: '${_data?.monthlyLimit ?? '--'} USDT',
                    ),
              const SizedBox(
                height: 12,
              ),
              _isLoading
                  ? MSXAdaptiveRowTextShimmerWidget()
                  : MSXAdaptiveRowTextWidget(
                      leftText: context.l10n().msx_pay_used,
                      rightText: '${_data?.monthlyUseLimit ?? '--'} USDT',
                    ),
              const SizedBox(
                height: 12,
              ),
              _isLoading
                  ? MSXAdaptiveRowTextShimmerWidget()
                  : MSXAdaptiveRowTextWidget(
                      leftText: context.l10n().msx_pay_remaining,
                      rightText: '${_data?.monthRemainingAmount ?? '--'} USDT',
                    ),
              const SizedBox(
                height: 15,
              ),
              Text(
                context.l10n().msx_pay_limit_year,
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXFontWeightXT.medium),
              ),
              const SizedBox(
                height: 12,
              ),
              _isLoading
                  ? MSXAdaptiveRowTextShimmerWidget()
                  : MSXAdaptiveRowTextWidget(
                      leftText: context.l10n().msx_pay_limit_year_tip,
                      rightText: '${_data?.yearlyLimit ?? '--'} USDT',
                    ),
              const SizedBox(
                height: 12,
              ),
              _isLoading
                  ? MSXAdaptiveRowTextShimmerWidget()
                  : MSXAdaptiveRowTextWidget(
                      leftText: context.l10n().msx_pay_used,
                      rightText: '${_data?.yearlyUseLimit ?? '--'} USDT',
                    ),
              const SizedBox(
                height: 12,
              ),
              _isLoading
                  ? MSXAdaptiveRowTextShimmerWidget()
                  : MSXAdaptiveRowTextWidget(
                      leftText: context.l10n().msx_pay_remaining,
                      rightText: '${_data?.yearRemainingAmount ?? '--'} USDT',
                    ),
              const SizedBox(
                height: 15,
              ),
            ],
          ),
        ));
  }
}
