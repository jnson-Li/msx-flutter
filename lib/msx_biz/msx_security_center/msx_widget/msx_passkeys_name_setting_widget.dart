import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_button.dart';

import '../../../msx_common/msx_textfield_widget.dart';

class MSXPasskeysNameSettingWidget extends StatefulWidget {
  const MSXPasskeysNameSettingWidget({super.key, this.text, this.onSave});

  final String? text;

  final ValueChanged<String>? onSave;

  @override
  State<MSXPasskeysNameSettingWidget> createState() =>
      MSXPasskeysNameSettingWidgetState();
}

class MSXPasskeysNameSettingWidgetState extends State<MSXPasskeysNameSettingWidget> {
  final TextEditingController _controller = TextEditingController();

  int textLength = -1;

  final int maxLength = 50;

  @override
  void initState() {
    super.initState();
    textLength = (widget.text ?? '').length;
    _controller.addListener(() {
      setState(() {
        textLength = _controller.text.length;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final trimText = _controller.text.trim();
    return AnimatedPadding(
      padding: MediaQuery.of(context).viewInsets,
      duration: const Duration(milliseconds: 50),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${context.l10n().passkey_fido_display_name} ($textLength/$maxLength)',
            style: context
                .font16()
                .copyWith(color: context.cvColors().textSecond),
          ),
          const SizedBox(height: 8),
          MSXTextFieldWidget(
            controller: _controller,
            text: widget.text,
            height: 40,
            hintText: context.l10n().passkey_fido_display_name,
            inputFormatters: [
              LengthLimitingTextInputFormatter(maxLength),
            ],
          ),
          const SizedBox(height: 30),
          MSXRoundedButton(
            context.l10n().save,
            onPressed: () {
              widget.onSave?.call(trimText);
            },
            height: 48,
            borderRadius: 24,
            textColor: trimText.isNotEmpty
                ? context.cvColors().textWhite
                : context.cvColors().textIconStaticDisabledButtonText,
            backgroundColor: trimText.isNotEmpty
                ? context.cvColors().main
                : context.cvColors().mainA40,
          ),
        ],
      ),
    );
  }
}
