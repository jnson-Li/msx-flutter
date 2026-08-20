
import 'package:k_chart/flutter_k_chart.dart';

class NumberUtil {
  
  static String format(double n, I18nFixedNumberFormat format) {
    if (n >= 1000000000) {
      n /= 1000000000;
      return "${format(n, 2)}B";
    } else if (n >= 1000000) {
      n /= 1000000;
      return "${format(n, 2)}M";
    } else if (n >= 10000) {
      n /= 1000;
      return "${format(n, 2)}K";
    } else {
      return format(n, 4);
    }
  }

  static bool checkNotNullOrZero(double? a) {
    if (a == null || a == 0) {
      return false;
    } else if (a.abs().toStringAsFixed(4) == "0.0000") {
      return false;
    } else {
      return true;
    }
  }
}
