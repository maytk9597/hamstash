import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Icons are stored as string keys, not code points.
/// Building IconData from a stored code point breaks icon tree-shaking
/// in release builds, so we map keys to const icons instead.
const Map<String, IconData> categoryIcons = {
  'food': Symbols.restaurant_rounded,
  'transport': Symbols.directions_bus_rounded,
  'shopping': Symbols.shopping_bag_rounded,
  'bills': Symbols.receipt_long_rounded,
  'home': Symbols.home_rounded,
  'health': Symbols.local_hospital_rounded,
  'entertainment': Symbols.movie_rounded,
  'education': Symbols.school_rounded,
  'travel': Symbols.flight_rounded,
  'salary': Symbols.payments_rounded,
  'gift': Symbols.card_giftcard_rounded,
  'other': Symbols.category_rounded,
};

IconData iconFor(String key) => categoryIcons[key] ?? Symbols.category_rounded;

/// Palette offered when creating a category.
const List<int> categoryColors = [
  0xFFE57373, 0xFFF06292, 0xFFBA68C8, 0xFF9575CD,
  0xFF64B5F6, 0xFF4DD0E1, 0xFF4DB6AC, 0xFF81C784,
  0xFFAED581, 0xFFFFB74D, 0xFFA1887F, 0xFF90A4AE,
];

const List<String> paymentMethods = ['cash', 'card', 'bank', 'e-money'];
