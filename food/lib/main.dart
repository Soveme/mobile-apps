import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const FoodApp());
}

class FoodApp extends StatelessWidget {
  const FoodApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Справочник продуктов',
      theme: ThemeData(
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.orange,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      home: const FoodHomePage(),
    );
  }
}

class Product {
  String id;
  String name;
  String category;
  double calories;
  double protein;
  double fat;
  double carbs;
  String description;
  List<String> benefits;
  List<String> contraindications;
  List<String> ingredients;
  bool isCustom;

  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.calories,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.description,
    required this.benefits,
    required this.contraindications,
    required this.ingredients,
    this.isCustom = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'calories': calories,
      'protein': protein,
      'fat': fat,
      'carbs': carbs,
      'description': description,
      'benefits': benefits,
      'contraindications': contraindications,
      'ingredients': ingredients,
      'isCustom': isCustom,
    };
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      category: json['category'] ?? '',
      calories: (json['calories'] as num?)?.toDouble() ?? 0.0,
      protein: (json['protein'] as num?)?.toDouble() ?? 0.0,
      fat: (json['fat'] as num?)?.toDouble() ?? 0.0,
      carbs: (json['carbs'] as num?)?.toDouble() ?? 0.0,
      description: json['description'] ?? '',
      benefits: List<String>.from(json['benefits'] ?? []),
      contraindications: List<String>.from(json['contraindications'] ?? []),
      ingredients: List<String>.from(json['ingredients'] ?? []),
      isCustom: json['isCustom'] ?? false,
    );
  }
}

class FoodHomePage extends StatefulWidget {
  const FoodHomePage({Key? key}) : super(key: key);

  @override
  State<FoodHomePage> createState() => _FoodHomePageState();
}

class _FoodHomePageState extends State<FoodHomePage> {
  late SharedPreferences _prefs;
  List<Product> _allProducts = [];
  List<Product> _filteredProducts = [];
  List<String> _favoriteIds = [];
  String _selectedCategory = 'Все';
  String _searchQuery = '';
  int _currentTab = 0;

  static const List<String> defaultCategories = [
    'Все',
    'Фрукты',
    'Овощи',
    'Мясо',
    'Молочные',
    'Рыба',
    'Зерно',
    'Сладкое',
  ];

  List<String> _categories = [...defaultCategories];

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    _prefs = await SharedPreferences.getInstance();
    await _loadFavorites();
    await _loadCustomProducts();
    _initializeDefaultProducts();
    _applyFilters();
  }

  Future<void> _loadFavorites() async {
    final String? favoritesJson = _prefs.getString('favorites');
    if (favoritesJson != null) {
      setState(() {
        _favoriteIds = List<String>.from(jsonDecode(favoritesJson));
      });
    }
  }

  Future<void> _saveFavorites() async {
    await _prefs.setString('favorites', jsonEncode(_favoriteIds));
  }

  Future<void> _loadCustomProducts() async {
    final String? customJson = _prefs.getString('customProducts');
    if (customJson != null) {
      final List<dynamic> decoded = jsonDecode(customJson);
      final customProducts = decoded.map((p) => Product.fromJson(p)).toList();
      setState(() {
        _allProducts.addAll(customProducts);
      });
    }
  }

  Future<void> _saveCustomProducts() async {
    final customProducts =
        _allProducts.where((p) => p.isCustom).toList();
    await _prefs.setString(
      'customProducts',
      jsonEncode(customProducts.map((p) => p.toJson()).toList()),
    );
  }

  void _initializeDefaultProducts() {
    _allProducts.addAll([
      Product(
        id: '1',
        name: 'Яблоко',
        category: 'Фрукты',
        calories: 52,
        protein: 0.3,
        fat: 0.2,
        carbs: 13.8,
        description: 'Сладкий и сочный фрукт, богатый витаминами',
        benefits: ['Улучшает пищеварение', 'Содержит антиоксиданты', 'Укрепляет иммунитет'],
        contraindications: ['Проблемы с желудком', 'Аллергия на пыльцу'],
        ingredients: ['Вода', 'Углеводы', 'Клетчатка', 'Витамин C'],
      ),
      Product(
        id: '2',
        name: 'Морковь',
        category: 'Овощи',
        calories: 41,
        protein: 0.9,
        fat: 0.2,
        carbs: 10.0,
        description: 'Оранжевый корнеплод, содержит бета-каротин',
        benefits: ['Улучшает зрение', 'Содержит бета-каротин', 'Низкая калорийность'],
        contraindications: ['Язва желудка', 'Аллергия на морковь'],
        ingredients: ['Бета-каротин', 'Витамин A', 'Клетчатка', 'Калий'],
      ),
      Product(
        id: '3',
        name: 'Курица (грудка)',
        category: 'Мясо',
        calories: 165,
        protein: 31.0,
        fat: 3.6,
        carbs: 0.0,
        description: 'Нежирное мясо, источник белка',
        benefits: ['Высокое содержание белка', 'Низкая калорийность', 'Легко усваивается'],
        contraindications: ['Подагра', 'Гастрит с повышенной кислотностью'],
        ingredients: ['Белок', 'Витамин B6', 'Селен', 'Фосфор'],
      ),
      Product(
        id: '4',
        name: 'Молоко коровье',
        category: 'Молочные',
        calories: 61,
        protein: 3.2,
        fat: 3.3,
        carbs: 4.8,
        description: 'Питательный напиток с кальцием',
        benefits: ['Источник кальция', 'Укрепляет кости', 'Содержит витамин D'],
        contraindications: ['Непереносимость лактозы', 'Аллергия на молоко'],
        ingredients: ['Лактоза', 'Кальций', 'Витамин D', 'Белки'],
      ),
      Product(
        id: '5',
        name: 'Лосось',
        category: 'Рыба',
        calories: 208,
        protein: 20.0,
        fat: 13.0,
        carbs: 0.0,
        description: 'Жирная рыба, содержит омега-3',
        benefits: ['Омега-3 жирные кислоты', 'Улучшает сердечное здоровье', 'Источник витамина D'],
        contraindications: ['Аллергия на рыбу', 'Нарушения свертываемости крови'],
        ingredients: ['Омега-3', 'Витамин D', 'Селен', 'Белок'],
      ),
      Product(
        id: '6',
        name: 'Рис белый',
        category: 'Зерно',
        calories: 130,
        protein: 2.7,
        fat: 0.3,
        carbs: 28.0,
        description: 'Основной углевод, легко усваивается',
        benefits: ['Источник энергии', 'Легко усваивается', 'Не содержит глютена'],
        contraindications: ['Сахарный диабет (с ограничениями)', 'Ожирение'],
        ingredients: ['Крахмал', 'Углеводы', 'Витамин B'],
      ),
      Product(
        id: '7',
        name: 'Банан',
        category: 'Фрукты',
        calories: 89,
        protein: 1.1,
        fat: 0.3,
        carbs: 23.0,
        description: 'Сладкий фрукт с калием',
        benefits: ['Источник калия', 'Улучшает настроение', 'Энергия для спорта'],
        contraindications: ['Проблемы с почками', 'Ожирение'],
        ingredients: ['Калий', 'Витамин C', 'Витамин B6', 'Клетчатка'],
      ),
      Product(
        id: '8',
        name: 'Брокколи',
        category: 'Овощи',
        calories: 34,
        protein: 2.8,
        fat: 0.4,
        carbs: 7.0,
        description: 'Зеленый крестоцветный овощ',
        benefits: ['Содержит сульфорафан', 'Противораковые свойства', 'Низкая калорийность'],
        contraindications: ['Проблемы с щитовидной железой', 'Непереносимость'],
        ingredients: ['Сульфорафан', 'Витамин C', 'Витамин K', 'Кальций'],
      ),
      Product(
        id: '9',
        name: 'Шоколад темный (85%)',
        category: 'Сладкое',
        calories: 598,
        protein: 12.0,
        fat: 43.0,
        carbs: 46.0,
        description: 'Горький шоколад с антиоксидантами',
        benefits: ['Антиоксиданты', 'Улучшает кровоток', 'Улучшает настроение'],
        contraindications: ['Ожирение', 'Кариес', 'Мигрени'],
        ingredients: ['Какао', 'Флавоноиды', 'Магний', 'Антиоксиданты'],
      ),
      Product(
        id: '10',
        name: 'Авокадо',
        category: 'Фрукты',
        calories: 160,
        protein: 2.0,
        fat: 15.0,
        carbs: 9.0,
        description: 'Фрукт с полезными жирами',
        benefits: ['Мononasycheные жиры', 'Улучшает холестерин', 'Содержит калий'],
        contraindications: ['Аллергия', 'Проблемы с желудком'],
        ingredients: ['Мононенасыщенные жиры', 'Калий', 'Витамин K', 'Клетчатка'],
      ),
      Product(
        id: '11',
        name: 'Яйцо куриное',
        category: 'Молочные',
        calories: 155,
        protein: 13.0,
        fat: 11.0,
        carbs: 1.1,
        description: 'Полноценный белок и холин',
        benefits: ['Полноценный белок', 'Холин для мозга', 'Лютеин для глаз'],
        contraindications: ['Высокий холестерин', 'Аллергия на яйца'],
        ingredients: ['Белок', 'Холестерин', 'Холин', 'Лютеин'],
      ),
      Product(
        id: '12',
        name: 'Сладкий картофель',
        category: 'Овощи',
        calories: 86,
        protein: 1.6,
        fat: 0.1,
        carbs: 20.0,
        description: 'Корнеплод с бета-каротином',
        benefits: ['Бета-каротин', 'Медленные углеводы', 'Клетчатка'],
        contraindications: ['Мочекислый диатез', 'Язва желудка'],
        ingredients: ['Бета-каротин', 'Витамин C', 'Калий', 'Клетчатка'],
      ),
    ]);
  }

  void _applyFilters() {
    setState(() {
      _filteredProducts = _allProducts.where((product) {
        bool categoryMatch = _selectedCategory == 'Все' ||
            product.category == _selectedCategory;
        bool searchMatch = product.name.toLowerCase().contains(_searchQuery.toLowerCase());
        return categoryMatch && searchMatch;
      }).toList();
    });
  }

  void _toggleFavorite(String productId) {
    setState(() {
      if (_favoriteIds.contains(productId)) {
        _favoriteIds.remove(productId);
      } else {
        _favoriteIds.add(productId);
      }
    });
    _saveFavorites();
  }

  void _deleteProduct(String productId) {
    setState(() {
      _allProducts.removeWhere((p) => p.id == productId);
      _applyFilters();
    });
    _saveCustomProducts();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Продукт удален')),
    );
  }

  List<Product> _getFavorites() {
    return _allProducts.where((p) => _favoriteIds.contains(p.id)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Справочник продуктов'),
        centerTitle: true,
      ),
      body: _currentTab == 0 ? _buildSearchTab() : _buildFavoritesTab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentTab,
        onTap: (index) => setState(() => _currentTab = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.search),
            label: 'Поиск',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite),
            label: 'Избранное',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddProductPage(
                categories: _categories,
                onAddProduct: (product) {
                  setState(() {
                    _allProducts.add(product);
                    _applyFilters();
                  });
                  _saveCustomProducts();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Продукт добавлен')),
                  );
                },
                onAddCategory: (category) {
                  setState(() {
                    if (!_categories.contains(category)) {
                      _categories.add(category);
                    }
                  });
                },
              ),
            ),
          );
        },
        backgroundColor: Colors.orange,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSearchTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            onChanged: (value) {
              _searchQuery = value;
              _applyFilters();
            },
            decoration: InputDecoration(
              hintText: 'Поиск продукта...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: _categories.map((cat) {
              bool isSelected = _selectedCategory == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isSelected ? Colors.orange : Colors.grey,
                  ),
                  onPressed: () {
                    setState(() => _selectedCategory = cat);
                    _applyFilters();
                  },
                  child: Text(
                    cat,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.black,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _filteredProducts.isEmpty
              ? const Center(
                  child: Text('Продукты не найдены'),
                )
              : ListView.builder(
                  itemCount: _filteredProducts.length,
                  itemBuilder: (context, index) {
                    final product = _filteredProducts[index];
                    final isFavorite = _favoriteIds.contains(product.id);
                    return ProductCard(
                      product: product,
                      isFavorite: isFavorite,
                      onFavoriteTap: () => _toggleFavorite(product.id),
                      onDelete: product.isCustom
                          ? () => _deleteProduct(product.id)
                          : null,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProductDetailPage(
                              product: product,
                              isFavorite: isFavorite,
                              onFavoriteTap: () => _toggleFavorite(product.id),
                              onDelete: product.isCustom
                                  ? () {
                                      _deleteProduct(product.id);
                                      Navigator.pop(context);
                                    }
                                  : null,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFavoritesTab() {
    final favorites = _getFavorites();
    return favorites.isEmpty
        ? const Center(
            child: Text('Нет избранных продуктов'),
          )
        : ListView.builder(
            itemCount: favorites.length,
            itemBuilder: (context, index) {
              final product = favorites[index];
              return ProductCard(
                product: product,
                isFavorite: true,
                onFavoriteTap: () => _toggleFavorite(product.id),
                onDelete: product.isCustom
                    ? () => _deleteProduct(product.id)
                    : null,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProductDetailPage(
                        product: product,
                        isFavorite: true,
                        onFavoriteTap: () => _toggleFavorite(product.id),
                        onDelete: product.isCustom
                            ? () {
                                _deleteProduct(product.id);
                                Navigator.pop(context);
                              }
                            : null,
                      ),
                    ),
                  );
                },
              );
            },
          );
  }
}

class ProductCard extends StatelessWidget {
  final Product product;
  final bool isFavorite;
  final VoidCallback onFavoriteTap;
  final VoidCallback? onDelete;
  final VoidCallback onTap;

  const ProductCard({
    required this.product,
    required this.isFavorite,
    required this.onFavoriteTap,
    this.onDelete,
    required this.onTap,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: product.isCustom ? Colors.purple.shade100 : Colors.orange.shade100,
          child: Text(
            product.name[0],
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        title: Row(
          children: [
            Expanded(child: Text(product.name)),
            if (product.isCustom)
              const Chip(
                label: Text('Мой', style: TextStyle(fontSize: 10)),
                backgroundColor: Colors.purple,
                labelStyle: TextStyle(color: Colors.white),
              ),
          ],
        ),
        subtitle: Text('${product.calories} ккал'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                isFavorite ? Icons.favorite : Icons.favorite_border,
                color: isFavorite ? Colors.red : Colors.grey,
              ),
              onPressed: onFavoriteTap,
            ),
            if (onDelete != null)
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}

class ProductDetailPage extends StatelessWidget {
  final Product product;
  final bool isFavorite;
  final VoidCallback onFavoriteTap;
  final VoidCallback? onDelete;

  const ProductDetailPage({
    required this.product,
    required this.isFavorite,
    required this.onFavoriteTap,
    this.onDelete,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(product.name),
        actions: [
          IconButton(
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? Colors.red : Colors.white,
            ),
            onPressed: onFavoriteTap,
          ),
          if (onDelete != null)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.white),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Удалить продукт?'),
                    content: const Text('Это действие невозможно отменить.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Отмена'),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          onDelete!();
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        child: const Text('Удалить'),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Основная информация
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Калорийность: ${product.calories.toStringAsFixed(0)} ккал на 100г',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _NutrientCard('Белки', '${product.protein.toStringAsFixed(1)}г'),
                      _NutrientCard('Жиры', '${product.fat.toStringAsFixed(1)}г'),
                      _NutrientCard('Углеводы', '${product.carbs.toStringAsFixed(1)}г'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Описание
            Text(
              'Описание',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(product.description),
            const SizedBox(height: 16),

            // Полезные свойства
            if (product.benefits.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Полезные свойства',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  ...product.benefits.map((benefit) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.green, size: 20),
                        const SizedBox(width: 8),
                        Expanded(child: Text(benefit)),
                      ],
                    ),
                  )),
                  const SizedBox(height: 16),
                ],
              ),

            // Противопоказания
            if (product.contraindications.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Противопоказания',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  ...product.contraindications.map((contra) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.warning, color: Colors.red, size: 20),
                        const SizedBox(width: 8),
                        Expanded(child: Text(contra)),
                      ],
                    ),
                  )),
                  const SizedBox(height: 16),
                ],
              ),

            // Ингредиенты
            if (product.ingredients.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Состав и компоненты',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: product.ingredients.map((ingredient) {
                      return Chip(
                        label: Text(ingredient),
                        backgroundColor: Colors.blue.shade100,
                      );
                    }).toList(),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _NutrientCard extends StatelessWidget {
  final String label;
  final String value;

  const _NutrientCard(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.orange,
          ),
        ),
        const SizedBox(height: 4),
        Text(label),
      ],
    );
  }
}

class AddProductPage extends StatefulWidget {
  final List<String> categories;
  final Function(Product) onAddProduct;
  final Function(String) onAddCategory;

  const AddProductPage({
    required this.categories,
    required this.onAddProduct,
    required this.onAddCategory,
    Key? key,
  }) : super(key: key);

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _caloriesController;
  late TextEditingController _proteinController;
  late TextEditingController _fatController;
  late TextEditingController _carbsController;
  late TextEditingController _benefitController;
  late TextEditingController _contraindicationController;
  late TextEditingController _ingredientController;
  late TextEditingController _newCategoryController;

  String? _selectedCategory;
  List<String> _benefits = [];
  List<String> _contraindications = [];
  List<String> _ingredients = [];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _descriptionController = TextEditingController();
    _caloriesController = TextEditingController();
    _proteinController = TextEditingController();
    _fatController = TextEditingController();
    _carbsController = TextEditingController();
    _benefitController = TextEditingController();
    _contraindicationController = TextEditingController();
    _ingredientController = TextEditingController();
    _newCategoryController = TextEditingController();
    _selectedCategory = widget.categories.last; // Выбираем первую непо-умолчанию категорию
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _fatController.dispose();
    _carbsController.dispose();
    _benefitController.dispose();
    _contraindicationController.dispose();
    _ingredientController.dispose();
    _newCategoryController.dispose();
    super.dispose();
  }

  void _addProduct() {
    if (_nameController.text.isEmpty || _selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заполните обязательные поля')),
      );
      return;
    }

    final product = Product(
      id: DateTime.now().toString(),
      name: _nameController.text,
      category: _selectedCategory!,
      calories: double.tryParse(_caloriesController.text) ?? 0,
      protein: double.tryParse(_proteinController.text) ?? 0,
      fat: double.tryParse(_fatController.text) ?? 0,
      carbs: double.tryParse(_carbsController.text) ?? 0,
      description: _descriptionController.text,
      benefits: _benefits,
      contraindications: _contraindications,
      ingredients: _ingredients,
      isCustom: true,
    );

    widget.onAddProduct(product);
    Navigator.pop(context);
  }

  void _showAddCategoryDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Новая категория'),
        content: TextField(
          controller: _newCategoryController,
          decoration: const InputDecoration(labelText: 'Название категории'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () {
              if (_newCategoryController.text.isNotEmpty) {
                widget.onAddCategory(_newCategoryController.text);
                setState(() {
                  _selectedCategory = _newCategoryController.text;
                });
                _newCategoryController.clear();
                Navigator.pop(context);
              }
            },
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Добавить продукт')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Название
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Название продукта *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            // Категория
            Row(
              children: [
                Expanded(
                  child: DropdownButton<String>(
                    value: _selectedCategory,
                    hint: const Text('Выберите категорию'),
                    isExpanded: true,
                    items: widget.categories
                        .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                        .toList(),
                    onChanged: (value) => setState(() => _selectedCategory = value),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _showAddCategoryDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Новая'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Описание
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Описание',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 12),

            // Питательная ценность
            const Text('Питательная ценность (на 100г):',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _caloriesController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Калории',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _proteinController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Белки (г)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _fatController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Жиры (г)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _carbsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Углеводы (г)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Полезные свойства
            const Text('Полезные свойства:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _benefitController,
                    decoration: const InputDecoration(
                      labelText: 'Добавить свойство',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    if (_benefitController.text.isNotEmpty) {
                      setState(() => _benefits.add(_benefitController.text));
                      _benefitController.clear();
                    }
                  },
                  child: const Text('Добавить'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _benefits.map((benefit) {
                return Chip(
                  label: Text(benefit),
                  onDeleted: () =>
                      setState(() => _benefits.remove(benefit)),
                  backgroundColor: Colors.green.shade100,
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Противопоказания
            const Text('Противопоказания:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _contraindicationController,
                    decoration: const InputDecoration(
                      labelText: 'Добавить противопоказание',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    if (_contraindicationController.text.isNotEmpty) {
                      setState(
                          () => _contraindications.add(_contraindicationController.text));
                      _contraindicationController.clear();
                    }
                  },
                  child: const Text('Добавить'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _contraindications.map((contra) {
                return Chip(
                  label: Text(contra),
                  onDeleted: () =>
                      setState(() => _contraindications.remove(contra)),
                  backgroundColor: Colors.red.shade100,
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Ингредиенты
            const Text('Ингредиенты/Компоненты:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ingredientController,
                    decoration: const InputDecoration(
                      labelText: 'Добавить ингредиент',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    if (_ingredientController.text.isNotEmpty) {
                      setState(() => _ingredients.add(_ingredientController.text));
                      _ingredientController.clear();
                    }
                  },
                  child: const Text('Добавить'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _ingredients.map((ingredient) {
                return Chip(
                  label: Text(ingredient),
                  onDeleted: () =>
                      setState(() => _ingredients.remove(ingredient)),
                  backgroundColor: Colors.blue.shade100,
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // Кнопка сохранения
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _addProduct,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                child: const Text(
                  'Добавить продукт',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
