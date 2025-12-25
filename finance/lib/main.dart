import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

void main() {
  runApp(const FinanceApp());
}

class FinanceApp extends StatelessWidget {
  const FinanceApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Финансовый журнал',
      theme: ThemeData(
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.green,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      home: const FinanceHomePage(),
    );
  }
}

class Category {
  String id;
  String name;
  String type; // 'income' или 'expense'

  Category({required this.id, required this.name, required this.type});

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name, 'type': type};
  }

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? 'expense',
    );
  }
}

class Transaction {
  String id;
  String categoryId;
  String categoryName;
  String type; // 'income' или 'expense'
  double amount;
  DateTime dateTime;
  String notes;

  Transaction({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.type,
    required this.amount,
    required this.dateTime,
    required this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'type': type,
      'amount': amount,
      'dateTime': dateTime.toIso8601String(),
      'notes': notes,
    };
  }

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] ?? '',
      categoryId: json['categoryId'] ?? '',
      categoryName: json['categoryName'] ?? '',
      type: json['type'] ?? 'expense',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      dateTime: DateTime.parse(
        json['dateTime'] ?? DateTime.now().toIso8601String(),
      ),
      notes: json['notes'] ?? '',
    );
  }
}

class FinanceHomePage extends StatefulWidget {
  const FinanceHomePage({Key? key}) : super(key: key);

  @override
  State<FinanceHomePage> createState() => _FinanceHomePageState();
}

class _FinanceHomePageState extends State<FinanceHomePage> {
  late SharedPreferences _prefs;
  List<Category> _categories = [];
  List<Transaction> _transactions = [];
  String _filterPeriod = 'month'; // 'day', 'week', 'month', 'custom'
  DateTime _selectedDate = DateTime.now();
  DateTime? _customStartDate;
  DateTime? _customEndDate;
  String? _selectedCategoryFilter;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    _prefs = await SharedPreferences.getInstance();
    await _loadCategories();
    await _loadTransactions();
  }

  Future<void> _loadCategories() async {
    final String? categoriesJson = _prefs.getString('categories');
    if (categoriesJson != null) {
      final List<dynamic> decoded = jsonDecode(categoriesJson);
      setState(() {
        _categories = decoded.map((c) => Category.fromJson(c)).toList();
      });
    } else {
      _categories = [
        Category(id: '1', name: 'Зарплата', type: 'income'),
        Category(id: '2', name: 'Продукты', type: 'expense'),
      ];
      await _saveCategories();
    }
  }

  Future<void> _loadTransactions() async {
    final String? transactionsJson = _prefs.getString('transactions');
    if (transactionsJson != null) {
      final List<dynamic> decoded = jsonDecode(transactionsJson);
      setState(() {
        _transactions = decoded.map((t) => Transaction.fromJson(t)).toList();
      });
    }
  }

  Future<void> _saveCategories() async {
    final String encoded = jsonEncode(
      _categories.map((c) => c.toJson()).toList(),
    );
    await _prefs.setString('categories', encoded);
  }

  Future<void> _saveTransactions() async {
    final String encoded = jsonEncode(
      _transactions.map((t) => t.toJson()).toList(),
    );
    await _prefs.setString('transactions', encoded);
  }

  List<Transaction> _getFilteredTransactions() {
    DateTime now = DateTime.now();
    DateTime start;
    DateTime end = DateTime(now.year, now.month, now.day, 23, 59, 59);

    if (_filterPeriod == 'day') {
      start = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
      );
      end = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        23,
        59,
        59,
      );
    } else if (_filterPeriod == 'week') {
      // Неделя начинается с понедельника
      int weekStart = _selectedDate.weekday - 1; // 0 = понедельник
      start = _selectedDate.subtract(Duration(days: weekStart));
      start = DateTime(start.year, start.month, start.day);
      end = start.add(
        const Duration(days: 6, hours: 23, minutes: 59, seconds: 59),
      );
    } else if (_filterPeriod == 'month') {
      start = DateTime(_selectedDate.year, _selectedDate.month, 1);
      if (_selectedDate.month == 12) {
        end = DateTime(_selectedDate.year + 1, 1, 0, 23, 59, 59);
      } else {
        end = DateTime(
          _selectedDate.year,
          _selectedDate.month + 1,
          0,
          23,
          59,
          59,
        );
      }
    } else {
      // custom период
      if (_customStartDate == null || _customEndDate == null) {
        return [];
      }
      start = DateTime(
        _customStartDate!.year,
        _customStartDate!.month,
        _customStartDate!.day,
      );
      end = DateTime(
        _customEndDate!.year,
        _customEndDate!.month,
        _customEndDate!.day,
        23,
        59,
        59,
      );
    }

    var filtered = _transactions
        .where(
          (t) =>
              t.dateTime.isAfter(start.subtract(const Duration(seconds: 1))) &&
              t.dateTime.isBefore(end.add(const Duration(seconds: 1))),
        )
        .toList();

    // Фильтрация по категории
    if (_selectedCategoryFilter != null) {
      filtered = filtered
          .where((t) => t.categoryId == _selectedCategoryFilter)
          .toList();
    }

    return filtered;
  }

  Map<String, double> _calculateTotals() {
    final filtered = _getFilteredTransactions();
    double income = 0;
    double expense = 0;

    for (var transaction in filtered) {
      if (transaction.type == 'income') {
        income += transaction.amount;
      } else {
        expense += transaction.amount;
      }
    }

    return {'income': income, 'expense': expense};
  }

  void _addTransaction(Transaction transaction) {
    setState(() {
      _transactions.add(transaction);
    });
    _saveTransactions();
  }

  void _deleteTransaction(String id) {
    setState(() {
      _transactions.removeWhere((t) => t.id == id);
    });
    _saveTransactions();
  }

  void _addCategory(Category category) {
    setState(() {
      _categories.add(category);
    });
    _saveCategories();
  }

  void _showCustomDateRangeDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Выбрать диапазон дат'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Дата начала'),
                subtitle: Text(
                  _customStartDate != null
                      ? DateFormat('dd.MM.yyyy').format(_customStartDate!)
                      : 'Не выбрана',
                ),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _customStartDate ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) {
                    setState(() => _customStartDate = picked);
                  }
                },
              ),
              ListTile(
                title: const Text('Дата окончания'),
                subtitle: Text(
                  _customEndDate != null
                      ? DateFormat('dd.MM.yyyy').format(_customEndDate!)
                      : 'Не выбрана',
                ),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _customEndDate ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) {
                    setState(() => _customEndDate = picked);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () {
                if (_customStartDate != null && _customEndDate != null) {
                  this.setState(() {
                    _filterPeriod = 'custom';
                  });
                  Navigator.pop(context);
                }
              },
              child: const Text('Применить'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totals = _calculateTotals();
    final filtered = _getFilteredTransactions();
    final incomeCategories = _categories
        .where((c) => c.type == 'income')
        .toList();
    final expenseCategories = _categories
        .where((c) => c.type == 'expense')
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Финансовый журнал')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Фильтр по периоду
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _filterPeriod == 'day'
                            ? Colors.green
                            : Colors.grey,
                      ),
                      onPressed: () => setState(() => _filterPeriod = 'day'),
                      child: const Text('День'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _filterPeriod == 'week'
                            ? Colors.green
                            : Colors.grey,
                      ),
                      onPressed: () => setState(() => _filterPeriod = 'week'),
                      child: const Text('Неделя'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _filterPeriod == 'month'
                            ? Colors.green
                            : Colors.grey,
                      ),
                      onPressed: () => setState(() => _filterPeriod = 'month'),
                      child: const Text('Месяц'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _filterPeriod == 'custom'
                            ? Colors.green
                            : Colors.grey,
                      ),
                      onPressed: _showCustomDateRangeDialog,
                      child: const Text('Диапазон'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Выбор даты для день/неделя/месяц
              if (_filterPeriod != 'custom')
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      setState(() => _selectedDate = picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today),
                        const SizedBox(width: 8),
                        Text(DateFormat('dd.MM.yyyy').format(_selectedDate)),
                      ],
                    ),
                  ),
                )
              else if (_customStartDate != null && _customEndDate != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today),
                      const SizedBox(width: 8),
                      Text(
                        '${DateFormat('dd.MM.yyyy').format(_customStartDate!)} - ${DateFormat('dd.MM.yyyy').format(_customEndDate!)}',
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),

              // Фильтр по категории
              const Text('Фильтр по категории:'),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _selectedCategoryFilter == null
                            ? Colors.green
                            : Colors.grey,
                      ),
                      onPressed: () =>
                          setState(() => _selectedCategoryFilter = null),
                      child: const Text('Все'),
                    ),
                    const SizedBox(width: 8),
                    ...incomeCategories.map(
                      (cat) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _selectedCategoryFilter == cat.id
                                ? Colors.green
                                : Colors.grey,
                          ),
                          onPressed: () =>
                              setState(() => _selectedCategoryFilter = cat.id),
                          child: Text(cat.name),
                        ),
                      ),
                    ),
                    ...expenseCategories.map(
                      (cat) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _selectedCategoryFilter == cat.id
                                ? Colors.green
                                : Colors.grey,
                          ),
                          onPressed: () =>
                              setState(() => _selectedCategoryFilter = cat.id),
                          child: Text(cat.name),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Итоги
              Row(
                children: [
                  Expanded(
                    child: Card(
                      color: Colors.green.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Доход'),
                            Text(
                              '${totals['income']!.toStringAsFixed(2)} ₽',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Card(
                      color: Colors.red.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Расход'),
                            Text(
                              '${totals['expense']!.toStringAsFixed(2)} ₽',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.red,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Остаток
              Card(
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Остаток'),
                      Text(
                        '${(totals['income']! - totals['expense']!).toStringAsFixed(2)} ₽',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: (totals['income']! - totals['expense']!) >= 0
                              ? Colors.green
                              : Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                'Транзакции',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              // Список транзакций
              if (filtered.isEmpty)
                const Center(child: Text('Нет транзакций'))
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final transaction = filtered[index];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          transaction.type == 'income'
                              ? Icons.arrow_downward
                              : Icons.arrow_upward,
                          color: transaction.type == 'income'
                              ? Colors.green
                              : Colors.red,
                        ),
                        title: Text(transaction.categoryName),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat(
                                'dd.MM.yyyy HH:mm',
                              ).format(transaction.dateTime),
                            ),
                            if (transaction.notes.isNotEmpty)
                              Text(
                                transaction.notes,
                                style: const TextStyle(fontSize: 12),
                              ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${transaction.type == 'income' ? '+' : '-'}${transaction.amount.toStringAsFixed(2)} ₽',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: transaction.type == 'income'
                                    ? Colors.green
                                    : Colors.red,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () =>
                                  _deleteTransaction(transaction.id),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddTransactionPage(
                categories: _categories,
                onAddCategory: _addCategory,
                onAddTransaction: _addTransaction,
              ),
            ),
          );
        },
        backgroundColor: Colors.green,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class AddTransactionPage extends StatefulWidget {
  final List<Category> categories;
  final Function(Category) onAddCategory;
  final Function(Transaction) onAddTransaction;

  const AddTransactionPage({
    required this.categories,
    required this.onAddCategory,
    required this.onAddTransaction,
    Key? key,
  }) : super(key: key);

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  late TextEditingController _amountController;
  late TextEditingController _notesController;
  late TextEditingController _categoryNameController;
  String _type = 'expense';
  Category? _selectedCategory;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _notesController = TextEditingController();
    _categoryNameController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    _categoryNameController.dispose();
    super.dispose();
  }

  void _addTransaction() {
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Выберите категорию')));
      return;
    }

    if (_amountController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Введите сумму')));
      return;
    }

    // Объединяем дату и время
    final dateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    final transaction = Transaction(
      id: DateTime.now().toString(),
      categoryId: _selectedCategory!.id,
      categoryName: _selectedCategory!.name,
      type: _type,
      amount: double.parse(_amountController.text),
      dateTime: dateTime,
      notes: _notesController.text,
    );

    widget.onAddTransaction(transaction);
    Navigator.pop(context);
  }

  void _addNewCategory() {
    if (_categoryNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите название категории')),
      );
      return;
    }

    final newCategory = Category(
      id: DateTime.now().toString(),
      name: _categoryNameController.text,
      type: _type,
    );

    widget.onAddCategory(newCategory);
    setState(() {
      _selectedCategory = newCategory;
      _categoryNameController.clear();
    });
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final filteredCategories = widget.categories
        .where((c) => c.type == _type)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Добавить транзакцию')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Тип транзакции
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _type == 'income'
                          ? Colors.green
                          : Colors.grey,
                    ),
                    onPressed: () {
                      setState(() {
                        _type = 'income';
                        _selectedCategory = null;
                      });
                    },
                    child: const Text('Доход'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _type == 'expense'
                          ? Colors.red
                          : Colors.grey,
                    ),
                    onPressed: () {
                      setState(() {
                        _type = 'expense';
                        _selectedCategory = null;
                      });
                    },
                    child: const Text('Расход'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Категория
            const Text('Категория'),
            const SizedBox(height: 8),
            DropdownButton<Category>(
              value: _selectedCategory,
              hint: const Text('Выберите категорию'),
              isExpanded: true,
              items: filteredCategories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                  .toList(),
              onChanged: (value) {
                setState(() => _selectedCategory = value);
              },
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Добавить новую категорию'),
                    content: TextField(
                      controller: _categoryNameController,
                      decoration: const InputDecoration(
                        labelText: 'Название категории',
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Отмена'),
                      ),
                      ElevatedButton(
                        onPressed: _addNewCategory,
                        child: const Text('Добавить'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Новая категория'),
            ),
            const SizedBox(height: 16),

            // Сумма
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Сумма',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // Дата
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
                if (picked != null) {
                  setState(() => _selectedDate = picked);
                }
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today),
                    const SizedBox(width: 8),
                    Text(DateFormat('dd.MM.yyyy').format(_selectedDate)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Время
            InkWell(
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: _selectedTime,
                );
                if (picked != null) {
                  setState(() => _selectedTime = picked);
                }
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.access_time),
                    const SizedBox(width: 8),
                    Text(
                      '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Примечание
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Примечание',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 24),

            // Кнопка сохранения
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _addTransaction,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                child: const Text(
                  'Добавить',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
