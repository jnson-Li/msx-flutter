import 'dart:math';

import 'package:flutter/material.dart';
import 'package:k_chart/drawing/index.dart';
import 'package:k_chart/entity/index.dart';

/// 计算线段（start，end）在 rect 中展示的线段
Pair<Offset, Offset>? calculateSegmentsIntersect(
  Offset start,
  Offset end,
  Rect rect, {
  SegmentStyle style = SegmentStyle.normal,
}) {
  double left = rect.left;
  double right = rect.right;
  double top = rect.top;
  double bottom = rect.bottom;

  double x1 = start.dx;
  double y1 = start.dy;
  double x2 = end.dx;
  double y2 = end.dy;

  var betterStart = start;
  var betterEnd = end;

  final yDiff = y2 - y1;
  final xDiff = x2 - x1;
  if (yDiff == 0 && xDiff == 0) {
    // 点
    if (isContains(start, rect)) {
      return Pair(start, end);
    } else {
      return null;
    }
  }
  if (yDiff == 0) {
    // 横线
    if (y1 >= top && y1 <= bottom) {
      if (xDiff > 0) {
        // left -> right
        switch (style) {
          case SegmentStyle.normal:
            if (x1 < left) {
              if (x2 < left) {
                // 无交点
                return null;
              } else {
                betterStart = Offset(left, y1);
                if (x2 > right) {
                  betterEnd = Offset(right, y1);
                }
                return Pair(betterStart, betterEnd);
              }
            } else if (x1 < right) {
              if (x2 > right) {
                betterEnd = Offset(right, y1);
              }
              return Pair(betterStart, betterEnd);
            } else {
              // 无交点
              return null;
            }
          case SegmentStyle.extended:
            betterStart = Offset(left, y1);
            betterEnd = Offset(right, y1);
            return Pair(betterStart, betterEnd);
          case SegmentStyle.ray:
            if (x1 < left) {
              betterStart = Offset(left, y1);
              betterEnd = Offset(right, y1);
              return Pair(betterStart, betterEnd);
            } else if (x1 < right) {
              betterEnd = Offset(right, y1);
              return Pair(betterStart, betterEnd);
            } else {
              // 无交点
              return null;
            }
        }
      } else {
        // right -> left
        switch (style) {
          case SegmentStyle.normal:
            if (x1 > right) {
              if (x2 > right) {
                // 无交点
                return null;
              } else {
                betterStart = Offset(right, y1);
                if (x2 < left) {
                  betterEnd = Offset(left, y1);
                }
                return Pair(betterStart, betterEnd);
              }
            } else if (x1 > left) {
              if (x2 < left) {
                betterEnd = Offset(left, y1);
              }
              return Pair(betterStart, betterEnd);
            } else {
              // 无交点
              return null;
            }
          case SegmentStyle.extended:
            betterStart = Offset(right, y1);
            betterEnd = Offset(left, y1);
            return Pair(betterStart, betterEnd);
          case SegmentStyle.ray:
            if (x1 > right) {
              betterStart = Offset(right, y1);
              betterEnd = Offset(left, y1);
              return Pair(betterStart, betterEnd);
            } else if (x1 > left) {
              betterEnd = Offset(left, y1);
              return Pair(betterStart, betterEnd);
            } else {
              // 无交点
              return null;
            }
        }
      }
    } else {
      // 无交点
      return null;
    }
  }
  if (xDiff == 0) {
    // 竖线
    if (x1 >= left && x1 <= right) {
      if (yDiff > 0) {
        // top -> bottom
        switch (style) {
          case SegmentStyle.normal:
            if (y1 < top) {
              if (y2 < top) {
                // 无交点
                return null;
              } else {
                betterStart = Offset(x1, top);
                if (y2 > bottom) {
                  betterEnd = Offset(x1, bottom);
                }
                return Pair(betterStart, betterEnd);
              }
            } else if (y1 < bottom) {
              if (y2 > bottom) {
                betterEnd = Offset(x1, bottom);
              }
              return Pair(betterStart, betterEnd);
            } else {
              // 无交点
              return null;
            }
          case SegmentStyle.extended:
            betterStart = Offset(x1, top);
            betterEnd = Offset(x1, bottom);
            return Pair(betterStart, betterEnd);
          case SegmentStyle.ray:
            if (y1 < top) {
              betterStart = Offset(x1, top);
              betterEnd = Offset(x1, bottom);
              return Pair(betterStart, betterEnd);
            } else if (y1 < bottom) {
              betterEnd = Offset(x1, bottom);
              return Pair(betterStart, betterEnd);
            } else {
              // 无交点
              return null;
            }
        }
      } else {
        // bottom -> top
        switch (style) {
          case SegmentStyle.normal:
            if (y1 > bottom) {
              if (y2 > bottom) {
                // 无交点
                return null;
              } else {
                betterStart = Offset(x1, bottom);
                if (y2 < top) {
                  betterEnd = Offset(x1, top);
                }
                return Pair(betterStart, betterEnd);
              }
            } else if (y1 > top) {
              if (y2 < top) {
                betterEnd = Offset(x1, top);
              }
              return Pair(betterStart, betterEnd);
            } else {
              // 无交点
              return null;
            }
          case SegmentStyle.extended:
            betterStart = Offset(x1, bottom);
            betterEnd = Offset(x1, top);
            return Pair(betterStart, betterEnd);
          case SegmentStyle.ray:
            if (y1 > bottom) {
              betterStart = Offset(x1, bottom);
              betterEnd = Offset(x1, top);
              return Pair(betterStart, betterEnd);
            } else if (y1 > top) {
              betterEnd = Offset(x1, top);
              return Pair(betterStart, betterEnd);
            } else {
              // 无交点
              return null;
            }
        }
      }
    } else {
      // 无交点
      return null;
    }
  }

  // 线段所在直线方程为 y = kx + b
  double k = yDiff / xDiff;
  double b = y1 - k * x1;

  // 计算与左边界的交点
  double xLeft = left;
  double yLeft = k * xLeft + b;
  if (yLeft >= top && yLeft <= bottom) {
    final leftPoint = Offset(xLeft, yLeft);
    if (xDiff > 0) {
      // left -> right
      switch (style) {
        case SegmentStyle.normal:
          if (x1 < left) {
            if (x2 < left) {
              // 无交点
              return null;
            } else {
              betterStart = leftPoint;
            }
          } else if (x1 < right) {
            // 保持start
          } else {
            // 无交点
            return null;
          }
          break;
        case SegmentStyle.extended:
          betterStart = leftPoint;
          break;
        case SegmentStyle.ray:
          if (x1 < left) {
            betterStart = leftPoint;
          } else if (x1 < right) {
            // 保持start
          } else {
            // 无交点
            return null;
          }
          break;
      }
    } else {
      // right -> left
      switch (style) {
        case SegmentStyle.normal:
          if (x1 > right) {
            if (x2 > right) {
              // 无交点
              return null;
            } else if (x2 > left) {
              // 保持end
            } else {
              betterEnd = leftPoint;
            }
          } else if (x1 > left) {
            if (x2 < left) {
              betterEnd = leftPoint;
            }
          } else {
            // 无交点
            return null;
          }
          break;
        case SegmentStyle.extended:
          betterEnd = leftPoint;
          break;
        case SegmentStyle.ray:
          if (x1 > left) {
            betterEnd = leftPoint;
          } else {
            // 无交点
            return null;
          }
          break;
      }
    }
  }

  // 计算与右边界的交点
  double xRight = right;
  double yRight = k * xRight + b;
  if (yRight >= top && yRight <= bottom) {
    final rightPoint = Offset(xRight, yRight);
    if (xDiff > 0) {
      // left -> right
      switch (style) {
        case SegmentStyle.normal:
          if (x1 < left) {
            if (x2 < left) {
              // 无交点
              return null;
            } else if (x2 < right) {
              // 保持end
            } else {
              betterEnd = rightPoint;
            }
          } else if (x1 < right) {
            if (x2 > right) {
              betterEnd = rightPoint;
            }
          } else {
            // 无交点
            return null;
          }
          break;
        case SegmentStyle.extended:
          betterEnd = rightPoint;
          break;
        case SegmentStyle.ray:
          if (x1 < right) {
            betterEnd = rightPoint;
          } else {
            // 无交点
            return null;
          }
          break;
      }
    } else {
      // right -> left
      switch (style) {
        case SegmentStyle.normal:
          if (x1 > right) {
            if (x2 > right) {
              // 无交点
              return null;
            } else {
              betterStart = rightPoint;
            }
          } else if (x1 > left) {
            // 保持start
          } else {
            // 无交点
            return null;
          }
          break;
        case SegmentStyle.extended:
          betterStart = rightPoint;
          break;
        case SegmentStyle.ray:
          if (x1 > right) {
            betterStart = rightPoint;
          } else if (x1 > left) {
            // 保持start
          } else {
            // 无交点
            return null;
          }
          break;
      }
    }
  }

  // 计算与上边界的交点
  double yTop = top;
  double xTop = (yTop - b) / k;
  if (xTop >= left && xTop <= right) {
    final topPoint = Offset(xTop, yTop);
    if (yDiff > 0) {
      // top -> bottom
      switch (style) {
        case SegmentStyle.normal:
          if (y1 < top) {
            if (y2 < top) {
              // 无交点
              return null;
            } else {
              betterStart = topPoint;
            }
          } else if (y1 < bottom) {
            // 保持start
          } else {
            // 无交点
            return null;
          }
          break;
        case SegmentStyle.extended:
          betterStart = topPoint;
          break;
        case SegmentStyle.ray:
          if (y1 < top) {
            betterStart = topPoint;
          } else if (y1 < bottom) {
            // 保持start
          } else {
            // 无交点
            return null;
          }
          break;
      }
    } else {
      // bottom -> top
      switch (style) {
        case SegmentStyle.normal:
          if (y1 > bottom) {
            if (y2 > bottom) {
              // 无交点
              return null;
            } else if (y2 > top) {
              // 保持end
            } else {
              betterEnd = topPoint;
            }
          } else if (y1 > top) {
            if (y2 < top) {
              betterEnd = topPoint;
            }
          } else {
            // 无交点
            return null;
          }
          break;
        case SegmentStyle.extended:
          betterEnd = topPoint;
          break;
        case SegmentStyle.ray:
          if (y1 > top) {
            betterEnd = topPoint;
          } else {
            // 无交点
            return null;
          }
          break;
      }
    }
  }

  // 计算与下边界的交点
  double yBottom = bottom;
  double xBottom = (yBottom - b) / k;
  if (xBottom >= left && xBottom <= right) {
    final bottomPoint = Offset(xBottom, yBottom);
    if (yDiff > 0) {
      // top -> bottom
      switch (style) {
        case SegmentStyle.normal:
          if (y1 < top) {
            if (y2 < top) {
              // 无交点
              return null;
            } else if (y2 < bottom) {
              // 保持end
            } else {
              betterEnd = bottomPoint;
            }
          } else if (y1 < bottom) {
            if (y2 > bottom) {
              betterEnd = bottomPoint;
            }
          } else {
            // 无交点
            return null;
          }
          break;
        case SegmentStyle.extended:
          betterEnd = bottomPoint;
          break;
        case SegmentStyle.ray:
          if (y1 < bottom) {
            betterEnd = bottomPoint;
          } else {
            // 无交点
            return null;
          }
          break;
      }
    } else {
      // bottom -> top
      switch (style) {
        case SegmentStyle.normal:
          if (y1 > bottom) {
            if (y2 > bottom) {
              // 无交点
              return null;
            } else {
              betterStart = bottomPoint;
            }
          } else if (y1 > top) {
            // 保持start
          } else {
            // 无交点
            return null;
          }
          break;
        case SegmentStyle.extended:
          betterStart = bottomPoint;
          break;
        case SegmentStyle.ray:
          if (y1 > bottom) {
            betterStart = bottomPoint;
          } else if (y1 > top) {
            // 保持start
          } else {
            // 无交点
            return null;
          }
          break;
      }
    }
  }

  if (isContains(betterStart, rect) && isContains(betterEnd, rect)) {
    return Pair(betterStart, betterEnd);
  } else {
    return null;
  }
}

/// offset 是否包含在 rect 中（位于边线也算包含）
bool isContains(Offset offset, Rect rect) {
  return offset.dx >= rect.left &&
      offset.dx <= rect.right &&
      offset.dy >= rect.top &&
      offset.dy <= rect.bottom;
}

// 计算两点之间的距离
double getDistance(Offset p1, Offset p2) {
  double dx = p2.dx - p1.dx;
  double dy = p2.dy - p1.dy;
  return sqrt(dx * dx + dy * dy);
}

// 计算一个点到一条线段的最小距离
double getDistanceToLine(Offset point, Offset p1, Offset p2) {
  double dx = p2.dx - p1.dx;
  double dy = p2.dy - p1.dy;
  double mag = dx * dx + dy * dy;

  if (mag > 0) {
    double u = ((point.dx - p1.dx) * dx + (point.dy - p1.dy) * dy) / mag;
    if (u > 1) {
      return getDistance(point, p2);
    } else if (u > 0) {
      return getDistance(point, Offset(p1.dx + u * dx, p1.dy + u * dy));
    } else {
      return getDistance(point, p1);
    }
  } else {
    return getDistance(point, p1);
  }
}

// 计算一个点到多边形的最小距离
double getDistanceToPolygon(Offset point, List<Offset> polygon) {
  double minDistance = double.maxFinite;

  for (int i = 0; i < polygon.length; i++) {
    Offset p1 = polygon[i];
    Offset p2 = polygon[(i + 1) % polygon.length];

    double distance = getDistanceToLine(point, p1, p2);
    if (distance < minDistance) {
      minDistance = distance;
    }
  }

  return minDistance;
}

class Parallelogram {
  final Offset a, b, c, d;

  Parallelogram(this.a, this.b, this.c, this.d);
}

/// 矩形与平行四边形的重叠图形
List<Offset> getOverlappingPolygon(Rect rect, Parallelogram para) {
  List<Offset> overlappingPolygon = [];

  // 先添加矩形内部的平行四边形顶点
  final paraPoints = getParallelogramPointsInRect(para, rect);
  overlappingPolygon.addAll(paraPoints);

  // 再添加平行四边形内部的矩形顶点
  final rectPoints = getRectPointsInParallelogram(rect, para);
  overlappingPolygon.addAll(rectPoints);

  // 最后计算线段与平行四边形的交点并添加
  final intersectionPoints = getIntersectionPolygon(rect, para);
  overlappingPolygon.addAll(intersectionPoints);

  Offset? anchorPoint;
  if (paraPoints.isNotEmpty) {
    anchorPoint = paraPoints.first;
  } else if (rectPoints.isNotEmpty) {
    anchorPoint = rectPoints.first;
  } else if (intersectionPoints.isNotEmpty) {
    anchorPoint = intersectionPoints.first;
  }

  if (anchorPoint != null) {
    // 对所有顶点进行排序,确保多边形顺时针或逆时针
    overlappingPolygon.sort((a, b) => _comparePoints(a, b, anchorPoint!));
  }

  return overlappingPolygon;
}

// 在平行四边形中的矩形端点
List<Offset> getRectPointsInParallelogram(Rect rect, Parallelogram para) {
  List<Offset> points = [];
  if (_isPointInParallelogram(Offset(rect.left, rect.top), para)) {
    points.add(Offset(rect.left, rect.top));
  }
  if (_isPointInParallelogram(Offset(rect.right, rect.top), para)) {
    points.add(Offset(rect.right, rect.top));
  }
  if (_isPointInParallelogram(Offset(rect.right, rect.bottom), para)) {
    points.add(Offset(rect.right, rect.bottom));
  }
  if (_isPointInParallelogram(Offset(rect.left, rect.bottom), para)) {
    points.add(Offset(rect.left, rect.bottom));
  }
  return points;
}

// 在矩形中的平行四边形端点
List<Offset> getParallelogramPointsInRect(Parallelogram para, Rect rect) {
  List<Offset> points = [];
  if (isContains(para.a, rect)) {
    points.add(para.a);
  }
  if (isContains(para.b, rect)) {
    points.add(para.b);
  }
  if (isContains(para.c, rect)) {
    points.add(para.c);
  }
  if (isContains(para.d, rect)) {
    points.add(para.d);
  }
  return points;
}

// 计算图形交点
List<Offset> getIntersectionPolygon(Rect rect, Parallelogram para) {
  final List<Offset> intersectionPoints = [];

  // 计算平行四边形的边界与矩形的交点
  intersectionPoints.addAll(_getIntersectionPoints(para.a, para.b, rect));
  intersectionPoints.addAll(_getIntersectionPoints(para.b, para.c, rect));
  intersectionPoints.addAll(_getIntersectionPoints(para.c, para.d, rect));
  intersectionPoints.addAll(_getIntersectionPoints(para.d, para.a, rect));

  return intersectionPoints;
}

List<Offset> _getIntersectionPoints(Offset a, Offset b, Rect rect) {
  final List<Offset> intersections = [];

  // 计算线段与矩形4条边的交点
  final double x1 = (rect.top - a.dy) / (b.dy - a.dy) * (b.dx - a.dx) + a.dx;
  if (x1 >= rect.left &&
      x1 <= rect.left + rect.width &&
      _isBetween(a.dy, b.dy, rect.top)) {
    intersections.add(Offset(x1, rect.top));
  }

  final double x2 =
      (rect.top + rect.height - a.dy) / (b.dy - a.dy) * (b.dx - a.dx) + a.dx;
  if (x2 >= rect.left &&
      x2 <= rect.left + rect.width &&
      _isBetween(a.dy, b.dy, rect.top + rect.height)) {
    intersections.add(Offset(x2, rect.top + rect.height));
  }

  final double y1 = (rect.left - a.dx) / (b.dx - a.dx) * (b.dy - a.dy) + a.dy;
  if (y1 >= rect.top &&
      y1 <= rect.top + rect.height &&
      _isBetween(a.dx, b.dx, rect.left)) {
    intersections.add(Offset(rect.left, y1));
  }

  final double y2 =
      (rect.left + rect.width - a.dx) / (b.dx - a.dx) * (b.dy - a.dy) + a.dy;
  if (y2 >= rect.top &&
      y2 <= rect.top + rect.height &&
      _isBetween(a.dx, b.dx, rect.left + rect.width)) {
    intersections.add(Offset(rect.left + rect.width, y2));
  }

  return intersections;
}

bool _isBetween(double a, double b, double c) {
  return (a - c) * (b - c) <= 0;
}

bool _isPointInParallelogram(Offset point, Parallelogram para) {
  // 计算点到平行四边形各个顶点的向量
  final Offset v1 = point - para.a;
  final Offset v2 = point - para.b;
  final Offset v3 = point - para.c;
  final Offset v4 = point - para.d;

  // 计算各个向量的叉积
  final double cross1 = _crossProduct(v1, para.b - para.a);
  final double cross2 = _crossProduct(v2, para.c - para.b);
  final double cross3 = _crossProduct(v3, para.d - para.c);
  final double cross4 = _crossProduct(v4, para.a - para.d);

  // 如果所有叉积都有相同的符号,则点在平行四边形内部
  return (cross1 >= 0 && cross2 >= 0 && cross3 >= 0 && cross4 >= 0) ||
      (cross1 <= 0 && cross2 <= 0 && cross3 <= 0 && cross4 <= 0);
}

double _crossProduct(Offset a, Offset b) {
  return a.dx * b.dy - a.dy * b.dx;
}

int _comparePoints(Offset a, Offset b, Offset anchorPoint) {
  // 计算点到第一个顶点的向量
  Offset va = a - anchorPoint;
  Offset vb = b - anchorPoint;

  // 计算两个向量的叉积,用于确定顺时针还是逆时针
  double cross = _crossProduct(va, vb);
  if (cross > 0) {
    return -1; // a 在 b 的逆时针方向,a 排在前面
  } else if (cross < 0) {
    return 1; // b 在 a 的逆时针方向,b 排在前面
  } else {
    // 如果叉积为 0,则比较距离
    double distA = _distanceSquared(a, anchorPoint);
    double distB = _distanceSquared(b, anchorPoint);
    return distA.compareTo(distB);
  }
}

double _distanceSquared(Offset a, Offset b) {
  double dx = a.dx - b.dx;
  double dy = a.dy - b.dy;
  return dx * dx + dy * dy;
}

// 判断一个点是否在多边形内部
bool isPointInPolygon(Offset point, List<Offset> polygon) {
  int crossCount = 0;
  Offset lastPoint = polygon.last;

  for (Offset currentPoint in polygon) {
    if ((currentPoint.dy > point.dy) != (lastPoint.dy > point.dy)) {
      double xCross = (lastPoint.dx - currentPoint.dx) *
              (point.dy - currentPoint.dy) /
              (lastPoint.dy - currentPoint.dy) +
          currentPoint.dx;
      if (point.dx < xCross) crossCount++;
    }
    lastPoint = currentPoint;
  }

  return crossCount % 2 == 1;
}
