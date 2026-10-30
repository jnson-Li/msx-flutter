import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import '../msx_controller/msx_xcard_controller.dart';
import '../msx_controller/msx_xcard_simple_bind_controller.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_horizontal_steps.dart';

class MSXSimpleBindCardPage extends StatefulWidget {
  const MSXSimpleBindCardPage({Key? key}) : super(key: key);

  @override
  State<MSXSimpleBindCardPage> createState() => _MSXSimpleBindCardPageState();
}

class _MSXSimpleBindCardPageState extends State<MSXSimpleBindCardPage> {
  final MSXXcardSimpleBindController controller =
      Get.put(MSXXcardSimpleBindController());

  @override
  void dispose() {
    Get.delete<MSXXcardSimpleBindController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isSuccess = controller.viewState.value == 'success';
      return Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().xcard_bind,
        ),
        body: isSuccess ? _buildSuccessView(context) : _buildInputView(context),
      );
    });
  }

  Widget _buildInputView(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0)
              .copyWith(top: 16, bottom: 24),
          child: MSXHorizontalSteps(
            steps: [
              context.l10n().xcard_step_bind_card,
              context.l10n().xcard_step_bind_success,
            ],
            currentStep: 0,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.l10n().xcard_step_bind_card,
                  style: context.fontTextStyle(
                      fontSize: 20,
                      fontWeight: MSXFontWeightXT.bold,
                      color: context.cvColors().textFirst),
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n().xcard_bind_card_hint,
                  style: context.fontTextStyle(
                      fontSize: 14,
                      fontWeight: MSXFontWeightXT.regular,
                      color: context.cvColors().textSecond),
                ),
                const SizedBox(height: 24),
                Image.asset(ImagesXcardAsset.assetPngBindPhysicalCard,
                    height: 164, fit: BoxFit.contain),
                const SizedBox(height: 24),
                Text(
                  context.l10n().xcard_card_number,
                  style: context.fontTextStyle(
                      fontSize: 14,
                      fontWeight: MSXFontWeightXT.medium,
                      color: context.cvColors().textFirst),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: context.cvColors().bgInput,
                    borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
                  ),
                  child: TextField(
                    controller: controller.cardNumberController,
                    onChanged: controller.onCardInput,
                    keyboardType: TextInputType.number,
                    maxLength: 19,
                    style: context
                        .fontTextStyle(
                            fontSize: 16,
                            fontWeight: MSXFontWeightXT.medium,
                            color: context.cvColors().textFirst)
                        .copyWith(letterSpacing: 1),
                    decoration: InputDecoration(
                      hintText: context.l10n().xcard_placeholder_card_number,
                      hintStyle: context.fontTextStyle(
                          fontSize: 16,
                          fontWeight: MSXFontWeightXT.regular,
                          color: context.cvColors().textSecond),
                      border: InputBorder.none,
                      counterText: "",
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: MSXCommonButton(
                    context.l10n().xcard_btn_prev,
                    btnStyle: MSXCommonButtonStyle.gray,
                    height: 40,
                    borderRadius: 20,
                    onTap: () => context.pop(),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: MSXCommonButton(
                    context.l10n().xcard_btn_confirm_bind,
                    btnStyle: MSXCommonButtonStyle.black,
                    height: 40,
                    borderRadius: 20,
                    enable: !controller.bindLoading.value,
                    onTap: () => controller.onConfirmBind(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessView(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0)
              .copyWith(top: 16, bottom: 24),
          child: MSXHorizontalSteps(
            steps: [
              context.l10n().xcard_step_bind_card,
              context.l10n().xcard_step_bind_success,
            ],
            currentStep: 1,
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                Icon(Icons.check_circle,
                    size: 80, color: context.cvColors().success),
                const SizedBox(height: 24),
                Text(
                  context.l10n().xcard_simple_bind_submitted,
                  textAlign: TextAlign.center,
                  style: context.fontTextStyle(
                      fontSize: 18,
                      fontWeight: MSXFontWeightXT.medium,
                      color: context.cvColors().textFirst),
                ),
                const SizedBox(height: 16),
                Text(
                  context.l10n().xcard_simple_bind_submitted_body,
                  textAlign: TextAlign.center,
                  style: context.fontTextStyle(
                      fontSize: 14,
                      fontWeight: MSXFontWeightXT.regular,
                      color: context.cvColors().textSecond),
                ),
                const Spacer(flex: 2),
              ],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: MSXCommonButton(
              context.l10n().xcard_simple_bind_view_card,
              btnStyle: MSXCommonButtonStyle.black,
              height: 40,
              borderRadius: 20,
              onTap: () {
                if (Get.isRegistered<MSXXcardController>()) {
                  final xCardController = Get.find<MSXXcardController>();
                  xCardController.fetchCardList(showLoading: false);
                  xCardController.setActiveCardIndex(0);
                }
                context.pop();
              },
            ),
          ),
        ),
      ],
    );
  }
}
