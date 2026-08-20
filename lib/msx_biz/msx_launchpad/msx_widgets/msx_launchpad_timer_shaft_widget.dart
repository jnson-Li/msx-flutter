import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXLaunchpadTimerShaftWidgetModel {
  int? time;
  double? rate;
  bool? isUnlock;

  MSXLaunchpadTimerShaftWidgetModel({
    this.time,
    this.rate,
    this.isUnlock,
  });

  MSXLaunchpadTimerShaftWidgetModel.fromModel(MSXUnlock model) {
    time = model.unlockTime;
    rate = model.unlockPercent?.toDouble();
    isUnlock = model.unlocked;
  }
}

class MSXLaunchpadTimerShaftWidget extends StatefulWidget {
  const MSXLaunchpadTimerShaftWidget(
      {super.key, required this.title, required this.data});

  final String title;
  final List<MSXLaunchpadTimerShaftWidgetModel> data;

  @override
  State<MSXLaunchpadTimerShaftWidget> createState() =>
      MSX_LaunchpadTimerShaftWidgetState();
}

class MSX_LaunchpadTimerShaftWidgetState extends State<MSXLaunchpadTimerShaftWidget> {
  late List<MSXLaunchpadTimerShaftWidgetModel> _sourceData;

  /// 折叠时展示的数量
  final int _foldNumber = 3;

  bool _isFold = true;

  @override
  void initState() {
    super.initState();
    _sourceData = widget.data;
  }

  @override
  Widget build(BuildContext context) {
    final data = _isFold ? _sourceData.take(_foldNumber) : _sourceData;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.title,
          style: context
              .font14()
              .copyWith(color: context.cvColors().textSecond),
        ),
        const SizedBox(height: 18),
        Column(
          children: data
              .mapIndexed((index, element) => _timerShaftItemWidget(context,
                  isFirst: index == 0, model: element))
              .toList(),
        ),
        Visibility(
          visible: _sourceData.length > _foldNumber,
          child: Padding(
            padding: const EdgeInsets.only(top: 16),
            child: InkWell(
              onTap: () {
                setState(() {
                  _isFold = !_isFold;
                });
              },
              child: Row(
                children: [
                  Text(
                    _isFold
                        ? context.l10n().expand
                        : context.l10n().copytrade_pack_up,
                    style: context.h3().copyWith(
                        fontWeight: _isFold
                            ? MSXFontWeightXT.medium
                            : MSXFontWeightXT.regular,
                        color: context.cvColors().textSecond),
                  ),
                  const SizedBox(width: 4),
                  SvgPicture.asset(
                    _isFold
                        ? context.asset(MsximageAsset.assetSvgMsxIconsDoubleArrowDown,
                            noDark: true)
                        : context.asset(MsximageAsset.assetSvgMsxIconsDoubleArrowUp,
                            noDark: true),
                    width: 7,
                    height: 7,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textSecond,
                        BlendMode.srcATop),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _timerShaftItemWidget(BuildContext context,
      {bool isFirst = false, required MSXLaunchpadTimerShaftWidgetModel model}) {
    final color = (model.isUnlock ?? false)
        ? context.cvColors().buttonDisabledColor
        : context.cvColors().textFirst;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Offstage(
          offstage: isFirst,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 3),
            child: Container(
              height: 24,
              width: 1,
              color: color,
            ),
          ),
        ),
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: context.cvColors().textFirst,
                borderRadius: BorderRadius.circular(4), // 圆角半径
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    getDefaultFormat(newPattern: 'yyyy-MM-dd HH:mm').format(
                        DateTime.fromMillisecondsSinceEpoch(model.time ?? 0)),
                    textDirection: TextDirection.ltr,
                    style: context.h3(),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Visibility(
                        visible: model.isUnlock ?? false,
                        child: Container(
                          height: 24,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: context.cvColors().bgButtonGray,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            context.l10n().unlocked,
                            style: context.font14().copyWith(
                                  color: context
                                      .cvColors()
                                      .textSecond,
                                  fontWeight: MSXFontWeightXT.medium,
                                ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        numToPercentValue((model.rate ?? 0) / 100),
                        textDirection: TextDirection.ltr,
                        style: context.font14(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class MSXLaunchpadTimerShaftShimmerWidget extends StatelessWidget {
  const MSXLaunchpadTimerShaftShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(width: 200, height: 14).intoShimmer(context),
        const SizedBox(height: 18),
        Column(
          children: [
            _itemWidget(context),
            const SizedBox(height: 20),
            _itemWidget(context),
            const SizedBox(height: 20),
            _itemWidget(context),
          ],
        ),
      ],
    );
  }

  Widget _itemWidget(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const SizedBox(width: 120, height: 27).intoShimmer(context),
        const SizedBox(width: 40, height: 27).intoShimmer(context),
      ],
    );
  }
}
