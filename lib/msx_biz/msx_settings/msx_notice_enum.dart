enum MSXNoticeType {
  system('SYSTEM'),
  spread('SPREAD');

  final String value;

  const MSXNoticeType(this.value);
}

enum MSXNoticeChannel {
  email('EMAIL'),
  push('PUSH');

  final String value;

  const MSXNoticeChannel(this.value);
}
