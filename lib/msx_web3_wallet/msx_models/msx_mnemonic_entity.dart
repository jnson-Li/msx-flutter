class MSXMnemonicEntity {
  final String index;
  final String name;
  bool canEdit = false;
  bool isSelect = false;

  MSXMnemonicEntity(
      {required this.index,
      required this.name,
      required this.isSelect,
      this.canEdit = false});
}
