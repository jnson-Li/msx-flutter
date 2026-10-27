import 'package:flutter/material.dart';
import 'package:msx/msx_widgets/msx_loading_widget.dart';

/// MSXLoading 组件使用示例
class MSXJCLoadingExample extends StatelessWidget {
  const MSXJCLoadingExample({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('加载组件示例'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '基础加载动画类型',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            // 展示各种加载类型
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              childAspectRatio: 1.0,
              children: [
                _buildLoadingTypeItem(
                  context,
                  '圆形旋转',
                  MSXJCLoadingType.circle,
                ),
                _buildLoadingTypeItem(
                  context,
                  '波浪',
                  MSXJCLoadingType.wave,
                ),
                _buildLoadingTypeItem(
                  context,
                  '双弹跳',
                  MSXJCLoadingType.doubleBounce,
                ),
                _buildLoadingTypeItem(
                  context,
                  '脉冲',
                  MSXJCLoadingType.pulse,
                ),
                _buildLoadingTypeItem(
                  context,
                  '三弹跳',
                  MSXJCLoadingType.threeBounce,
                ),
                _buildLoadingTypeItem(
                  context,
                  '渐变圆圈',
                  MSXJCLoadingType.fadingCircle,
                ),
                _buildLoadingTypeItem(
                  context,
                  '追逐点',
                  MSXJCLoadingType.chasingDots,
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              '带文本的加载动画',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const Center(
              child: MSXJCLoadingWidget(
                type: MSXJCLoadingType.circle,
                text: '加载中...',
                size: 40,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              '自定义颜色的加载动画',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  MSXJCLoadingWidget(
                    type: MSXJCLoadingType.wave,
                    size: 40,
                    color: Colors.red,
                  ),
                  MSXJCLoadingWidget(
                    type: MSXJCLoadingType.wave,
                    size: 40,
                    color: Colors.blue,
                  ),
                  MSXJCLoadingWidget(
                    type: MSXJCLoadingType.wave,
                    size: 40,
                    color: Colors.green,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              '全屏加载',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: ElevatedButton(
                onPressed: () {
                  MSXJCLoadingWidget.show(
                    context,
                    type: MSXJCLoadingType.fadingCircle,
                    text: '正在加载数据...',
                  );
                  // 3秒后自动隐藏
                  Future.delayed(const Duration(seconds: 3), () {
                    MSXJCLoadingWidget.hide();
                  });
                },
                child: const Text('显示全屏加载 (3秒后自动隐藏)'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建加载类型演示项
  Widget _buildLoadingTypeItem(
    BuildContext context,
    String title,
    MSXJCLoadingType type,
  ) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        MSXJCLoadingWidget(
          type: type,
          size: 40,
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }
} 