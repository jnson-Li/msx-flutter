import 'package:flutter/material.dart';

/// 登录和注册共用邮箱候选列表；限定高度，使键盘打开时仍可独立上下滚动。
class MSXEmailSuggestions extends StatelessWidget {
  const MSXEmailSuggestions({
    super.key,
    required this.email,
    required this.onSelected,
    required this.textStyle,
  });

  final String email;
  final ValueChanged<String> onSelected;
  final TextStyle textStyle;
  static const domains = [
    'gmail.com',
    'hotmail.com',
    'yahoo.com',
    '163.com',
    'qq.com',
    'outlook.com',
    'icloud.com',
  ];

  @override
  Widget build(BuildContext context) {
    final name = email.split('@').first;
    // 独立控制滚动，不继承页面主滚动控制器；拖动不收起键盘或触发候选选中。
    return SizedBox(
      height: 144,
      child: ListView.builder(
        primary: false,
        padding: EdgeInsets.zero,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
        itemCount: domains.length,
        itemBuilder: (context, index) {
          final suggestion = '$name@${domains[index]}';
          return InkWell(
            onTap: () => onSelected(suggestion),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              child: Text(suggestion, style: textStyle),
            ),
          );
        },
      ),
    );
  }
}
