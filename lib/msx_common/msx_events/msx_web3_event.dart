class MSXWeb3SwitchEvent {
  final bool fromWeb3;
  final bool goJuPay;

  MSXWeb3SwitchEvent({required this.fromWeb3, this.goJuPay = false});
}

class MSXWeb3SendReloadEvent {
  MSXWeb3SendReloadEvent();
}
