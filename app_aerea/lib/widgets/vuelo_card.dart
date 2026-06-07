import 'package:flutter/material.dart';
import '../models/vuelo.dart';
import '../utils/formato.dart';

class VueloCard extends StatelessWidget {
  final Vuelo vuelo;
  final VoidCallback onReservar;

  const VueloCard({super.key, required this.vuelo, required this.onReservar});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final int disponibles = vuelo.asientosDisponibles;
    final Color colorDisponibles = disponibles == 0
        ? Colors.grey
        : (disponibles <= 3 ? Colors.orange : Colors.green);

    final String horaSalida = Formato.hora(vuelo.horaSalida);
    final String horaLlegada = Formato.hora(vuelo.horaLlegada);
    final String duracion = Formato.duracion(vuelo.horaSalida, vuelo.horaLlegada);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: disponibles > 0 ? onReservar : null,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ruta + precio
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            vuelo.origen,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Icon(Icons.flight,
                              color: scheme.primary, size: 20),
                        ),
                        Flexible(
                          child: Text(
                            vuelo.destino,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      "\$${vuelo.precio.toStringAsFixed(2)}",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: scheme.onPrimaryContainer,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 10),
              // Aerolínea
              Row(
                children: [
                  Icon(Icons.airlines, size: 15, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      vuelo.aerolinea,
                      style: TextStyle(color: Colors.grey.shade700),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // Horario + duración
              Row(
                children: [
                  Icon(Icons.schedule, size: 15, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text(
                    "$horaSalida  →  $horaLlegada",
                    style: TextStyle(
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w500),
                  ),
                  if (duracion.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: scheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        duracion,
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSecondaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              // Fecha y disponibilidad
              Row(
                children: [
                  Icon(Icons.calendar_today,
                      size: 14, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text(
                    Formato.fecha(vuelo.fecha),
                    style: TextStyle(
                        color: Colors.grey.shade700, fontSize: 13),
                  ),
                  const Spacer(),
                  Icon(Icons.event_seat, size: 14, color: colorDisponibles),
                  const SizedBox(width: 4),
                  Text(
                    disponibles == 0
                        ? "Agotado"
                        : "$disponibles disponibles",
                    style: TextStyle(
                      color: colorDisponibles,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: disponibles > 0 ? onReservar : null,
                  icon: const Icon(Icons.confirmation_number_outlined,
                      size: 18),
                  label: Text(disponibles > 0
                      ? "Seleccionar asientos"
                      : "Sin disponibilidad"),
                  style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 11)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
