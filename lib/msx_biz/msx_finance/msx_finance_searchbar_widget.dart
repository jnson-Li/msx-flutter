
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_ui_common.dart';
import 'package:msx/generated/jc_assets.dart';

final _isShowClearIconProvider = StateProvider((ref) => false);

class MSXFinanceSearchbarWidget extends ConsumerWidget {
  const MSXFinanceSearchbarWidget({
    super.key,
    required this.controller,
    required this.hintText,
    this.isShowFilterDot,
    this.onTap,
    this.onChanged,
    this.onTapFilter,
  });

  final TextEditingController controller;
  final String hintText;
  final bool? isShowFilterDot;
  final GestureTapCallback? onTap;
  final ValueChanged<String>? onChanged;
  final GestureTapCallback? onTapFilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const border = InputBorder.none;
    return Container(
      height: double.infinity,
      margin: const EdgeInsets.only(bottom: 4),
      color: context.cvColors().bgFirst,
      child: Row(
        children: [
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(left: 16),
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.cvColors().bgInput,
                borderRadius: BorderRadius.circular(100.0),
              ),
              child: TextField(
                enabled: true,
                controller: controller,
                focusNode: null,
                style: context
                    .font16()
                    .copyWith(color: context.cvColors().textDisable),
                textAlign: TextAlign.start,
                cursorColor: context.cvColors().main,
                onTap: onTap,
                onChanged: (value) {
                  if (onChanged != null) {
                    onChanged!(value);
                  }
                  ref
                      .read(_isShowClearIconProvider.notifier)
                      .update((state) => value.isNotEmpty);
                },
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.all(0),
                  isCollapsed: true,
                  alignLabelWithHint: true,
                  hintText: hintText,
                  hintStyle: orderHintStyleStyle(context),
                  suffixIconConstraints: const BoxConstraints(maxHeight: 20),
                  prefixIconConstraints: const BoxConstraints(maxHeight: 20),
                  prefixIcon: Container(
                    margin: const EdgeInsets.only(left: 12, right: 6),
                    child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxFinanceSearchNormalBlack, noDark: true)),
                  ),
                  suffixIcon: ref.watch(_isShowClearIconProvider) == false
                      ? null
                      : Padding(
                          padding: const EdgeInsets.only(
                            left: 16.0,
                            right: 12,
                          ),
                          child: InkWell(
                            child: SvgPicture.asset(context
                                .asset(MsximageAsset.assetSvgMsxIconsIconSearchClose)),
                            onTap: () {
                              controller.clear();
                              if (onChanged != null) {
                                onChanged!("");
                              }
                            },
                          ),
                        ),
                  border: border,
                  enabledBorder: border,
                  focusedBorder: border,
                  disabledBorder: border,
                ),
              ),
            ),
          ),
          onTapFilter != null
              ? InkWell(
                  onTap: onTapFilter,
                  child: Stack(children: [
                    Positioned(
                      right: 16,
                      child: Visibility(
                        visible: isShowFilterDot ?? false,
                        child: CircleAvatar(
                            backgroundColor: context.cvColors().main,
                            radius: 3),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(7, 6, 16, 6),
                      child: SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxFinanceFilterNew, noDark: true)),
                    ),
                  ]),
                )
              : const SizedBox(width: 16),
        ],
      ),
    );
  }
}
