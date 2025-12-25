import 'package:flutter/material.dart';
import 'dart:math';

void main() {
  runApp(const Calculator());
}

class Calculator extends StatelessWidget {
  const Calculator({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calculator',
      theme: ThemeData(
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.grey,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
          iconTheme: IconThemeData(color: Colors.white),
        ),
      ),
      home: const CalculatorHomePage(),
    );
  }
}

class CalculatorHomePage extends StatefulWidget {
  const CalculatorHomePage({Key? key}) : super(key: key);

  @override
  State<CalculatorHomePage> createState() => _CalculatorHomePageState();
}

class _CalculatorHomePageState extends State<CalculatorHomePage> {
  String _expression = '0';
  String _result = '';
  String _pressedButton = '';

  final Color numberButtonColor = Colors.grey.shade300;
  final Color operatorButtonColor = Colors.orange.shade400;
  final Color pressedNumberButtonColor = Colors.grey.shade500;
  final Color pressedOperatorButtonColor = Colors.orange.shade700;

  void _onButtonPressed(String value) {
    setState(() {
      if (value == '=') {
        _calculateResult();
        _pressedButton = '';
      } else if (value == 'C') {
        _expression = '0';
        _result = '';
        _pressedButton = '';
      } else if (value == '√') {
        try {
          double val = double.parse(_getLastNumber(_expression));
          if (val < 0) {
            _result = 'Ошибка';
          } else {
            double sqrtVal = sqrt(val);
            _expression =
                _expression.substring(
                  0,
                  _expression.indexOf(_getLastNumber(_expression)),
                ) +
                sqrtVal.toString();
          }
        } catch (e) {
          _result = 'Ошибка';
        }
        _pressedButton = '√';
      } else if ('+-*/^'.contains(value)) {
        if (_expression.isNotEmpty &&
            '+-*/^'.contains(_expression[_expression.length - 1])) {
          _expression =
              _expression.substring(0, _expression.length - 1) + value;
        } else {
          _expression += value;
        }
        _pressedButton = value;
      } else if (value == '.') {
        String lastNumber = _getLastNumber(_expression);
        if (lastNumber.isNotEmpty && !lastNumber.contains('.')) {
          _expression += value;
        }
        _pressedButton = value;
      } else {
        if (_expression == '0') {
          _expression = value;
        } else {
          _expression += value;
        }
        _pressedButton = value;
      }
    });
  }

  String _getLastNumber(String expr) {
    final matches = RegExp(r'(\d+\.?\d*)$').allMatches(expr);
    if (matches.isNotEmpty) {
      return matches.last.group(0) ?? '';
    }
    return '';
  }

  void _calculateResult() {
    try {
      final res = _evaluateExpression(_expression);
      _result = res.toString();
    } catch (e) {
      _result = 'Ошибка';
    }
  }

  double _evaluateExpression(String expr) {
    if (expr.startsWith('-')) {
      expr = '0$expr';
    }
    expr = expr.replaceAllMapped(
      RegExp(r'([\+\-\*/\^])\-'),
      (match) => '${match.group(1)}0-',
    );

    List<String> tokens = [];
    String buffer = '';

    for (int i = 0; i < expr.length; i++) {
      String c = expr[i];
      if ('+-*/^'.contains(c)) {
        if (buffer.isNotEmpty) {
          tokens.add(buffer);
          buffer = '';
        }
        tokens.add(c);
      } else {
        buffer += c;
      }
    }
    if (buffer.isNotEmpty) {
      tokens.add(buffer);
    }

    for (int i = 0; i < tokens.length; i++) {
      if (tokens[i] == '^') {
        double base = double.parse(tokens[i - 1]);
        double exponent = double.parse(tokens[i + 1]);
        if (base < 0 && exponent % 1 != 0) {
          throw Exception('Комплексное число');
        }
        // if (base == 0 && exponent == 0) {
        //   throw Exception('Ноль в степени ноль');
        // }
        double powResult = pow(base, exponent).toDouble();
        tokens.removeAt(i + 1);
        tokens.removeAt(i);
        tokens[i - 1] = powResult.toString();
        i -= 1;
      }
    }

    for (int i = 0; i < tokens.length; i++) {
      if (tokens[i] == '*' || tokens[i] == '/') {
        double left = double.parse(tokens[i - 1]);
        double right = double.parse(tokens[i + 1]);
        double res;
        if (tokens[i] == '/') {
          if (right == 0) throw Exception('Деление на ноль');
          res = left / right;
        } else {
          res = left * right;
        }
        tokens.removeAt(i + 1);
        tokens.removeAt(i);
        tokens[i - 1] = res.toString();
        i -= 1;
      }
    }

    double result = double.parse(tokens[0]);
    int idx = 1;
    while (idx < tokens.length) {
      String op = tokens[idx];
      double num = double.parse(tokens[idx + 1]);
      if (op == '+') {
        result += num;
      } else if (op == '-') {
        result -= num;
      }
      idx += 2;
    }
    return result;
  }

  Widget _buildButton(String text, Color color, Color pressedColor) {
    bool isPressed = _pressedButton == text;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: isPressed ? pressedColor : color,
            padding: const EdgeInsets.all(24),
          ),
          onPressed: () => _onButtonPressed(text),
          child: Text(
            text,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Calculator')),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
            alignment: Alignment.centerRight,
            child: Text(
              _expression,
              style: const TextStyle(fontSize: 28, color: Colors.black54),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            alignment: Alignment.centerRight,
            child: Text(
              _result,
              style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
            ),
          ),
          const Divider(height: 1),
          Row(
            children: [
              _buildButton('7', numberButtonColor, pressedNumberButtonColor),
              _buildButton('8', numberButtonColor, pressedNumberButtonColor),
              _buildButton('9', numberButtonColor, pressedNumberButtonColor),
              _buildButton(
                '/',
                operatorButtonColor,
                pressedOperatorButtonColor,
              ),
            ],
          ),
          Row(
            children: [
              _buildButton('4', numberButtonColor, pressedNumberButtonColor),
              _buildButton('5', numberButtonColor, pressedNumberButtonColor),
              _buildButton('6', numberButtonColor, pressedNumberButtonColor),
              _buildButton(
                '*',
                operatorButtonColor,
                pressedOperatorButtonColor,
              ),
            ],
          ),
          Row(
            children: [
              _buildButton('1', numberButtonColor, pressedNumberButtonColor),
              _buildButton('2', numberButtonColor, pressedNumberButtonColor),
              _buildButton('3', numberButtonColor, pressedNumberButtonColor),
              _buildButton(
                '-',
                operatorButtonColor,
                pressedOperatorButtonColor,
              ),
            ],
          ),
          Row(
            children: [
              _buildButton(
                'C',
                Colors.deepOrange.shade500,
                Colors.deepOrange.shade700,
              ),
              _buildButton('0', numberButtonColor, pressedNumberButtonColor),
              _buildButton(
                '.',
                operatorButtonColor,
                pressedOperatorButtonColor,
              ),
              _buildButton(
                '+',
                operatorButtonColor,
                pressedOperatorButtonColor,
              ),
            ],
          ),
          Row(
            children: [
              _buildButton(
                '=',
                Colors.deepOrangeAccent.shade400,
                Colors.deepOrangeAccent.shade700,
              ),
              _buildButton(
                '^',
                operatorButtonColor,
                pressedOperatorButtonColor,
              ),
              _buildButton(
                '√',
                operatorButtonColor,
                pressedOperatorButtonColor,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
