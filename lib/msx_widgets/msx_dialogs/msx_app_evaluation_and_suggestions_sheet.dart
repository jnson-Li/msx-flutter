import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:pinput/pinput.dart';

/// app 评分与建议弹窗

Future showAppFeedbackBottomSheet(BuildContext context) {
  return showModalBottomSheet(
    useSafeArea: true,
    isDismissible: true,
    isScrollControlled: true,
    context: context,
    backgroundColor: context.cvColors().bgFirst,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(ctx).viewInsets.bottom,
      ),
      child: const MSXAppEvaluationAndSuggestionsSheetDialog(),
    ),
  );
}

class MSXAppEvaluationAndSuggestionsSheetDialog extends StatefulWidget {
  const MSXAppEvaluationAndSuggestionsSheetDialog({super.key});

  @override
  State<MSXAppEvaluationAndSuggestionsSheetDialog> createState() =>
      MSX_AppEvaluationAndSuggestionsSheetDialogState();
}

class MSX_AppEvaluationAndSuggestionsSheetDialogState
    extends State<MSXAppEvaluationAndSuggestionsSheetDialog> {
  int _rating = 0;
  final _controller = TextEditingController();
  final int _maxLength = 1000;

  bool enable = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => FocusScope.of(context).unfocus(),
      focusColor: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: MSXCommonDialogHeaderWidget(title: context.l10n().like_our_app),
          ),
          Container(
            padding:
                const EdgeInsets.only(top: 20, left: 16, right: 16, bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _emoWidget(MsximageAsset.assetPngMsxIconsFeekbakcBadAppEmo),
                    _emoWidget(MsximageAsset.assetPngMsxIconsFeekbakcLikeAppEmo)
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(context.l10n().like_app_bad,
                        style: context.cvColors().textSecond.s12W400),
                    Text(context.l10n().like_app_good,
                        style: context.cvColors().textSecond.s12W400),
                  ],
                ),
                const SizedBox(height: 16),
                MSXRatingNumberSelector(
                  selectedRating: _rating,
                  onRatingChanged: (rating) {
                    setState(() {
                      _rating = rating;
                      enable = _rating > 0;
                    });
                  },
                ),
                const SizedBox(height: 24),
                Text(context.l10n().please_submit_suggestions,
                    style: context.cvColors().textFirst.s16W400),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  height: 116,
                  decoration: BoxDecoration(
                      border: Border.all(
                          color: _controller.text.length >= _maxLength
                              ? context.cvColors().textError
                              : context.cvColors().borderSubtle,
                          width: 1),
                      borderRadius: BorderRadius.circular(8)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          style: context.cvColors().textFirst.s14W400,
                          maxLines: null,
                          expands: true,
                          maxLength: _maxLength,
                          decoration: InputDecoration(
                              isCollapsed: true,
                              border: InputBorder.none,
                              hintText:
                                  context.l10n().please_submit_suggestions,
                              hintStyle:
                                  context.cvColors().textThird.s14W400,
                              counterText: '',
                              counter: const SizedBox.shrink()),
                          onChanged: (value) {
                            setState(() {});
                          },
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_controller.text.length}/$_maxLength',
                        style: context.cvColors().textDisable.s12W400.copyWith(
                              color: _controller.text.length >= _maxLength
                                  ? context.cvColors().textError
                                  : context.cvColors().textDisable,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: MSXCommonButton(
                    context.l10n().cancel,
                    height: 40,
                    enableBackgroundColor: context.cvColors().bgSecond,
                    enableTextColor: context.cvColors().textFirst,
                    enable: true,
                    onTap: () {
                      Navigator.pop(context);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MSXCommonButton(
                    context.l10n().jc_sure,
                    height: 40,
                    enable: enable,
                    onTap: () {
                      _sumbitSuggestions();
                    },
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _emoWidget(String emoEnablePath) {
    return Image.asset(context.assetNoDark(emoEnablePath),
        fit: BoxFit.fill, width: 28, height: 28);
  }

  /// 提交
  Future<void> _sumbitSuggestions() async {
    try {
      MSXLoading.show();
      await MSXRequest().post(path: "/ex/user/user/feedback/submit", data: {
        'score': _rating,
        'suggestion': _controller.text,
      });
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().thank_you_for_your_feedback);
      FocusScope.of(context).unfocus();
      Navigator.pop(context);
    } catch (e) {
      MSXLoading.dismiss();
      XCMToast.error(e.toString());
    }
  }
}

/// 评分选择器
class MSXRatingNumberSelector extends StatefulWidget {
  final int selectedRating;
  final ValueChanged<int> onRatingChanged;
  final int maxRating;

  const MSXRatingNumberSelector({
    Key? key,
    required this.selectedRating,
    required this.onRatingChanged,
    this.maxRating = 10,
  }) : super(key: key);

  @override
  State<MSXRatingNumberSelector> createState() => MSX_RatingNumberSelectorState();
}

class MSX_RatingNumberSelectorState extends State<MSXRatingNumberSelector> {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(widget.maxRating, (index) {
        final rating = index + 1;
        final isSelected = rating == widget.selectedRating;

        return GestureDetector(
          onTap: () => widget.onRatingChanged(rating),
          child: Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(
                color: isSelected
                    ? Colors.transparent
                    : context.cvColors().borderSubtle,
                width: 1,
              ),
              color: isSelected
                  ? context.cvColors().textFirst
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '$rating',
              style: context.cvColors().textFirst.s14W400.copyWith(
                    height: 1.2,
                    color: isSelected
                        ? context.cvColors().bgFirst
                        : context.cvColors().textFirst,
                  ),
            ),
          ),
        );
      }),
    );
  }
}
