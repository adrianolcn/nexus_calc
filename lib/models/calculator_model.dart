import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/expression_evaluator.dart';

enum AngleMode { deg, rad }

class HistoryEntry {
  const HistoryEntry({
    required this.expression,
    required this.result,
    required this.timestamp,
  });

  final String expression;
  final String result;
  final DateTime timestamp;

  String toStorageString() =>
      '${timestamp.millisecondsSinceEpoch}|$expression|$result';

  static HistoryEntry? fromStorageString(String value) {
    final parts = value.split('|');
    if (parts.length < 3) return null;

    final timestamp = int.tryParse(parts.first);
    if (timestamp == null) return null;

    return HistoryEntry(
      expression: parts[1],
      result: parts.sublist(2).join('|'),
      timestamp: DateTime.fromMillisecondsSinceEpoch(timestamp),
    );
  }
}

class CalculatorModel extends ChangeNotifier {
  CalculatorModel() {
    _loadHistory();
  }

  static const _historyKey = 'nexus_history';

  String _expression = '';
  String get expression => _expression;

  String _result = '0';
  String get result => _result;

  /// Unrounded value behind [result], used when the result is reused.
  double _value = 0;

  bool _hasError = false;
  bool get hasError => _hasError;

  bool _resultFresh = false;
  bool get resultFresh => _resultFresh;

  AngleMode _angleMode = AngleMode.deg;
  AngleMode get angleMode => _angleMode;

  double _memory = 0;
  bool get hasMemory => _memory != 0;

  final List<HistoryEntry> _history = [];
  List<HistoryEntry> get history => List.unmodifiable(
        _history.reversed.toList(),
      );

  bool _secondMode = false;
  bool get secondMode => _secondMode;

  int _openParens = 0;
  String get parenButtonLabel => _openParens > 0 ? ')' : '(';

  void appendToken(String token) {
    if (_resultFresh && _continuesResult(token)) {
      final value = _toToken(_value);
      // -3 followed by ^2 means (-3)^2, not -(3^2).
      final needsParens = _bindsTighterThanSign(token) && value.startsWith('-');
      _expression = (needsParens ? '($value)' : value) + token;
      _resultFresh = false;
    } else if (_resultFresh) {
      _expression = token;
      _resultFresh = false;
    } else {
      _expression += token;
    }

    _updateParenDepthFromToken(token);
    _hasError = false;
    _evaluateLive();
    notifyListeners();
  }

  void toggleSecond() {
    _secondMode = !_secondMode;
    notifyListeners();
  }

  void toggleAngleMode() {
    _angleMode =
        _angleMode == AngleMode.deg ? AngleMode.rad : AngleMode.deg;
    _evaluateLive();
    notifyListeners();
  }

  void toggleSign() {
    if (_expression.isEmpty) {
      _expression = '-';
      _resultFresh = false;
      _evaluateLive();
      notifyListeners();
      return;
    }

    if (_resultFresh) {
      _expression = _toToken(-_value);
      _resultFresh = false;
      _evaluateLive();
      notifyListeners();
      return;
    }

    final lastNumber = RegExp(r'(\d+\.?\d*|\.\d+)$').firstMatch(_expression);
    final signPosition = lastNumber?.start ?? _expression.length;

    if (_hasUnaryMinusBefore(signPosition)) {
      _expression = _expression.replaceRange(signPosition - 1, signPosition, '');
    } else if (lastNumber != null ||
        _isOperator(_expression[_expression.length - 1]) ||
        _expression.endsWith('(')) {
      _expression = _expression.replaceRange(signPosition, signPosition, '-');
    } else {
      _expression = '-($_expression)';
    }

    _hasError = false;
    _openParens = _countOpenParens(_expression);
    _evaluateLive();
    notifyListeners();
  }

  void backspace() {
    if (_expression.isEmpty) return;

    if (_resultFresh) {
      clear();
      return;
    }

    final functionMatch = RegExp(
      r'(sin|cos|tan|asin|acos|atan|log|ln|sqrt|cbrt|abs|exp)\($',
    ).firstMatch(_expression);

    if (functionMatch != null) {
      _expression = _expression.substring(
        0,
        _expression.length - functionMatch.group(0)!.length,
      );
    } else {
      _expression = _expression.substring(0, _expression.length - 1);
    }

    _hasError = false;
    _openParens = _countOpenParens(_expression);
    _evaluateLive();
    notifyListeners();
  }

  void clear() {
    _expression = '';
    _result = '0';
    _value = 0;
    _hasError = false;
    _resultFresh = false;
    _secondMode = false;
    _openParens = 0;
    notifyListeners();
  }

  void evaluate() {
    if (_expression.isEmpty) return;

    try {
      final value = _compute(_expression);
      final resultString = _format(value);

      _history.add(
        HistoryEntry(
          expression: _expression,
          result: resultString,
          timestamp: DateTime.now(),
        ),
      );
      _saveHistory();

      _result = resultString;
      _value = value;
      _hasError = false;
      // There is nothing to continue from ∞, so keep editing the expression.
      _resultFresh = value.isFinite;
      _openParens = _resultFresh ? 0 : _countOpenParens(_expression);
      notifyListeners();
    } catch (_) {
      _result = 'Error';
      _hasError = true;
      _resultFresh = false;
      notifyListeners();
    }
  }

  void autoCloseParen() {
    if (_openParens > 0) appendToken(')');
  }

  void memoryStore() {
    if (!_hasUsableResult) return;
    _memory = _value;
    notifyListeners();
  }

  void memoryRecall() {
    appendToken(_toToken(_memory));
  }

  void memoryAdd() {
    if (!_hasUsableResult) return;
    _memory += _value;
    notifyListeners();
  }

  void memoryClear() {
    _memory = 0;
    notifyListeners();
  }

  void clearHistory() {
    _history.clear();
    _saveHistory();
    notifyListeners();
  }

  void recallHistory(HistoryEntry entry) {
    _expression = entry.expression;
    _hasError = false;
    _resultFresh = false;
    _openParens = _countOpenParens(_expression);
    _evaluateLive();
    notifyListeners();
  }

  void _evaluateLive() {
    if (_expression.isEmpty) {
      _result = '0';
      _value = 0;
      return;
    }

    try {
      final value = _compute(_expression);
      if (value.isFinite) {
        _result = _format(value);
        _value = value;
      }
    } catch (_) {
      // Mid-typing failures are expected.
    }
  }

  double _compute(String expression) => evaluateExpression(
        expression,
        degrees: _angleMode == AngleMode.deg,
      );

  String _format(double value) {
    if (value.isInfinite) return value > 0 ? '∞' : '-∞';
    if (value.isNaN) return 'Error';

    final abs = value.abs();
    if (abs != 0 && (abs >= 1e10 || abs < 1e-6)) {
      return value
          .toStringAsExponential(6)
          .replaceAll(RegExp(r'\.?0+e'), 'e');
    }

    final fixed = value.toStringAsFixed(10);
    if (fixed.contains('.')) {
      return fixed
          .replaceAll(RegExp(r'0+$'), '')
          .replaceAll(RegExp(r'\.$'), '');
    }

    return fixed;
  }

  /// Writes [value] as text the evaluator reads back. The `1.5e+12` notation is
  /// only for display: in an expression, `e` is Euler's number.
  String _toToken(double value) {
    final formatted = _format(value);
    if (!formatted.contains('e')) return formatted;

    final parts = value.toStringAsExponential().split('e');
    return '(${parts[0]}×10^${int.parse(parts[1])})';
  }

  bool get _hasUsableResult => !_hasError && _result != '∞' && _result != '-∞';

  void _updateParenDepthFromToken(String token) {
    for (final character in token.split('')) {
      if (character == '(') _openParens++;
      if (character == ')') _openParens = math.max(0, _openParens - 1);
    }
  }

  int _countOpenParens(String expression) {
    var depth = 0;
    for (final character in expression.split('')) {
      if (character == '(') depth++;
      if (character == ')') depth = math.max(0, depth - 1);
    }
    return depth;
  }

  /// Whether the character before [position] is a sign rather than a subtraction.
  bool _hasUnaryMinusBefore(int position) {
    if (position == 0 || _expression[position - 1] != '-') return false;
    if (position == 1) return true;
    final previous = _expression[position - 2];
    return previous == '(' || _isOperator(previous);
  }

  bool _continuesResult(String token) =>
      _isOperator(token) || _bindsTighterThanSign(token);

  bool _bindsTighterThanSign(String token) =>
      token.startsWith('^') || token == '!' || token == '%';

  bool _isOperator(String token) => '+-×÷*/^'.contains(token);

  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = _history
        .takeLast(100)
        .map((entry) => entry.toStorageString())
        .toList();
    await prefs.setStringList(_historyKey, encoded);
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_historyKey) ?? [];
    for (final value in stored) {
      final entry = HistoryEntry.fromStorageString(value);
      if (entry != null) _history.add(entry);
    }
    notifyListeners();
  }
}

extension _TakeLast<T> on List<T> {
  List<T> takeLast(int count) => length <= count ? this : sublist(length - count);
}
