import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXFuturesQuestionnaireSubmittedPage extends ConsumerStatefulWidget {
  const MSXFuturesQuestionnaireSubmittedPage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FuturesQuestionnaireState();
}

class MSX_FuturesQuestionnaireState extends ConsumerState<MSXFuturesQuestionnaireSubmittedPage> {
  final bool _isValid = true;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().satisfication_title,
      ),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          onPanDown: (_) {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: _body(),
        ),
      ),
    );
  }

  Widget _body() {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: _buildSubmissionConfirmation(),
            ),
          ),
          _bottomButtonWidget(),
        ],
      ),
    );
  }

  Widget _buildSubmissionConfirmation() {
    return Column(
      children: [
        const SizedBox(height: 123),
        SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxIconsToastSuccess, noDark: true),
          width: 60,
          height: 60,
        ),
        const SizedBox(height: 12),
        Text(
          context.l10n().satisfication_joined,
          style: context.h2().copyWith(
                fontWeight: MSXFontWeightXT.medium2,
                height: 22.4 / 16,
              ),
        ),
        const SizedBox(height: 24),
        Text(
          context.l10n().satisfication_thanks,
          style: context.h3().copyWith(
              fontWeight: MSXFontWeightXT.medium, height: 20 / 14, color: context.cvColors().textDisable),
        ),
      ],
    );
  }

  // 提交按钮
  Widget _bottomButtonWidget() {
    return Container(
      margin: const EdgeInsets.only(top: 0),
      height: 40,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () {
                context.popToRoot();
              },
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _isValid ? context.cvColors().textIconBrandMain : context.cvColors().textIconBrandMainA40,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  context.l10n().ok,
                  style: context.h2().copyWith(
                        fontWeight: FontWeight.w600,
                        color: _isValid
                            ? context.cvColors().textIconStaticButtonText
                            : context.cvColors().textIconStaticDisabledButtonText,
                      ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
