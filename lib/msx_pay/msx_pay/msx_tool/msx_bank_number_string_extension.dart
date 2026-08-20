extension MSXBankNumberStringExtension on String? {
  String? asBankNumberFormat({int groupSize = 4, String separator = ' '}) {
    final input = this;
    if (input == null || input.isEmpty) return input;
    // 保留字母和数字
    final clean = input.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final buffer = StringBuffer();

    for (int i = 0; i < clean.length; i++) {
      buffer.write(clean[i]);
      if ((i + 1) % groupSize == 0 && i + 1 != clean.length) {
        buffer.write(separator);
      }
    }
    return buffer.toString();
  }
}
