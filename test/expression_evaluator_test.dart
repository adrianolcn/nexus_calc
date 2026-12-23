import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:nexus_calc/utils/expression_evaluator.dart';

void main() {
  double deg(String source) => evaluateExpression(source, degrees: true);
  double rad(String source) => evaluateExpression(source, degrees: false);

  void expectClose(double actual, double expected) =>
      expect(actual, closeTo(expected, 1e-9));

  test('respects precedence and associativity', () {
    expect(deg('2+3×4'), 14);
    expect(deg('10-4-3'), 3);
    expect(deg('2^3^2'), 512);
    expect(deg('-2^2'), -4);
    expect(deg('(-2)^2'), 4);
    expect(deg('2^-1'), 0.5);
    expect(deg('5×-3'), -15);
    expect(deg('5--3'), 8);
  });

  test('closes parentheses left open', () {
    expect(deg('2×(3+4'), 14);
    expectClose(deg('sin(30'), 0.5);
  });

  test('converts the whole trig argument to radians in DEG', () {
    expectClose(deg('sin(30+60)'), 1);
    expectClose(deg('cos(2×30)'), 0.5);
    expectClose(deg('sin(asin(0.5))'), 0.5);
    expectClose(rad('sin(π/6)'), 0.5);
  });

  test('inverse trig answers in the active unit', () {
    expectClose(deg('asin(0.5)'), 30);
    expectClose(deg('acos(0)'), 90);
    expectClose(deg('atan(1)'), 45);
    expectClose(deg('90÷asin(1)'), 1);
    expectClose(rad('atan(1)'), math.pi / 4);
  });

  test('hits exact zeros and rejects undefined tangents', () {
    expect(deg('sin(180)'), 0);
    expect(deg('cos(90)'), 0);
    expect(deg('tan(180)'), 0);
    expect(() => deg('tan(90)'), throwsFormatException);
  });

  test('supports every function on the keypad', () {
    expect(deg('log(1000)'), 3);
    expectClose(deg('ln(e)'), 1);
    expectClose(deg('exp(1)'), math.e);
    expect(deg('sqrt(9)'), 3);
    expect(deg('cbrt(27)'), 3);
    expect(deg('cbrt(-8)'), -2);
    expect(deg('abs(-4)'), 4);
  });

  test('percent and factorial apply to any value', () {
    expect(deg('25%'), 0.25);
    expect(deg('(20+30)%'), 0.5);
    expect(deg('(1+2)!'), 6);
    expect(deg('0!'), 1);
    // Used to overflow the 64-bit integer range.
    expect(deg('21!'), 51090942171709440000.0);
    expect(deg('171!'), double.infinity);
  });

  test('rejects malformed input and undefined results', () {
    for (final source in ['', '2+', '2.5!', '(-3)!', 'sqrt(-1)', '0÷0',
        'ln(-1)', 'foo(1)', '1.2.3', '2)']) {
      expect(() => deg(source), throwsFormatException, reason: source);
    }
  });
}
