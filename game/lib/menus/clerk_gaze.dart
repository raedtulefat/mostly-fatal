import 'dart:math';
import 'dart:ui';

/// A never-ending sequence. Time is measured in seconds of visible animation.
class ClerkGaze {
  ClerkGaze(this._random) {
    _nextLock = _wanderDuration();
  }

  final Random _random;
  static const hold = 10.0;
  // Ten seconds in every fifty on average, with no fixed cadence.
  double _wanderDuration() => 22 + _random.nextDouble() * 36;
  late double _nextLock;
  double _start = 0, _arrival = 0, _end = 0;
  Offset _from = Offset.zero, _target = Offset.zero;
  bool _locking = false;
  bool get locked => _locking && _time >= _arrival;
  double _time = 0;

  Offset sample(double seconds) {
    _time = seconds;
    while (seconds >= _end) {
      _start = _end;
      _from = _target;
      _locking = _start >= _nextLock - .18;
      if (_locking) {
        _target = Offset.zero;
        _arrival = _nextLock;
        _end = _arrival + hold;
        _nextLock = _end + _wanderDuration();
      } else {
        final angle = _random.nextDouble() * 2 * pi;
        _target = Offset.fromDirection(angle, .48 + .52 * _random.nextDouble());
        final slow = _random.nextDouble() < .18;
        final travel = slow ? .45 : .08 + .09 * _random.nextDouble();
        _end = min(
          _nextLock - .18,
          _start + travel + .35 + 3.5 * pow(_random.nextDouble(), 2),
        );
        _arrival = min(_start + travel, _end);
      }
    }
    if (seconds >= _arrival) return _target;
    final t = (seconds - _start) / (_arrival - _start);
    return Offset.lerp(_from, _target, t * t * (3 - 2 * t))!;
  }
}
