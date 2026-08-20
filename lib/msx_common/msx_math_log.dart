import 'dart:math';

double logBase(num x, num base) => log(x) / log(base);
double log2(num x) => logBase(x, 2);
double log10(num x) => logBase(x, 10);