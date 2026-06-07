import 'package:flutter/material.dart';
import '../models/asiento.dart';

class AsientoBoton extends StatelessWidget {
  final Asiento asiento;
  final bool seleccionado;
  final VoidCallback onTap;

  const AsientoBoton({
    super.key,
    required this.asiento,
    required this.seleccionado,
    required this.onTap,
  });

  bool get _esVentana {
    final letra = asiento.numeroAsiento.replaceAll(RegExp(r'[0-9]'), '');
    return letra == 'A' || letra == 'D';
  }

  @override
  Widget build(BuildContext context) {
    final Color bgColor;
    final Color textColor;

    if (asiento.reservado) {
      bgColor = Colors.red.shade300;
      textColor = Colors.white;
    } else if (seleccionado) {
      bgColor = Colors.green.shade600;
      textColor = Colors.white;
    } else {
      bgColor = Theme.of(context).colorScheme.primaryContainer;
      textColor = Theme.of(context).colorScheme.onPrimaryContainer;
    }

    return GestureDetector(
      onTap: asiento.disponible ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 56,
        height: 52,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          boxShadow: seleccionado
              ? [BoxShadow(color: Colors.green.withValues(alpha: 0.4), blurRadius: 6, offset: const Offset(0, 2))]
              : [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _esVentana ? Icons.window : Icons.airline_seat_recline_normal,
              size: 16,
              color: textColor.withValues(alpha: 0.85),
            ),
            const SizedBox(height: 2),
            Text(
              asiento.numeroAsiento,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
