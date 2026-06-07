import 'package:flutter/material.dart';
import '../models/reserva.dart';
import '../services/reservas_service.dart';
import '../widgets/reserva_card.dart';

class ReservasPage extends StatefulWidget {
  const ReservasPage({super.key});

  @override
  State<ReservasPage> createState() => _ReservasPageState();
}

class _ReservasPageState extends State<ReservasPage> {
  final ReservasService reservasService = ReservasService();
  List<Reserva> reservas = [];
  bool cargando = true;
  String mensaje = "";

  Future<void> cargar() async {
    setState(() {
      cargando = true;
      mensaje = "";
    });
    try {
      final data = await reservasService.listarMisReservas();
      setState(() => reservas = data);
    } catch (e) {
      setState(() => mensaje = e.toString());
    } finally {
      setState(() => cargando = false);
    }
  }

  Future<void> cancelar(int id) async {
    try {
      await reservasService.cancelarReserva(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Reserva cancelada"),
          backgroundColor: Colors.orange,
        ),
      );
      cargar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  void initState() {
    super.initState();
    cargar();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text("Mis reservas"),
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: cargar,
            icon: const Icon(Icons.refresh),
            tooltip: "Actualizar",
          ),
        ],
      ),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : mensaje.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.wifi_off,
                            size: 56, color: Colors.red.shade300),
                        const SizedBox(height: 12),
                        Text(
                          mensaje,
                          style: TextStyle(color: Colors.red.shade700),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: cargar,
                          icon: const Icon(Icons.refresh),
                          label: const Text("Reintentar"),
                        ),
                      ],
                    ),
                  ),
                )
              : reservas.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.confirmation_number_outlined,
                              size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text(
                            "No tienes reservas aún",
                            style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 16,
                                fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Busca vuelos y reserva tus asientos",
                            style: TextStyle(
                                color: Colors.grey.shade400, fontSize: 13),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: reservas.length,
                      itemBuilder: (context, index) => ReservaCard(
                        reserva: reservas[index],
                        onCancelar: () => cancelar(reservas[index].id),
                      ),
                    ),
    );
  }
}
