
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_ui_common.dart';
import 'package:msx/generated/jc_assets.dart';


final _isShowClearIconProvider = StateProvider((ref) => false);

class MSXFinanceSearchbarNewWidget extends ConsumerWidget {
  const MSXFinanceSearchbarNewWidget({
    super.key,
    required this.controller,
    required this.hintText,
    this.isShowFilterDot,
    this.onTap,
    this.onChanged,
    this.onTapFilter,
    this.choiceCallback,
    this.dateTypeCallback,
    this.dateTypeText,
  });

  final TextEditingController controller;
  final String hintText;
  final bool? isShowFilterDot;
  final GestureTapCallback? onTap;
  final ValueChanged<String>? onChanged;
  final GestureTapCallback? onTapFilter;
  final GestureTapCallback? choiceCallback;
  final GestureTapCallback? dateTypeCallback;
  final String? dateTypeText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const border = InputBorder.none;
    return Container(

      margin: const EdgeInsets.only(bottom: 4),
      color: context.cvColors().bgFirst,
      child: Column(
        children: [
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(left: 16,right: 16),
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(100.0),
              ),
              child: TextField(
                enabled: true,
                controller: controller,
                focusNode: null,
                style: context
                    .h8()
                    .copyWith(color: context.cvColors().blackWhiteA80),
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
                        context.asset(MsximageAsset.assetSvgMsxFinanceSearchNormalBlack)),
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
          const SizedBox(height: 8),
          Row(
            children: [
              GestureDetector(
                onTap: choiceCallback,
                child: Container(
                  margin: const EdgeInsets.only(left: 16,top: 10),
                  child: Row(
                    children: [
                      Text(context.l10n().screen,
                        style: context.font16().copyWith(
                          fontSize: 12,
                          color: context.cvColors().textIconRebateHints
                        ),
                      ),
                      const SizedBox(width: 3,),
                      SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxIconsSelectCurrencyDown)),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 10,),

              GestureDetector(
                onTap: dateTypeCallback,
                child: Container(
                  margin: const EdgeInsets.only(left: 16,top: 10),
                  child: Row(
                    children: [
                      Text(dateTypeText ?? context.l10n().all_date_type,//全部期限
                        style: context.font16().copyWith(
                            fontSize: 12,
                            color: context.cvColors().textIconRebateHints
                        ),
                      ),
                      const SizedBox(width: 3,),
                      SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxIconsSelectCurrencyDown)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // onTapFilter != null
          //     ? InkWell(
          //         onTap: onTapFilter,
          //         child: Stack(children: [
          //           Positioned(
          //             right: 16,
          //             child: Visibility(
          //               visible: isShowFilterDot ?? false,
          //               child: CircleAvatar(
          //                   backgroundColor: context.cvColors().main,
          //                   radius: 3),
          //             ),
          //           ),
          //           Padding(
          //             padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          //             child: SvgPicture.asset(
          //                 context.asset(MsximageAsset.assetSvgMsxFinanceFilterNew)),
          //           ),
          //         ]),
          //       )
          //     : const SizedBox(width: 16),
        ],
      ),
    );
  }
}
