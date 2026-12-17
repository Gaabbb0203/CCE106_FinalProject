import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

enum EggSize {
  small('SMALL'),
  medium('MEDIUM'),
  large('LARGE'),
  xl('XL'),
  jumbo('JUMBO');

  final String label;
  const EggSize(this.label);

  static EggSize fromString(String val) {
    switch (val.toUpperCase()) {
      case 'SMALL':
        return EggSize.small;
      case 'MEDIUM':
        return EggSize.medium;
      case 'LARGE':
        return EggSize.large;
      case 'XL':
        return EggSize.xl;
      case 'JUMBO':
        return EggSize.jumbo;
      default:
        return EggSize.medium;
    }
  }
}

class Product {
  final int id;
  final String name;
  final EggSize size;
  final double pricePerTray;
  final int trayStock;

  Product({
    required this.id,
    required this.name,
    required this.size,
    required this.pricePerTray,
    required this.trayStock,
  });

  bool get isLowStock => trayStock < 20;
  bool get isMediumStock => trayStock >= 20 && trayStock < 50;
  bool get isHighStock => trayStock >= 50;

  Color get stockColor {
    if (isLowStock) return AppColors.stockLow;
    if (isMediumStock) return AppColors.stockMedium;
    return AppColors.stockHigh;
  }

  String get stockStatusLabel {
    if (isLowStock) return 'Low Stock';
    if (isMediumStock) return 'Medium Stock';
    return 'High Stock';
  }

  Product copyWith({
    int? id,
    String? name,
    EggSize? size,
    double? pricePerTray,
    int? trayStock,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      size: size ?? this.size,
      pricePerTray: pricePerTray ?? this.pricePerTray,
      trayStock: trayStock ?? this.trayStock,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'size': size.label,
      'price_per_tray': pricePerTray,
      'tray_stock': trayStock,
    };
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as int,
      name: json['name'] as String,
      size: EggSize.fromString(json['size'] as String),
      pricePerTray: (json['price_per_tray'] as num).toDouble(),
      trayStock: json['tray_stock'] as int,
    );
  }
}
