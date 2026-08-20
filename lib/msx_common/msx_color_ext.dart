import 'dart:ui';

extension MSXColorExt on Color {
  String toHex() {
    return '#${value.toRadixString(16).padLeft(8, '0').toUpperCase().substring(2)}';
  }

  static Color fromHex(String hexString) {
    final buffer = StringBuffer();
    if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
    buffer.write(hexString.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }
}
