import 'package:dartx/dartx.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_timetable/msx_model/msx_schedule_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXScheduleItemWidget extends StatelessWidget {
  const MSXScheduleItemWidget({super.key, required this.model});

  final MSXScheduleModel model;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: context.cvColors().bgStrokePrimaryLine),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                model.time != null
                    ? DateFormat('yyyy/MM/dd HH:mm:ss').format(model.time!)
                    : '-',
                style: context.h2(),
              ),
              Visibility(
                visible: model.url.isNotNullOrEmpty &&
                    Uri.tryParse(model.url!) != null,
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon, noDark: true),
                  width: 6,
                  height: 10,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textDisable,
                      BlendMode.srcIn,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: context.cvColors().main,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  model.typeName ?? '-',
                  style: context.h4().copyWith(
                        color: context.cvColors().textIconStaticButtonText,
                        fontWeight: MSXFontWeightXT.medium,
                      ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  model.name ?? '-',
                  style: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: Text(
                  model.context ?? '-',
                  style: context.h4(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
