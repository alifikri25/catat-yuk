import 'package:flutter/material.dart';

class Category {
  final int? id;
  final String name;
  final String iconName;
  final Color color;
  final bool isDefault;

  Category({
    this.id,
    required this.name,
    required this.iconName,
    required this.color,
    this.isDefault = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'iconName': iconName,
      'color': color.value,
      'isDefault': isDefault ? 1 : 0,
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'],
      name: map['name'],
      iconName: map['iconName'],
      color: Color(map['color']),
      isDefault: map['isDefault'] == 1,
    );
  }

  Category copyWith({
    int? id,
    String? name,
    String? iconName,
    Color? color,
    bool? isDefault,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      iconName: iconName ?? this.iconName,
      color: color ?? this.color,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  @override
  String toString() {
    return 'Category{id: $id, name: $name, iconName: $iconName, isDefault: $isDefault}';
  }

  static List<Category> getDefaultCategories() {
    return [
      Category(
        name: 'Makanan',
        iconName: 'restaurant',
        color: Colors.orange,
        isDefault: true,
      ),
      Category(
        name: 'Transportasi',
        iconName: 'directions_car',
        color: Colors.blue,
        isDefault: true,
      ),
      Category(
        name: 'Belanja',
        iconName: 'shopping_cart',
        color: Colors.green,
        isDefault: true,
      ),
      Category(
        name: 'Tagihan',
        iconName: 'receipt',
        color: Colors.red,
        isDefault: true,
      ),
      Category(
        name: 'Hiburan',
        iconName: 'movie',
        color: Colors.purple,
        isDefault: true,
      ),
      Category(
        name: 'Kesehatan',
        iconName: 'local_hospital',
        color: Colors.pink,
        isDefault: true,
      ),
      Category(
        name: 'Pendidikan',
        iconName: 'school',
        color: Colors.indigo,
        isDefault: true,
      ),
      Category(
        name: 'Lainnya',
        iconName: 'category',
        color: Colors.grey,
        isDefault: true,
      ),
    ];
  }
}
