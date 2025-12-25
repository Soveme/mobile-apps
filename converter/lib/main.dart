import 'package:flutter/material.dart';

void main() {
  runApp(const Converter());
}

class Converter extends StatelessWidget {
  const Converter({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Converter',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.white,
        textTheme: const TextTheme(
          titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
          bodyMedium: TextStyle(fontSize: 18),
          titleMedium: TextStyle(fontSize: 16, color: Colors.black87),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(80, 60),
            textStyle: const TextStyle(fontSize: 22),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
      home: const UnitsListPage(),
    );
  }
}

class UnitsListPage extends StatelessWidget {
  const UnitsListPage({Key? key}) : super(key: key);

  static final Map<String, IconData> categories = {
    'Длина': Icons.straighten,
    'Масса': Icons.fitness_center,
    'Температура': Icons.thermostat_outlined,
    'Валюта': Icons.monetization_on,
    'Площадь': Icons.square_foot,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Converter')),
      body: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 12),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final category = categories.keys.elementAt(index);
          final icon = categories[category];
          return ListTile(
            leading: Icon(icon, color: Colors.blue),
            title: Text(
              category,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => UnitConversionPage(category: category),
                ),
              );
            },
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          );
        },
      ),
    );
  }
}

class UnitConversionPage extends StatefulWidget {
  final String category;
  const UnitConversionPage({required this.category, Key? key})
    : super(key: key);

  @override
  State<UnitConversionPage> createState() => _UnitConversionPageState();
}

class _UnitConversionPageState extends State<UnitConversionPage> {
  late List<String> units;
  late Map<String, double> conversionRates;

  late String fromUnit;
  late String toUnit;
  String inputValue = '0';
  String resultValue = '';

  @override
  void initState() {
    super.initState();
    _configureUnits();
    fromUnit = units[0];
    toUnit = units.length > 1 ? units[1] : units[0];
    _calculate();
  }

  void _configureUnits() {
    switch (widget.category) {
      case 'Длина':
        units = ['Сантиметр', 'Метр', 'Километр', 'Дюйм'];
        conversionRates = {
          'Сантиметр': 0.01,
          'Метр': 1.0,
          'Километр': 1000.0,
          'Дюйм': 0.0254,
        };
        break;
      case 'Масса':
        units = ['Грамм', 'Килограмм', 'Фунт'];
        conversionRates = {'Грамм': 1.0, 'Килограмм': 1000.0, 'Фунт': 453.592};
        break;
      case 'Температура':
        units = ['Цельсий', 'Фаренгейт', 'Кельвин'];
        conversionRates = {};
        break;
      case 'Валюта':
        units = ['USD', 'EUR', 'RUB'];
        conversionRates = {'USD': 1.0, 'EUR': 1.05, 'RUB': 0.013};
        break;
      case 'Площадь':
        units = ['Квадратный метр', 'Гектар', 'Акр'];
        conversionRates = {
          'Квадратный метр': 1.0,
          'Гектар': 10000.0,
          'Акр': 4046.86,
        };
        break;
      default:
        units = ['Ед1', 'Ед2', 'Ед3'];
        conversionRates = {'Ед1': 1, 'Ед2': 1, 'Ед3': 1};
    }
  }

  void _calculate() {
    if (inputValue.isEmpty) {
      setState(() {
        resultValue = '';
      });
      return;
    }

    try {
      double input = double.parse(inputValue);

      if (widget.category == 'Температура') {
        double celsius;
        switch (fromUnit) {
          case 'Цельсий':
            celsius = input;
            break;
          case 'Фаренгейт':
            celsius = (input - 32) * 5 / 9;
            break;
          case 'Кельвин':
            celsius = input - 273.15;
            break;
          default:
            celsius = input;
        }

        double output;
        switch (toUnit) {
          case 'Цельсий':
            output = celsius;
            break;
          case 'Фаренгейт':
            output = celsius * 9 / 5 + 32;
            break;
          case 'Кельвин':
            output = celsius + 273.15;
            break;
          default:
            output = celsius;
        }

        setState(() {
          resultValue = output.toStringAsFixed(4);
        });
        return;
      }

      if (widget.category == 'Площадь' && input < 0) {
        setState(() {
          resultValue = "Ошибка: отрицательное значение";
        });
        return;
      }

      double baseValue = input * (conversionRates[fromUnit] ?? 1.0);
      double convertedValue = baseValue / (conversionRates[toUnit] ?? 1.0);

      setState(() {
        resultValue = convertedValue.toStringAsFixed(4);
      });
    } catch (e) {
      setState(() {
        resultValue = "Ошибка";
      });
    }
  }

  void _onDigitPressed(String digit) {
    setState(() {
      if (digit == '.' && inputValue.contains('.')) return;

      if (digit == '-') {
        if (inputValue.startsWith('-')) {
          // если минус есть, убираем его (чтобы сменить знак)
          inputValue = inputValue.substring(1);
        } else {
          inputValue = '-' + inputValue;
        }
        _calculate();
        return;
      }

      if (inputValue == '0') {
        inputValue = digit;
      } else if (inputValue == '-0') {
        inputValue = '-' + digit;
      } else {
        inputValue += digit;
      }
    });
    _calculate();
  }

  void _onClear() {
    setState(() {
      inputValue = '0';
      resultValue = '';
    });
  }

  void _swapUnits() {
    setState(() {
      final temp = fromUnit;
      fromUnit = toUnit;
      toUnit = temp;
    });
    _calculate();
  }

  Widget _buildDropdown(String currentValue, ValueChanged<String?> onChanged) {
    return DropdownButton<String>(
      value: currentValue,
      items: units
          .map((unit) => DropdownMenuItem(value: unit, child: Text(unit)))
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildInputDisplay() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Ввод: $inputValue',
        style: Theme.of(context).textTheme.titleLarge,
        textAlign: TextAlign.right,
      ),
    );
  }

  Widget _buildResultDisplay() {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Результат: $resultValue',
        style: Theme.of(
          context,
        ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        textAlign: TextAlign.right,
      ),
    );
  }

  Widget _buildDigitButton(String digit) {
    return ElevatedButton(
      onPressed: () => _onDigitPressed(digit),
      child: Text(digit),
    );
  }

  Widget _buildClearButton() {
    return ElevatedButton(
      onPressed: _onClear,
      style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade300),
      child: const Text('C'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.category} конвертер')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildDropdown(fromUnit, (value) {
                  if (value != null) {
                    setState(() => fromUnit = value);
                    _calculate();
                  }
                }),
                IconButton(
                  icon: const Icon(Icons.swap_horiz, size: 32),
                  tooltip: 'Поменять местами',
                  onPressed: _swapUnits,
                ),
                _buildDropdown(toUnit, (value) {
                  if (value != null) {
                    setState(() => toUnit = value);
                    _calculate();
                  }
                }),
              ],
            ),
            const SizedBox(height: 20),
            _buildInputDisplay(),
            _buildResultDisplay(),
            const SizedBox(height: 30),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (var i = 1; i <= 3; i++)
                      _buildDigitButton(i.toString()),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (var i = 4; i <= 6; i++)
                      _buildDigitButton(i.toString()),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (var i = 7; i <= 9; i++)
                      _buildDigitButton(i.toString()),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildDigitButton('.'),
                    _buildDigitButton('0'),
                    _buildDigitButton('-'),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [_buildClearButton()],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
