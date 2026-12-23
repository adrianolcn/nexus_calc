import 'dart:math' as math;

/// Evaluates the expressions typed in the calculator.
///
/// Precedence, from lowest to highest: `+ −`, `× ÷`, unary sign, `^`
/// (right-associative) and the postfix operators `!` and `%`. Values written side
/// by side are multiplied with the precedence of `×`: `2π`, `3(4+1)`, `2sin(30)`,
/// and `1÷2π` is `(1÷2)×π`. Parentheses left
/// open at the end of the input are treated as closed, so partially typed
/// expressions can feed the live result.
///
/// Throws a [FormatException] for malformed input and for operations without a
/// real result, such as `sqrt(-1)`.
double evaluateExpression(String expression, {required bool degrees}) {
  final evaluator = _Evaluator(
    expression
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-'),
    degrees: degrees,
  );
  final value = evaluator.parse();
  if (value.isNaN) throw const FormatException('Undefined result');
  return value;
}

class _Evaluator {
  _Evaluator(this._source, {required this.degrees});

  static final _number = RegExp(r'\d+(\.\d*)?|\.\d+');
  // `e` comes last so that `exp(` is not read as `e` times something.
  static final _identifier = RegExp(
    'asin|acos|atan|sin|cos|tan|sqrt|cbrt|abs|exp|log|ln|e',
  );
  // A number right after another one is a typo such as `1.2.3`, not a product.
  static final _valueStart = RegExp(r'[(πa-z]|(?<![\d.])[\d.]');

  final String _source;
  final bool degrees;
  int _position = 0;

  bool get _atEnd => _position >= _source.length;

  double parse() {
    final value = _sum();
    if (!_atEnd) {
      throw FormatException('Unexpected token', _source, _position);
    }
    return value;
  }

  bool _take(String character) {
    if (_atEnd || _source[_position] != character) return false;
    _position++;
    return true;
  }

  String? _takeMatch(RegExp pattern) {
    final match = pattern.matchAsPrefix(_source, _position);
    if (match == null) return null;
    _position = match.end;
    return match[0];
  }

  double _sum() {
    var value = _product();
    while (true) {
      if (_take('+')) {
        value += _product();
      } else if (_take('-')) {
        value -= _product();
      } else {
        return value;
      }
    }
  }

  double _product() {
    var value = _signed();
    while (true) {
      if (_take('*')) {
        value *= _signed();
      } else if (_take('/')) {
        value /= _signed();
      } else if (_valueStart.matchAsPrefix(_source, _position) != null) {
        value *= _power();
      } else {
        return value;
      }
    }
  }

  double _signed() {
    if (_take('-')) return -_signed();
    if (_take('+')) return _signed();
    return _power();
  }

  double _power() {
    final base = _postfix();
    if (!_take('^')) return base;
    return math.pow(base, _signed()).toDouble();
  }

  double _postfix() {
    var value = _primary();
    while (true) {
      if (_take('!')) {
        value = _factorial(value);
      } else if (_take('%')) {
        value /= 100;
      } else {
        return value;
      }
    }
  }

  double _primary() {
    if (_take('(')) return _group();
    if (_take('π')) return math.pi;

    final number = _takeMatch(_number);
    if (number != null) return double.parse(number);

    final name = _takeMatch(_identifier);
    if (name == 'e') return math.e;
    if (name != null && _take('(')) return _function(name, _group());

    throw FormatException('Expected a value', _source, _position);
  }

  double _group() {
    final value = _sum();
    if (!_take(')') && !_atEnd) {
      throw FormatException('Expected ")"', _source, _position);
    }
    return value;
  }

  double _function(String name, double x) {
    switch (name) {
      case 'sin':
        return _snap(math.sin(_toRadians(x)), x);
      case 'cos':
        return _snap(math.cos(_toRadians(x)), x);
      case 'tan':
        final cosine = _snap(math.cos(_toRadians(x)), x);
        if (cosine == 0) throw const FormatException('Undefined tangent');
        return _snap(math.tan(_toRadians(x)), x);
      case 'asin':
        return _fromRadians(math.asin(x));
      case 'acos':
        return _fromRadians(math.acos(x));
      case 'atan':
        return _fromRadians(math.atan(x));
      case 'ln':
        return math.log(x);
      case 'log':
        return _log10(x);
      case 'exp':
        return math.exp(x);
      case 'sqrt':
        return math.sqrt(x);
      case 'cbrt':
        return _cubeRoot(x);
      case 'abs':
        return x.abs();
      default:
        throw FormatException('Unknown function "$name"');
    }
  }

  double _toRadians(double x) => degrees ? x * math.pi / 180 : x;

  double _fromRadians(double x) => degrees ? x * 180 / math.pi : x;

  /// Removes the rounding residue of exact zeros, such as `sin(180°)`, without
  /// touching genuinely tiny results of tiny angles.
  double _snap(double result, double angle) =>
      result.abs() < 1e-15 && angle.abs() > 1e-3 ? 0 : result;

  /// `ln(x) / ln(10)` misses exact powers of ten by one ulp.
  double _log10(double x) {
    final value = math.log(x) / math.ln10;
    if (!value.isFinite) return value;
    final rounded = value.roundToDouble();
    return (value - rounded).abs() < 1e-14 * math.max(1, rounded.abs()) &&
            math.pow(10, rounded) == x
        ? rounded
        : value;
  }

  double _cubeRoot(double x) {
    final root = math.pow(x.abs(), 1 / 3).toDouble();
    final rounded = root.roundToDouble();
    final magnitude = rounded * rounded * rounded == x.abs() ? rounded : root;
    return x < 0 ? -magnitude : magnitude;
  }

  double _factorial(double x) {
    if (x < 0 || x != x.floorToDouble()) {
      throw const FormatException('Factorial needs a non-negative integer');
    }
    // 171! no longer fits in a double.
    if (x > 170) return double.infinity;
    var result = 1.0;
    for (var i = 2; i <= x; i++) {
      result *= i;
    }
    return result;
  }
}
