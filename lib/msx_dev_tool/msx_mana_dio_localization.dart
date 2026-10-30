import 'package:flutter/widgets.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:msx/l10n/generated/l10n.dart';

/// Mana 的 Overlay 与业务 MaterialApp 是兄弟节点，不能直接从 Overlay 读取 Lt。
/// 使用宿主导航树中的本地化；导航尚未挂载时安全回退，不阻断检查器打开。
ManaDioFailureLabels msxManaDioFailureLabels(BuildContext? appContext) {
  final texts =
      appContext == null ? null : Localizations.of<Lt>(appContext, Lt);
  if (texts == null) return const ManaDioFailureLabels();
  return ManaDioFailureLabels(
    copyCurl: texts.dev_dio_copy_curl,
    copyError: texts.dev_dio_copy_error,
    category: texts.dev_dio_no_response,
    empty: texts.dev_dio_no_response_empty,
    description: texts.dev_dio_no_response_description,
  );
}
