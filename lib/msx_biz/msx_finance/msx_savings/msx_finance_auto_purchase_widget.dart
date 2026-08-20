import 'package:msx/msx_common/msx_string_extension.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXFinanceAutoPurchaseWidget extends ConsumerStatefulWidget {
  const MSXFinanceAutoPurchaseWidget({
    super.key,
    required this.isOn,
    required this.coinText,
    this.desc,
    this.isDisable,
    this.isOnCallback,
  });
  final bool isOn;
  final String coinText;
  final String? desc;
  final bool? isDisable;
  final Function(bool)? isOnCallback;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FinanceAutoPurchaseWidgetState();
}

class MSX_FinanceAutoPurchaseWidgetState
    extends ConsumerState<MSXFinanceAutoPurchaseWidget> {
  bool _isOn = false;

  @override
  void initState() {
    super.initState();
    _isOn = widget.isOn;
  }

  @override
  Widget build(BuildContext context) {
    return _body();
  }

  Widget _body() {
    return Container(
      margin: const EdgeInsets.only(top: 24, bottom: 0),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                context.l10n().auto_subscription,
                style: context.h3().copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.cvColors().textFirst),
              ),
              const Spacer(),
              Switch.adaptive(
                value: _isOn,
                activeColor: context.cvColors().main,
                onChanged: (value) {
                  if (widget.isDisable == true) {
                    return;
                  }
                  showToggleAlert(
                    isOn: value,
                    onClicked: (p0) {
                      // 点击确定
                      if (p0 == true) {
                        setState(() {
                          _isOn = value;
                        });
                        if (widget.isOnCallback != null) {
                          widget.isOnCallback!(value);
                        }
                      }
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                    },
                  );
                },
              )
            ],
          ),
          const SizedBox(height: 2),
          Text(
            widget.desc ?? context.l10n().auto_subscription_desc,
            style: context.h4().copyWith(fontWeight: FontWeight.w400),
          ),
        ],
      ),
    );
  }

  /// 弹窗开启/关闭自动申购
  void showToggleAlert({
    required bool isOn,
    required Function(bool) onClicked,
  }) {
    final title = isOn
        ? context.l10n().open_auto_subscription.format([widget.coinText])
        : context.l10n().close_auto_subscription.format([widget.coinText]);
    final content = isOn
        ? context.l10n().auto_subscription_desc
        : context.l10n().close_auto_subscription_desc;
    showBasicDialog(
      context: context,
      title: title,
      content: content,
      negativeText: context.l10n().cancel,
      positiveText: context.l10n().jc_sure,
      negativeOnPressed: () {
        onClicked(false);
      },
      positiveOnPressed: () {
        onClicked(true);
      },
    );
  }
}
