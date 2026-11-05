class MSXWeb3SwitchEvent {
  final bool fromWeb3;
  final bool goMSXPay;

  MSXWeb3SwitchEvent({required this.fromWeb3, this.goMSXPay = false});
}

class MSXWeb3SendReloadEvent {
  MSXWeb3SendReloadEvent();
}
