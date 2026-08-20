extension MSXAddressExt on String {
  String hideMiddle() {
    if (this.length > 14) {
      String prefix = this.substring(0, 6);
      String suffix = this.substring(this.length - 6, this.length);

      return "$prefix...$suffix";
    } else {
      return this;
    }
  }

  String hideMiddleWithCount(int startCount, int endCount) {
    if (this.length > startCount + endCount) {
      String prefix = this.substring(0, startCount);
      String suffix = this.substring(this.length - endCount, this.length);
      return "$prefix...$suffix";
    } else {
      return this;
    }
  }
}
