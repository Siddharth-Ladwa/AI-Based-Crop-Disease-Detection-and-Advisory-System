import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  final bool isHealthy;
  final String text;

  const StatusBadge({
    super.key,
    required this.isHealthy,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isHealthy ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE);
    final textColor = isHealthy ? const Color(0xFF2E7D32) : const Color(0xFFC62828);
    final icon = isHealthy ? Icons.check_circle_rounded : Icons.warning_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: textColor.withOpacity(0.3), width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16.0, color: textColor),
          const SizedBox(width: 6.0),
          Text(
            text,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 13.0,
            ),
          ),
        ],
      ),
    );
  }
}
