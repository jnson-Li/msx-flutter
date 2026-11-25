import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

class MSXSpotTraderListShimmerWidget extends StatelessWidget {
  const MSXSpotTraderListShimmerWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return _shimmerWidget(context);
  }

  Widget _shimmerWidget(BuildContext context) {
    List<Widget> list = [];
    for (var i = 0; i < 10; i++) {
      list.add(getCurrentOrderWidget(context));
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn());
  }

  Widget getCurrentOrderWidget(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Stack(
        children: [
          Positioned(
              top: 0,
              right: 0,
              child: Container(
                color: context.cvColors().inputBackground,
                width: 100,
                height: 15,
              )),
          Positioned(
              bottom: 10,
              right: 0,
              child: Container(
                color: context.cvColors().inputBackground,
                width: 50,
                height: 30,
              ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                color: context.cvColors().inputBackground,
                width: 200,
                height: 15,
              ),
              const SizedBox(
                height: 10,
              ),
              Container(
                color: context.cvColors().inputBackground,
                width: 200,
                height: 15,
              ),
              const SizedBox(
                height: 10,
              ),
              Container(
                color: context.cvColors().inputBackground,
                width: 200,
                height: 15,
              ),
              const SizedBox(
                height: 10,
              ),
              Container(
                color: context.cvColors().inputBackground,
                width: double.infinity,
                height: 1,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
