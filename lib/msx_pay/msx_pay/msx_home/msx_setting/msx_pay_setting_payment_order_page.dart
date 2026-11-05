import 'package:flutter/foundation.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:get/get.dart';

import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_asset_overview_model.dart';


class MSXPayPaymentOrderPage extends StatefulWidget {
  const MSXPayPaymentOrderPage({Key? key}) : super(key: key);

  @override
  State<MSXPayPaymentOrderPage> createState() => MSX_JuPayPaymentOrderPageState();
}

class MSX_JuPayPaymentOrderPageState extends State<MSXPayPaymentOrderPage> {
  final MSXPayHomeController controller = Get.find<MSXPayHomeController>();
  bool _isEdit = false;
  final networkRepository = MSXPayRepository();
  List<String?> _oldPaymentOrder = [];

  List<MSXPayAssetItemModel> _assets = [];
  List<MSXPayAssetItemModel> _backupAssets = [];

  Future request() async {
    final newOrder =
        _assets.map((e) => (e.currency ?? '').toUpperCase()).toList();
    if (!listEquals(newOrder, _oldPaymentOrder)) {
      MSXLoading.show();
      try {
        final result = await networkRepository.setPaymentPriority(
          priorityList: newOrder,
        );
        if (result == true) {
          _backupAssets = List.from(_assets);
          controller.pullDownRequestData();
        } else {
          _backupToAssets(_backupAssets);
        }
      } catch (e) {
        _backupToAssets(_backupAssets);
      }
      MSXLoading.dismiss();
    }
  }

  void _backupToAssets(List<MSXPayAssetItemModel> backupAssets) {
    setState(() {
      _assets = List.from(backupAssets);
    });
  }

  @override
  void initState() {
    super.initState();
    _assets = List.from(controller.assetOverviewModel?.assets ?? []);
    _backupAssets = List.from(_assets);
    _oldPaymentOrder = _assets.map((e) => e.currency?.toUpperCase()).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().msx_pay_payment_order,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4), // 控制右边距
            child: InkWell(
              onTap: () async {
                if (_isEdit) {
                  await request();
                }
                _isEdit = !_isEdit;
                setState(() {});
              },
              child: Text(
                _isEdit
                    ? context.l10n().msx_pay_complete
                    : context.l10n().msx_pay_adjust,
                style: context.h2().copyWith(fontWeight: MSXFontWeightXT.medium2),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Column(
          children: [
            Text(
              context.l10n().msx_pay_setting_payment_order_tip,
              style: context.font12().copyWith(
                    color: context.cvColors().textThird,
                  ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ReorderableListView.builder(
                itemCount: _assets.length ?? 0,
                itemBuilder: (context, index) {
                  final item = _assets[index];
                  return getPaymentOrderCell(item);
                },
                onReorder: (oldIndex, newIndex) {
                  // return;
                  if (!_isEdit) return; // 非编辑模式时不允许调整数据
                  setState(() {
                    if (newIndex > oldIndex) newIndex -= 1;
                    final element = _assets.removeAt(oldIndex);
                    _assets.insert(newIndex, element);
                  });
                },
                proxyDecorator: (child, index, animation) {
                  return Material(
                    elevation: 6,
                    borderRadius: BorderRadius.circular(12),
                    child: child,
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget getPaymentOrderCell(MSXPayAssetItemModel model) {
    return Container(
      key: ValueKey(model),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border:
            Border.all(color: context.cvColors().borderSubtle, width: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // 左侧图标
          Center(
            child: SizedBox(
              child: MSXJCNetWorkImage(model.currencyConfig?.logo ?? '',
                  isCircle: true,
                  fit: BoxFit.fill,
                  placeholderWidget: SvgPicture.asset(
                      MsximageAsset.assetSvgMsxIconsCoinDefault)), // 替换为你的 USDT 图标路径
              width: 32,
              height: 32,
            ),
          ),
          const SizedBox(width: 12),

          // 中间标题和副标题
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${model.currencyConfig?.displayName?.toUpperCase() ?? model.currency?.toUpperCase() ?? ''}',
                  style: context.cvColors().textFirst.s14W500,
                ),
                const SizedBox(height: 2),
                Text(
                  '${model.currencyConfig?.fullName ?? ''}',
                  style: context.cvColors().textThird.s12W400,
                ),
              ],
            ),
          ),
          _isEdit
              ? SvgPicture.asset(
                  MsximageAsset.assetSvgMsxJupayPaymentOrderDrag,
                  width: 20,
                  height: 20,
                  colorFilter: ColorFilter.mode(
                    context.cvColors().textSecond,
                    BlendMode.srcIn,
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '≈${model.priceInfo?.eqPrice ?? '0.0'} ${model.priceInfo?.convert ?? ''}',
                      style: context.cvColors().textFirst.s14W500,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${context.l10n().msx_pay_funds}: ${model.availableAmount ?? '0.0'} ${model.currency ?? ''}',
                      style: context.cvColors().textThird.s12W400,
                    ),
                  ],
                ),
        ],
      ),
    );
  }
}
