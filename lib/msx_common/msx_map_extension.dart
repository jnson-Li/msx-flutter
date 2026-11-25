class MSXTriple<A, B, C> {
  const MSXTriple(this.first, this.second, this.third);

  final A first;
  final B second;
  final C third;

  @override
  String toString() => '($first, $second)';

  @override
  bool operator ==(Object other) =>
      identical(
        this, other,
      ) ||
      other is MSXTriple &&
          runtimeType == other.runtimeType &&
          first == other.first &&
          second == other.second &&
          third == other.third;

  @override
  int get hashCode => first.hashCode ^ second.hashCode ^ third.hashCode;
}
