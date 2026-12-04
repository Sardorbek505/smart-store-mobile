/// Какими суммами покупатель скорее всего заплатит: без сдачи
/// и ближайшие «круглые» купюры выше суммы чека. Всё в тенге.
List<int> quickCash(int totalTiyn) {
  final exact = (totalTiyn + 99) ~/ 100;
  int roundUp(int step) => (exact ~/ step + 1) * step;
  return <int>{
    exact,
    roundUp(1000),
    roundUp(5000),
    roundUp(10000),
    roundUp(20000),
  }.take(4).toList();
}

/// Ползунок ходит круглыми суммами, а в конце даёт ровно весь долг.
int snapAmount(double value, int max) {
  final step = max > 20000 ? 500 : 100;
  if (value >= max - step / 2) return max;
  return (value / step).round() * step;
}
