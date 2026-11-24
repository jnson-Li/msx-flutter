import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';

/// 提现校验期间在按钮内反馈，避免遮挡资产列表。
class MSXWithdrawActionButton extends StatefulWidget {
  const MSXWithdrawActionButton(
      {super.key, required this.title, required this.onPressed});

  final String title;
  final Future<void> Function() onPressed;

  @override
  State<MSXWithdrawActionButton> createState() =>
      _MSXWithdrawActionButtonState();
}

class _MSXWithdrawActionButtonState extends State<MSXWithdrawActionButton> {
  bool _pending = false;
  bool _showSpinner = false;
  Timer? _timer;

  Future<void> _onTap() async {
    if (_pending) return;
    setState(() => _pending = true);
    _timer = Timer(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => _showSpinner = true);
    });
    try {
      await widget.onPressed();
    } finally {
      _timer?.cancel();
      if (mounted) {
        setState(() {
          _pending = false;
          _showSpinner = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(alignment: Alignment.center, children: [
      MSXCommonButton(
        _showSpinner ? '' : widget.title,
        height: 40,
        borderRadius: 999,
        textSize: 14,
        btnStyle: MSXCommonButtonStyle.gray,
        onTap: _pending ? null : _onTap,
      ),
      if (_showSpinner)
        SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: context.cvColors().textFirst)),
    ]);
  }
}
