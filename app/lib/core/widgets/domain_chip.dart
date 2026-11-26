// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class DomainChip extends StatelessWidget {
  final String label;
  final Color color;

  const DomainChip({
    super.key,
    required this.label,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Chip(
      backgroundColor: color.withOpacity(0.15),
      side: BorderSide(color: color),
      label: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.bold),
      ),
    );
  }
}
