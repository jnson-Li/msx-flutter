import 'k_line_entity.dart';

class InfoWindowEntity {
  KLineEntity? kLineEntity;
  // 滑动位置的Y轴价格
  double? crossPrice;
  bool isLeft;

  InfoWindowEntity(
    this.kLineEntity,
    this.crossPrice, {
    this.isLeft = false,
  });
}
