import 'package:flutter/material.dart';

class MSXSharkFinExpansionTile extends StatefulWidget {
  final Widget header;
  final List<Widget> children;
  final bool isExpanded;
  final Function(bool)? onExpansionChanged;

  const MSXSharkFinExpansionTile({
    Key? key,
    required this.isExpanded,
    required this.header,
    required this.children,
    this.onExpansionChanged,
  }) : super(key: key);


  @override
  State<MSXSharkFinExpansionTile> createState() => MSX_SharkFinExpansionTileState();
}

class MSX_SharkFinExpansionTileState extends State<MSXSharkFinExpansionTile> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    _isExpanded = widget.isExpanded;
    return Column(
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _isExpanded = !_isExpanded;
            });
            widget.onExpansionChanged?.call(_isExpanded);
          },
          child: Container(
            // padding: EdgeInsets.all(16.0),
            child: widget.header,
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox(width: double.infinity),
          secondChild: Column(
            children: widget.children,
          ),
          crossFadeState: _isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 200),
        ),
      ],
    );
  }
}
