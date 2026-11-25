import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

class MSXFuturesCouponDescDialog extends ConsumerStatefulWidget {
  const MSXFuturesCouponDescDialog(
      {super.key,
      this.title,
      this.content,
      this.checkBtnTitle,
      this.confirmOnTap});
  final String? title;
  final String? content;
  final String? checkBtnTitle;
  final VoidCallback? confirmOnTap;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FuturesCouponDescDialogState();
}

class MSX_FuturesCouponDescDialogState
    extends ConsumerState<MSXFuturesCouponDescDialog> {
  bool _isCheckSelected = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      child: Column(
        children: [
          _contentLabel(),
          _checkButtons(),
        ],
      ),
    );
  }

  Widget _contentLabel() {
    return Container(
        margin: const EdgeInsets.only(top: 10, bottom: 20),
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
        child: ListView(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          children: [
            Text(
              widget.content ?? "--",
              style: context.font14().copyWith(height: 1.6),
            ),
          ],
        ),
    );
  }

  Widget _checkButtons() {
    return Container(
      height: 24,
      alignment: Alignment.centerLeft,
      child: MSXCheckboxView(
        size: 14,
        value: _isCheckSelected,
        title: context.l10n().futures_no_more_prompts,
        textStyle: context.font14().copyWith(
            color: context.cvColors().textSecond,
            fontWeight: FontWeight.w400),
        onChanged: (value) {
          setState(() {
            _isCheckSelected = !_isCheckSelected;
            // LocalDataStore()
            //     .setBool(kJCFuturesCouponsNoPrompt, _isCheckSelected);
            MSXMMKVUtil.setBool(kJCFuturesCouponsNoPrompt, _isCheckSelected);
          });
        },
      ),
    );
  }
}
