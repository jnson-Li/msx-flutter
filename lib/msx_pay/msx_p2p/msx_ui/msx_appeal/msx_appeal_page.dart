import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';

class MSXAppealPage extends StatefulWidget {
  const MSXAppealPage({super.key, required this.orderId, required this.type});

  final String orderId;

  final String type;

  @override
  MSXAppealPageState createState() => MSXAppealPageState();
}

class MSXAppealPageState extends State<MSXAppealPage> {
  final MSXP2pRepository _otcRepository = MSXP2pRepository();

  MSXAppealTypeModel? _appealTypeModel;

  MSXAppealTypeDataModel? _selectModel;

  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _getAppealType();
  }

  void _getAppealType() {
    _otcRepository.getAppealType().then((value) {
      setState(() {
        _appealTypeModel = value;
      });
    });
  }

  void submitAppeal() {
    MSXLoading.show();
    _otcRepository
        .submitAppeal(
            orderId: widget.orderId,
            appealReason: _selectModel?.type ?? '',
            message: _controller.text.toString())
        .then((value) {
      MSXLoading.dismiss();
      if (value !=null) {
        context.popHybrid();
        MSXP2pRouters.goAppealDetailPage(context,
            orderId: widget.orderId, type: widget.type);
      }
    }).onError((error, stackTrace) => MSXLoading.dismiss());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().otc_appeal_reason,
      ),
      body: SafeArea(
        child: _getBody(context),
      ),
    );
  }

  Widget _getBody(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListView.builder(
                  itemBuilder: _itemBuilder,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: widget.type == '1'
                      ? _appealTypeModel?.jc?.length ?? 0
                      : _appealTypeModel?.uuex?.length ?? 0,
                ),
                const SizedBox(
                  height: 15,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n().otc_appeal_other_reason_tips,
                        style: context.h3().copyWith(
                            color: context.cvColors().textDisable),
                      ),
                      const SizedBox(
                        height: 12,
                      ),
                      Container(
                        height: 158,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: context.cvColors().inputBackground,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: TextField(
                            style: context.h2().copyWith(
                                color:
                                    context.cvColors().textFirst),
                            controller: _controller,
                            maxLines: null,
                            textAlign: TextAlign.start,
                            cursorColor: context.cvColors().main,
                            decoration: const InputDecoration(
                              contentPadding: EdgeInsets.all(0),
                              isCollapsed: true,
                              border: InputBorder.none,
                            )),
                      )
                    ],
                  ),
                )
              ],
            ),
          ),
        ),
        InkWell(
          onTap: () {
            if (_selectModel != null) {
              submitAppeal();
            }
          },
          child: Container(
            height: 40,
            width: double.infinity,
            alignment: Alignment.center,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
                color: _selectModel != null
                    ? context.cvColors().main
                    : context.cvColors().mainA40,
                borderRadius: BorderRadius.circular(5)),
            child: Text(
              context.l10n().submint,
              style: context.h2().copyWith(
                    color: context.cvColors().textBlack,
                    fontWeight: MSXFontWeightXT.medium2,
                  ),
            ),
          ),
        )
      ],
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    MSXAppealTypeDataModel? model;
    if (widget.type == '1') {
      model = _appealTypeModel?.jc?[index];
    } else {
      model = _appealTypeModel?.uuex?[index];
    }
    return InkWell(
      onTap: () {
        setState(() {
          _selectModel = model;
        });
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  model?.content ?? '',
                  style: context.h7(),
                ),
                Visibility(
                    visible: _selectModel?.type == model?.type,
                    child: Container(
                      alignment: Alignment.center,
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: context.cvColors().main,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ))
              ],
            ),
          ),
          Container(
            color: context.cvColors().bgStrokePrimaryLine,
            height: 1,
            margin: const EdgeInsets.only(left: 16),
            width: double.infinity,
          )
        ],
      ),
    );
  }
}
