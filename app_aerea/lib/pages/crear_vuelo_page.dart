import 'package:flutter/material.dart';
import '../services/admin_vuelo_service.dart';
import '../utils/formato.dart';

class CrearVueloPage extends StatefulWidget {
  const CrearVueloPage({super.key});

  @override
  State<CrearVueloPage> createState() => _CrearVueloPageState();
}

class _CrearVueloPageState extends State<CrearVueloPage> {
  final _formKey = GlobalKey<FormState>();

  final aerolineaCtrl = TextEditingController();
  final origenCtrl = TextEditingController();
  final destinoCtrl = TextEditingController();
  final precioCtrl = TextEditingController();
  final cantidadAsientosCtrl = TextEditingController();

  DateTime _fecha = DateTime.now().add(const Duration(days: 7));
  TimeOfDay _horaSalida = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _horaLlegada = const TimeOfDay(hour: 9, minute: 0);

  final AdminVueloService adminVueloService = AdminVueloService();

  bool guardando = false;
  String mensaje = "";
  bool exito = false;

  String get _fechaStr => Formato.dateToIso(_fecha);
  String get _horaSalidaStr => Formato.timeOfDayToStr(_horaSalida);
  String get _horaLlegadaStr => Formato.timeOfDayToStr(_horaLlegada);

  Future<void> _elegirFecha() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _fecha = picked);
  }

  Future<void> _elegirHora(bool esSalida) async {
    final inicial = esSalida ? _horaSalida : _horaLlegada;
    final picked = await showTimePicker(
      context: context,
      initialTime: inicial,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (esSalida) {
        _horaSalida = picked;
      } else {
        _horaLlegada = picked;
      }
    });
  }

  Future<void> crearVuelo() async {
    if (!_formKey.currentState!.validate()) return;

    final durMinutos = _horaLlegada.hour * 60 +
        _horaLlegada.minute -
        (_horaSalida.hour * 60 + _horaSalida.minute);
    if (durMinutos <= 0) {
      setState(() {
        exito = false;
        mensaje = "La hora de llegada debe ser posterior a la de salida.";
      });
      return;
    }

    setState(() {
      guardando = true;
      mensaje = "";
      exito = false;
    });

    try {
      final respuesta = await adminVueloService.crearVuelo(
        aerolinea: aerolineaCtrl.text.trim(),
        origen: origenCtrl.text.trim(),
        destino: destinoCtrl.text.trim(),
        fecha: _fechaStr,
        horaSalida: _horaSalidaStr,
        horaLlegada: _horaLlegadaStr,
        precio: double.parse(precioCtrl.text.trim()),
        cantidadAsientos: int.parse(cantidadAsientosCtrl.text.trim()),
      );
      final vuelo = respuesta["vuelo"];
      final asientos = (vuelo["asientos_generados"] as List).join(", ");
      setState(() {
        exito = true;
        mensaje = "Vuelo creado — ID: ${vuelo["id"]}\nAsientos: $asientos";
      });
    } catch (e) {
      setState(() {
        exito = false;
        mensaje = e.toString().replaceFirst("Exception: ", "");
      });
    } finally {
      setState(() => guardando = false);
    }
  }

  Widget _pickerFecha() {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: _elegirFecha,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: "Fecha del vuelo",
          prefixIcon: Icon(Icons.calendar_month),
        ),
        child: Text(
          Formato.fecha(_fechaStr),
          style: TextStyle(color: scheme.onSurface),
        ),
      ),
    );
  }

  Widget _pickerHora(String label, TimeOfDay value, bool esSalida) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => _elegirHora(esSalida),
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(
            esSalida ? Icons.flight_takeoff : Icons.flight_land,
          ),
        ),
        child: Text(
          Formato.timeOfDayToStr(value),
          style: TextStyle(color: scheme.onSurface),
        ),
      ),
    );
  }

  Widget _campo({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      validator: validator,
    );
  }

  @override
  void dispose() {
    aerolineaCtrl.dispose();
    origenCtrl.dispose();
    destinoCtrl.dispose();
    precioCtrl.dispose();
    cantidadAsientosCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text("Crear vuelo"),
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  Icon(Icons.flight_takeoff, size: 48, color: scheme.primary),
                  const SizedBox(height: 8),
                  Text(
                    "Nuevo vuelo",
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Los asientos se generarán automáticamente",
                    style:
                        TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                ],
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Aerolínea
                      _campo(
                        controller: aerolineaCtrl,
                        label: "Aerolínea",
                        icon: Icons.flight,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? "Ingresa la aerolínea"
                            : null,
                      ),
                      const SizedBox(height: 14),
                      // Origen / Destino
                      Row(
                        children: [
                          Expanded(
                            child: _campo(
                              controller: origenCtrl,
                              label: "Origen",
                              icon: Icons.flight_takeoff,
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? "Ingresa el origen"
                                      : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _campo(
                              controller: destinoCtrl,
                              label: "Destino",
                              icon: Icons.flight_land,
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? "Ingresa el destino"
                                      : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Fecha (picker)
                      _pickerFecha(),
                      const SizedBox(height: 14),
                      // Hora salida / llegada (pickers)
                      Row(
                        children: [
                          Expanded(
                            child: _pickerHora(
                                "Hora de salida", _horaSalida, true),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _pickerHora(
                                "Hora de llegada", _horaLlegada, false),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Precio / Cantidad asientos
                      Row(
                        children: [
                          Expanded(
                            child: _campo(
                              controller: precioCtrl,
                              label: "Precio (\$)",
                              icon: Icons.attach_money,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return "Ingresa el precio";
                                }
                                final n = double.tryParse(v.trim());
                                if (n == null || n <= 0) {
                                  return "Precio inválido";
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _campo(
                              controller: cantidadAsientosCtrl,
                              label: "Asientos",
                              icon: Icons.event_seat,
                              keyboardType: TextInputType.number,
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return "Ingresa la cantidad";
                                }
                                final n = int.tryParse(v.trim());
                                if (n == null || n < 1) {
                                  return "Cantidad inválida";
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: guardando ? null : crearVuelo,
                        icon: guardando
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.save_outlined),
                        label:
                            Text(guardando ? "Guardando..." : "Crear vuelo"),
                        style: FilledButton.styleFrom(
                            padding:
                                const EdgeInsets.symmetric(vertical: 14)),
                      ),
                      if (mensaje.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: exito
                                ? Colors.green.shade50
                                : Colors.red.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: exito
                                    ? Colors.green
                                    : Colors.red.shade300),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                exito
                                    ? Icons.check_circle_outline
                                    : Icons.error_outline,
                                color: exito
                                    ? Colors.green.shade700
                                    : Colors.red.shade700,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  mensaje,
                                  style: TextStyle(
                                    color: exito
                                        ? Colors.green.shade900
                                        : Colors.red.shade900,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (exito) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.arrow_back),
                            label: const Text("Volver a vuelos"),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
