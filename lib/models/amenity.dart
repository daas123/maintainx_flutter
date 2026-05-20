import 'package:flutter/material.dart';

class Amenity {
  final String id;
  final String name;
  final IconData icon;
  final String priceText;
  final double priceValue;
  final String description;
  final String availabilityStatus; // 'Available', 'Fully Booked', 'Maintenance'

  Amenity({
    required this.id,
    required this.name,
    required this.icon,
    required this.priceText,
    required this.priceValue,
    required this.description,
    required this.availabilityStatus,
  });

  Amenity copyWith({
    String? id,
    String? name,
    IconData? icon,
    String? priceText,
    double? priceValue,
    String? description,
    String? availabilityStatus,
  }) {
    return Amenity(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      priceText: priceText ?? this.priceText,
      priceValue: priceValue ?? this.priceValue,
      description: description ?? this.description,
      availabilityStatus: availabilityStatus ?? this.availabilityStatus,
    );
  }
}
