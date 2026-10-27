import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_early_warning/msx_enum/msx_early_warning_enum.dart';
import 'package:msx/msx_k_line/msx_early_warning/msx_model/msx_early_warning_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXEarlyWarningItemModel {
  /// 是否编辑
  bool isEditing;

  /// 是否选中
  bool isChecked;

  /// id
  int? id;

  /// 业务类型 SPOT、FUTURES
  String? bizType;

  /// 交易对id
  int? symbolId;

  /// 预警类型0：价格达到，1：价格上涨至，2：价格下跌至，3：24小时涨幅超过，4：24小时跌幅超过
  MSXEarlyWarningType? type;

  /// 预警价格或涨跌幅
  num? targetValue;

  /// 是否重复提醒0否，1是
  int? repeatEnabled;

  MSXEarlyWarningItemModel({
    this.isEditing = false,
    this.isChecked = false,
    this.id,
    this.bizType,
    this.symbolId,
    this.type,
    this.targetValue,
    this.repeatEnabled,
  });

  MSXEarlyWarningItemModel.fromModel(MSXEarlyWarningModel model,
      {this.isEditing = false, this.isChecked = false}) {
    id = model.id;
    bizType = model.bizType;
    symbolId = model.symbolId;
    type = model.type;
    targetValue = model.targetValue;
    repeatEnabled = model.repeatEnabled;
  }
}

class MSXEarlyWarningItemWidget extends StatelessWidget {
  const MSXEarlyWarningItemWidget(
      {super.key, required this.model, this.onCheck, this.onDelete});

  final MSXEarlyWarningItemModel model;

  final VoidCallback? onCheck;

  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    String? typeText = model.type?.title(context);
    String? value;
    switch (model.type) {
      case MSXEarlyWarningType.priceIs:
      case MSXEarlyWarningType.priceGreaterThan:
      case MSXEarlyWarningType.priceLessThan:
        value = model.targetValue?.toDecimalString();
        break;
      case MSXEarlyWarningType.rateGreaterThan:
      case MSXEarlyWarningType.rateLessThan:
        final target = model.targetValue;
        if (target != null) {
          value =
              '${(target.toDouble() * 100).toDecimalString(minDigits: 2, scale: 2)}%';
        }
        break;
      default:
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border:
            Border.all(color: context.cvColors().divideFirstLine, width: 0.5),
      ),
      child: Row(
        children: [
          Offstage(
            offstage: model.isEditing,
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: SvgPicture.asset(
                  context.asset(
                      model.type?.assets() ??
                          MsximageAsset.assetSvgMsxKEarlyWarningArrowRight,
                      noDark: true),
                  width: 16,
                  height: 16),
            ),
          ),
          Visibility(
            visible: model.isEditing,
            child: Padding(
              padding: const EdgeInsets.only(right: 10),
              child: InkWell(
                  onTap: onCheck,
                  child: SvgPicture.asset(
                      model.isChecked
                          ? MsximageAsset.assetSvgMsxQuotaSelectIcon
                          : MsximageAsset.assetSvgMsxQuotaUnselectIcon,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst,
                          BlendMode.srcATop))),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$typeText $value',
                  style: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
                ),
                const SizedBox(height: 5),
                Text(
                  model.repeatEnabled == 1
                      ? context.l10n().early_warning_repeat_reminder
                      : context.l10n().early_warning_once,
                  style: context.h4().copyWith(fontWeight: MSXFontWeightXT.medium),
                ),
              ],
            ),
          ),
          Offstage(
            offstage: model.isEditing,
            child: InkWell(
              onTap: onDelete,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxKEarlyWarningDelete),
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                    context.cvColors().iconFillColor, BlendMode.srcATop),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MSXEarlyWarningItemShimmerWidget extends StatelessWidget {
  const MSXEarlyWarningItemShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxKEarlyWarningArrowRight,
                  noDark: true),
              width: 20,
              height: 20,
            ).intoShimmer(context),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '--------',
                  style: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
                ).intoShimmer(context),
                const SizedBox(height: 5),
                Text(
                  '----',
                  style: context.h4().copyWith(fontWeight: MSXFontWeightXT.medium),
                ).intoShimmer(context),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 预警条目
Widget earlyWarningItemsWidget(BuildContext context,
    {required List<MSXEarlyWarningItemModel> data,
    ValueChanged<MSXEarlyWarningItemModel>? onCheck,
    ValueChanged<MSXEarlyWarningItemModel>? onDelete}) {
  return Column(
    children: data.map((e) {
      return MSXEarlyWarningItemWidget(
        model: e,
        onCheck: () {
          onCheck?.call(e);
        },
        onDelete: () {
          onDelete?.call(e);
        },
      );
    }).toList(),
  );
}

Widget earlyWarningItemsShimmerWidget() {
  return const Padding(
    padding: EdgeInsets.symmetric(horizontal: 20),
    child: Column(
      children: [
        MSXEarlyWarningItemShimmerWidget(),
        MSXEarlyWarningItemShimmerWidget(),
        MSXEarlyWarningItemShimmerWidget(),
      ],
    ),
  );
}

/// 提示信息
Widget tipsWidget(BuildContext context, {bool addSeparator = false}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    alignment: Alignment.centerLeft,
    child: Column(
      children: [
        Text(
          context.l10n().early_warning_tips,
          style: context
              .h4()
              .copyWith(color: context.cvColors().textDisable),
        ),
      ],
    ),
  );
}

class MSXEarlyWarningSymbolModel {
  /// 是否编辑
  bool isEditing;

  /// 是否选中
  bool isChecked;

  /// 是否折叠
  bool isFolded;

  String? name;

  List<MSXEarlyWarningItemModel> items;

  MSXEarlyWarningSymbolModel({
    this.isEditing = false,
    this.isChecked = false,
    this.isFolded = false,
    this.name,
    required this.items,
  });

  void changeEditingState(bool editing) {
    isEditing = editing;
    for (var item in items) {
      item.isEditing = editing;
    }
  }

  void changeCheckState(bool checked) {
    isChecked = checked;
    for (var item in items) {
      item.isChecked = checked;
    }
  }
}

class MSXEarlyWarningSymbolWidget extends StatelessWidget {
  const MSXEarlyWarningSymbolWidget(
      {super.key,
      this.enableWidthSeparator = false,
      required this.model,
      this.onFold,
      this.onCheckAll,
      this.onCheck,
      this.onDelete});

  final bool enableWidthSeparator;

  final MSXEarlyWarningSymbolModel model;

  final VoidCallback? onFold;

  final VoidCallback? onCheckAll;

  final ValueChanged<MSXEarlyWarningItemModel>? onCheck;

  final ValueChanged<MSXEarlyWarningItemModel>? onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Visibility(
          visible: enableWidthSeparator,
          child: Container(
            height: 6,
            color: context.cvColors().bgSecond,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              InkWell(
                onTap: onFold,
                child: Container(
                  height: 43,
                  decoration: BoxDecoration(
                      border: Border(
                          bottom: BorderSide(
                              color: context.cvColors().bgStrokePrimaryLine))),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Visibility(
                            visible: model.isEditing,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: InkWell(
                                  onTap: onCheckAll,
                                  child: SvgPicture.asset(
                                      model.isChecked
                                          ? MsximageAsset.assetSvgMsxQuotaSelectIcon
                                          : MsximageAsset.assetSvgMsxQuotaUnselectIcon,
                                      colorFilter: ColorFilter.mode(
                                          context
                                              .cvColors()
                                              .textFirst,
                                          BlendMode.srcATop))),
                            ),
                          ),
                          Text(
                            model.name ?? '----',
                            style: context.h2(),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Text(
                            context
                                .l10n()
                                .early_warning_count
                                .format([model.items.length.toString()]),
                            style: context.font12().copyWith(
                                color:
                                    context.cvColors().textDisable),
                          ),
                          const SizedBox(width: 2),
                          SvgPicture.asset(
                            model.isFolded
                                ? MsximageAsset.assetSvgMsxKMiniKLineOpen
                                : MsximageAsset.assetSvgMsxKMiniKLineClose,
                            width: 12,
                            height: 12,
                            colorFilter: ColorFilter.mode(
                                context.cvColors().textDisable,
                                BlendMode.srcATop),
                          )
                        ],
                      )
                    ],
                  ),
                ),
              ),
              Offstage(
                offstage: model.isFolded,
                child: earlyWarningItemsWidget(context,
                    data: model.items, onCheck: onCheck, onDelete: onDelete),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class MSXEarlyWarningSymbolShimmerWidget extends StatelessWidget {
  const MSXEarlyWarningSymbolShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Container(
            height: 43,
            decoration: BoxDecoration(
                border: Border(
                    bottom: BorderSide(
                        color: context.cvColors().bgStrokePrimaryLine))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '----',
                  style: context.h2(),
                ).intoShimmer(context),
                Text(
                  '------',
                  style: context.h3().copyWith(
                      fontWeight: MSXFontWeightXT.medium,
                      color: context.cvColors().textDisable),
                ).intoShimmer(context),
              ],
            ),
          ),
          earlyWarningItemsShimmerWidget(),
        ],
      ),
    );
  }
}
