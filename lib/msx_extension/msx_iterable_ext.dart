extension MSXIterableExt<E> on Iterable<E> {
  E? firstWhereOr(bool Function(E element) test, {E Function()? orElse}) {
    for (E element in this) {
      if (test(element)) return element;
    }
    if (orElse != null) return orElse();

    return null;
  }
}

extension MSXIterableNullllExt<E> on Iterable<E>? {
  bool get isEmptyOrNull => this == null || this!.isEmpty;
}

extension MSXAllExt<T> on T {
  T apply(Function(T self) f) {
    f(this);
    return this;
  }

  R let<R>(R Function(T self) f) {
    return f(this);
  }
}
