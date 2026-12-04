/// Камера видит один и тот же штрихкод много раз в секунду.
/// Пропускаем его снова только после того, как он пропал из кадра.
class ScanGate {
  ScanGate({this.pause = const Duration(milliseconds: 1500)});

  final Duration pause;
  String? _code;
  DateTime? _seenAt;

  bool accept(String code, DateTime now) {
    final same = code == _code && now.difference(_seenAt!) < pause;
    _code = code;
    _seenAt = now;
    return !same;
  }
}
