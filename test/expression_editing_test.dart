import 'package:flutter_test/flutter_test.dart';
import 'package:nexus_calc/models/calculator_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late CalculatorModel calc;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    calc = CalculatorModel();
    await Future<void>.delayed(Duration.zero);
  });

  void press(List<String> tokens) => tokens.forEach(calc.appendToken);

  void type(String value) => press(value.split(''));

  group('Toggle sign', () {
    test('keeps the subtraction before the number', () {
      type('5-3');
      calc.toggleSign();
      expect(calc.expression, '5--3');
      expect(calc.result, '8');
      calc.toggleSign();
      expect(calc.expression, '5-3');
      expect(calc.result, '2');
    });

    test('toggles back and forth after an operator', () {
      type('5×');
      calc.toggleSign();
      expect(calc.expression, '5×-');
      calc.toggleSign();
      expect(calc.expression, '5×');
    });

    test('negates the first argument of a function', () {
      press(['abs(']);
      calc.toggleSign();
      type('4');
      expect(calc.expression, 'abs(-4');
      expect(calc.result, '4');
    });

    test('negates a fresh result', () {
      type('2+3');
      calc.evaluate();
      calc.toggleSign();
      expect(calc.expression, '-5');
    });
  });

  test('backspace over a function also drops its parenthesis', () {
    press(['sin(']);
    calc.backspace();
    expect(calc.expression, isEmpty);
    expect(calc.parenButtonLabel, '(');
  });

  group('Continuing from a result', () {
    test('postfix keys apply to the result', () {
      type('3');
      calc.evaluate();
      press(['^2']);
      expect(calc.result, '9');

      calc.evaluate();
      press(['%']);
      expect(calc.result, '0.09');
    });

    test('a negative result is squared as a whole', () {
      type('1-4');
      calc.evaluate();
      press(['^2']);
      expect(calc.expression, '(-3)^2');
      expect(calc.result, '9');
    });

    test('scientific notation is not read as Euler number', () {
      type('999999×999999');
      calc.evaluate();
      type('-999998000000');
      calc.evaluate();
      expect(calc.result, '1');
    });

    test('infinity keeps the expression editable', () {
      type('1÷0');
      calc.evaluate();
      expect(calc.result, '∞');
      type('.5');
      expect(calc.expression, '1÷0.5');
      expect(calc.result, '2');
    });
  });

  group('Memory', () {
    test('recalls large values', () {
      press(['1', '0', '^', '1', '2']);
      calc.evaluate();
      expect(calc.result, '1e+12');
      calc.memoryStore();
      calc.clear();
      calc.memoryRecall();
      type('÷10^12');
      expect(calc.result, '1');
    });

    test('keeps the precision hidden by the display', () {
      type('1÷3');
      calc.evaluate();
      calc.memoryStore();
      calc.memoryAdd();
      calc.memoryAdd();
      calc.clear();
      calc.memoryRecall();
      expect(calc.expression, '1');
    });

    test('ignores errors', () {
      press(['sqrt(', '-', '1']);
      calc.evaluate();
      expect(calc.hasError, isTrue);
      calc.memoryStore();
      expect(calc.hasMemory, isFalse);
    });
  });
}
