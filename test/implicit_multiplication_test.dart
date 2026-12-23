import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:nexus_calc/utils/expression_evaluator.dart';

void main() {
  double eval(String source) => evaluateExpression(source, degrees: true);

  test('multiplies values written side by side', () {
    expect(eval('2π'), 2 * math.pi);
    expect(eval('3(4+1)'), 15);
    expect(eval('(1+2)(3+4)'), 21);
    expect(eval('(1+2)3'), 9);
    expect(eval('2sin(30)'), closeTo(1, 1e-9));
    expect(eval('πe'), closeTo(math.pi * math.e, 1e-9));
    expect(eval('3!2'), 12);
  });

  test('has the precedence of ×', () {
    expect(eval('1÷2π'), closeTo(math.pi / 2, 1e-9));
    expect(eval('2(3)^2'), 18);
    expect(eval('10-2(3)'), 4);
  });

  test('does not swallow the constant next to a function', () {
    expect(eval('esin(90)'), closeTo(math.e, 1e-9));
    expect(eval('ee'), closeTo(math.e * math.e, 1e-9));
    expect(eval('exp(0)'), 1);
  });

  test('still rejects malformed numbers', () {
    expect(() => eval('1.2.3'), throwsFormatException);
  });
}
