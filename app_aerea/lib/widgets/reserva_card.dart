import 'package:flutter/material.dart';
import '../models/reserva.dart';
import '../utils/formato.dart';

class ReservaCard extends StatelessWidget {
  final Reserva reserva;
  final VoidCallback onCancelar;

  const ReservaCard(
      {super.key, required this.reserva, required this.onCancelar});

  Future<void> _confirmarCancelacion(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Cancelar reserva"),
        content: Text(
            "¿Cancelar la reserva ${reserva.codigoReserva}?\nEsta acción no se puede deshacer."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("No"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Sí, cancelar"),
          ),
        ],
      ),
    );
    if (ok == true) onCancelar();
  }

  @override
  Widget build(BuildContext context) {
    final bool activa = reserva.estado == "ACTIVA";
    final scheme = Theme.of(context).colorScheme;
    final String asientosTexto =
        reserva.asientos.isEmpty ? "—" : reserva.asientos.join(", ");

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Código + estado
            Row(
              children: [
                Icon(
                  Icons.confirmation_number,
                  color: activa ? scheme.primary : Colors.grey,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    reserva.codigoReserva,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: activa ? Colors.green.shade50 : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: activa ? Colors.green : Colors.red),
                  ),
                  child: Text(
                    reserva.estado,
                    style: TextStyle(
                      color: activa
                          ? Colors.green.shade800
                          : Colors.red.shade800,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            // Ruta
            Row(
              children: [
                Icon(Icons.flight_takeoff, size: 16, color: scheme.primary),
                const SizedBox(width: 4),
                Text(
                  "${reserva.origen} → ${reserva.destino}",
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.calendar_today,
                    size: 14, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  "${Formato.fecha(reserva.fechaVuelo)}  ·  ${Formato.hora(reserva.horaSalida)}",
                  style:
                      TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
                const Spacer(),
                Icon(Icons.event_seat,
                    size: 14, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    asientosTexto,
                    style:
                        TextStyle(color: Colors.grey.shade700, fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.people, size: 14, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  "${reserva.cantidadAsientos} asiento${reserva.cantidadAsientos != 1 ? 's' : ''}",
                  style:
                      TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
                const Spacer(),
                Text(
                  "\$${reserva.total.toStringAsFixed(2)}",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
            if (activa) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmarCancelacion(context),
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text("Cancelar reserva"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
