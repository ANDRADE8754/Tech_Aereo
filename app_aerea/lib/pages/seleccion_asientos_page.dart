import 'package:flutter/material.dart';
import '../models/asiento.dart';
import '../models/vuelo.dart';
import '../services/asiento_service.dart';
import '../widgets/asiento_boton.dart';

class SeleccionAsientosPage extends StatefulWidget {
  final Vuelo vuelo;

  const SeleccionAsientosPage({super.key, required this.vuelo});

  @override
  State<SeleccionAsientosPage> createState() => _SeleccionAsientosPageState();
}

class _SeleccionAsientosPageState extends State<SeleccionAsientosPage> {
  final AsientoService asientoService = AsientoService();

  List<Asiento> asientos = [];
  List<String> seleccionados = [];

  bool cargando = true;
  bool reservando = false;
  String mensaje = "";
  bool esConcurrencia = false;

  @override
  void initState() {
    super.initState();
    cargarAsientos();
  }

  Future<void> cargarAsientos({bool limpiarMensaje = true}) async {
    setState(() {
      cargando = true;
      if (limpiarMensaje) mensaje = "";
    });
    try {
      final data = await asientoService.listarAsientos(widget.vuelo.id);
      if (!mounted) return;
      setState(() => asientos = data);
    } catch (e) {
      if (!mounted) return;
      setState(() => mensaje = "No se pudieron cargar los asientos.");
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  void cambiarSeleccion(Asiento asiento) {
    if (!asiento.disponible) return;
    setState(() {
      if (seleccionados.contains(asiento.numeroAsiento)) {
        seleccionados.remove(asiento.numeroAsiento);
      } else {
        seleccionados.add(asiento.numeroAsiento);
      }
    });
  }

  double get total => seleccionados.length * widget.vuelo.precio;

  Future<void> reservar() async {
    if (seleccionados.isEmpty) {
      setState(() => mensaje = "Selecciona al menos un asiento.");
      return;
    }
    setState(() {
      reservando = true;
      mensaje = "";
      esConcurrencia = false;
    });
    try {
      final respuesta = await asientoService.reservarAsientos(
        vueloId: widget.vuelo.id,
        asientos: seleccionados,
      );
      final codigo = respuesta["reserva"]["codigo_reserva"];
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Reserva creada: $codigo"), backgroundColor: Colors.green),
      );
      Navigator.pop(context);
    } catch (e) {
      final textoError = e.toString();
      final bool esCon = textoError.contains("asientos ya no est") ||
          textoError.contains("No se pudo registrar la reserva");
      if (!mounted) return;
      setState(() {
        esConcurrencia = esCon;
        mensaje = esCon
            ? "Concurrencia detectada: uno o más asientos ya fueron reservados. Actualiza e intenta de nuevo."
            : "No se pudo crear la reserva. Intenta nuevamente.";
        seleccionados.clear();
        reservando = false;
      });
      await Future.delayed(const Duration(seconds: 3));
      if (!mounted) return;
      await cargarAsientos(limpiarMensaje: false);
    } finally {
      if (mounted) setState(() => reservando = false);
    }
  }

  // Agrupa los asientos por número de fila
  Map<int, Map<String, Asiento>> _agruparPorFila() {
    final Map<int, Map<String, Asiento>> filas = {};
    for (final a in asientos) {
      final letra = a.numeroAsiento.replaceAll(RegExp(r'[0-9]'), '');
      final fila = int.tryParse(a.numeroAsiento.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      filas.putIfAbsent(fila, () => {});
      filas[fila]![letra] = a;
    }
    return filas;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final vuelo = widget.vuelo;

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text("Seleccionar asientos"),
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          // Info del vuelo
          Container(
            color: scheme.primary,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.flight_takeoff, color: scheme.primary, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "${vuelo.origen} → ${vuelo.destino}",
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(vuelo.aerolinea, style: TextStyle(color: Colors.grey.shade600)),
                          Text(
                            "${vuelo.fecha}  |  ${vuelo.horaSalida} - ${vuelo.horaLlegada}",
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        "\$${vuelo.precio.toStringAsFixed(2)}",
                        style: TextStyle(fontWeight: FontWeight.bold, color: scheme.onPrimaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Mapa de asientos
          Expanded(
            child: cargando
                ? const Center(child: CircularProgressIndicator())
                : asientos.isEmpty
                    ? Center(child: Text("No hay asientos disponibles.", style: TextStyle(color: Colors.grey.shade600)))
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Column(
                          children: [
                            // Leyenda
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _chip(scheme.primaryContainer, "Disponible"),
                                  const SizedBox(width: 12),
                                  _chip(Colors.green.shade600, "Seleccionado"),
                                  const SizedBox(width: 12),
                                  _chip(Colors.red.shade300, "Reservado"),
                                ],
                              ),
                            ),

                            // Encabezado de columnas
                            _cabeceraColumnas(),

                            const SizedBox(height: 6),

                            // Filas de asientos
                            ...() {
                              final filas = _agruparPorFila().entries.toList()
                                ..sort((a, b) => a.key.compareTo(b.key));
                              return filas.map((e) => _filaAsientos(e.key, e.value)).toList();
                            }(),
                          ],
                        ),
                      ),
          ),

          // Panel inferior
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.event_seat, size: 16, color: scheme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        seleccionados.isEmpty
                            ? "Ningún asiento seleccionado"
                            : "Asientos: ${seleccionados.join(", ")}",
                        style: const TextStyle(fontWeight: FontWeight.w500),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      "\$${total.toStringAsFixed(2)}",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
                if (mensaje.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: esConcurrencia ? Colors.orange.shade50 : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: esConcurrencia ? Colors.orange.shade400 : Colors.red.shade300,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          esConcurrencia ? Icons.warning_amber : Icons.error_outline,
                          size: 18,
                          color: esConcurrencia ? Colors.orange.shade800 : Colors.red.shade700,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            mensaje,
                            style: TextStyle(
                              color: esConcurrencia ? Colors.orange.shade900 : Colors.red.shade700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: reservando ? null : reservar,
                  icon: reservando
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.check_circle_outline),
                  label: Text(reservando ? "Reservando..." : "Confirmar reserva"),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _cabeceraColumnas() {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _celdaEncabezado("A", Icons.window, scheme),
        const SizedBox(width: 6),
        _celdaEncabezado("B", Icons.airline_seat_recline_normal, scheme),
        // Pasillo
        const SizedBox(width: 32),
        _celdaEncabezado("C", Icons.airline_seat_recline_normal, scheme),
        const SizedBox(width: 6),
        _celdaEncabezado("D", Icons.window, scheme),
      ],
    );
  }

  Widget _celdaEncabezado(String letra, IconData icono, ColorScheme scheme) {
    final bool esVentana = letra == 'A' || letra == 'D';
    return SizedBox(
      width: 56,
      child: Column(
        children: [
          Icon(icono, size: 16, color: scheme.primary),
          const SizedBox(height: 2),
          Text(
            esVentana ? "Ventana" : "Pasillo",
            style: TextStyle(fontSize: 9, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
          Text(letra, style: TextStyle(fontSize: 11, color: scheme.primary, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _filaAsientos(int numFila, Map<String, Asiento> asientosFila) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Columna A
          _asientoOVacio(asientosFila['A']),
          const SizedBox(width: 6),
          // Columna B
          _asientoOVacio(asientosFila['B']),
          // Pasillo con número de fila
          SizedBox(
            width: 32,
            child: Center(
              child: Text(
                "$numFila",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          // Columna C
          _asientoOVacio(asientosFila['C']),
          const SizedBox(width: 6),
          // Columna D
          _asientoOVacio(asientosFila['D']),
        ],
      ),
    );
  }

  Widget _asientoOVacio(Asiento? asiento) {
    if (asiento == null) {
      return const SizedBox(width: 56, height: 52);
    }
    return AsientoBoton(
      asiento: asiento,
      seleccionado: seleccionados.contains(asiento.numeroAsiento),
      onTap: () => cambiarSeleccion(asiento),
    );
  }

  Widget _chip(Color color, String texto) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
        ),
        const SizedBox(width: 4),
        Text(texto, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
