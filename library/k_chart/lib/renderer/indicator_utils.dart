import 'dart:math';

double findMaxMA(List<double> a) {
  double result = double.minPositive;
  for (double i in a) {
    result = max(result, i);
  }
  return result;
}

double findMinMA(List<double> a) {
  double result = double.maxFinite;
  for (double i in a) {
    result = min(result, i == 0 ? double.maxFinite : i);
  }
  return result;
}
