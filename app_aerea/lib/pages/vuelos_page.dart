import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../models/vuelo.dart';
import '../services/vuelos_service.dart';
import '../utils/formato.dart';
import '../widgets/vuelo_card.dart';
import 'login_page.dart';
import 'reservas_page.dart';
import 'seleccion_asientos_page.dart';
import 'crear_vuelo_page.dart';

class VuelosPage extends StatefulWidget {
  const VuelosPage({super.key});

  @override
  State<VuelosPage> createState() => _VuelosPageState();
}

class _VuelosPageState extends State<VuelosPage> {
  final VuelosService vuelosService = VuelosService();

  final origenCtrl = TextEditingController();
  final destinoCtrl = TextEditingController();
  final aerolineaCtrl = TextEditingController();
  final origenFocus = FocusNode();
  final destinoFocus = FocusNode();
  final aerolineaFocus = FocusNode();

  List<Vuelo> todosLosVuelos = [];
  List<Vuelo> vuelosFiltrados = [];
  String? _fechaFiltro; // "YYYY-MM-DD" o null
  bool cargando = false;
  String mensaje = "";

  // ── Listas derivadas ──────────────────────────────────────
  List<String> get _ciudades {
    final set = <String>{};
    for (final v in todosLosVuelos) {
      set.add(v.origen);
      set.add(v.destino);
    }
    return set.toList()..sort();
  }

  List<String> get _aerolineas {
    final set = <String>{};
    for (final v in todosLosVuelos) set.add(v.aerolinea);
    return set.toList()..sort();
  }

  List<String> get _fechasDisponibles {
    final set = <String>{};
    for (final v in todosLosVuelos) set.add(v.fecha);
    return set.toList()..sort();
  }

  // ── Ciclo de vida ─────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    origenCtrl.addListener(aplicarFiltros);
    destinoCtrl.addListener(aplicarFiltros);
    aerolineaCtrl.addListener(aplicarFiltros);
    cargarTodos();
  }

  @override
  void dispose() {
    origenCtrl.dispose();
    destinoCtrl.dispose();
    aerolineaCtrl.dispose();
    origenFocus.dispose();
    destinoFocus.dispose();
    aerolineaFocus.dispose();
    super.dispose();
  }

  // ── Datos ─────────────────────────────────────────────────
  Future<void> cargarTodos() async {
    setState(() {
      cargando = true;
      mensaje = "";
    });
    try {
      final data = await vuelosService.buscarVuelos();
      setState(() => todosLosVuelos = data);
      aplicarFiltros();
    } catch (e) {
      setState(() => mensaje = e.toString());
    } finally {
      setState(() => cargando = false);
    }
  }

  // ── Filtrado local ────────────────────────────────────────
  void aplicarFiltros() {
    final origen = origenCtrl.text.trim().toLowerCase();
    final destino = destinoCtrl.text.trim().toLowerCase();
    final aerolinea = aerolineaCtrl.text.trim().toLowerCase();

    setState(() {
      vuelosFiltrados = todosLosVuelos.where((v) {
        if (origen.isNotEmpty &&
            !v.origen.toLowerCase().contains(origen)) return false;
        if (destino.isNotEmpty &&
            !v.destino.toLowerCase().contains(destino)) return false;
        if (aerolinea.isNotEmpty &&
            !v.aerolinea.toLowerCase().contains(aerolinea)) return false;
        if (_fechaFiltro != null && v.fecha != _fechaFiltro) return false;
        return true;
      }).toList();
    });
  }

  void limpiarFiltros() {
    // Cerrar teclado / dropdowns antes de limpiar
    FocusManager.instance.primaryFocus?.unfocus();
    origenCtrl.clear();
    destinoCtrl.clear();
    aerolineaCtrl.clear();
    setState(() {
      _fechaFiltro = null;
      vuelosFiltrados = List.from(todosLosVuelos);
    });
  }

  // ── Fecha picker ──────────────────────────────────────────
  Future<void> _elegirFecha() async {
    DateTime inicial;
    try {
      inicial = _fechaFiltro != null
          ? DateTime.parse(_fechaFiltro!)
          : DateTime.now();
    } catch (_) {
      inicial = DateTime.now();
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() => _fechaFiltro = Formato.dateToIso(picked));
    aplicarFiltros();
  }

  // ── Navegación ────────────────────────────────────────────
  void cerrarSesion() {
    ApiConfig.token = "";
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  void abrirSeleccionAsientos(Vuelo vuelo) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SeleccionAsientosPage(vuelo: vuelo)),
    ).then((_) => cargarTodos());
  }

  void abrirMisReservas() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ReservasPage()),
    ).then((_) => cargarTodos());
  }

  // ── Helpers de UI ─────────────────────────────────────────
  bool get _hayFiltrosActivos =>
      origenCtrl.text.isNotEmpty ||
      destinoCtrl.text.isNotEmpty ||
      aerolineaCtrl.text.isNotEmpty ||
      _fechaFiltro != null;

  bool get _origenIgualDestino {
    final o = origenCtrl.text.trim().toLowerCase();
    final d = destinoCtrl.text.trim().toLowerCase();
    return o.isNotEmpty && d.isNotEmpty && o == d;
  }

  /// Dropdown de sugerencias compartido por todos los autocompletes.
  Widget _opcionesDropdown(
    BuildContext context,
    AutocompleteOnSelected<String> onSelected,
    Iterable<String> options,
    IconData icon,
  ) {
    return Align(
      alignment: Alignment.topLeft,
      child: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 220),
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 4),
            shrinkWrap: true,
            itemCount: options.length,
            itemBuilder: (_, i) {
              final opt = options.elementAt(i);
              return InkWell(
                onTap: () => onSelected(opt),
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 11),
                  child: Row(
                    children: [
                      Icon(icon, size: 18, color: Colors.grey.shade500),
                      const SizedBox(width: 10),
                      Text(opt, style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Campo con autocomplete.
  /// FIX: llama a focusNode.unfocus() en onSelected para cerrar el dropdown.
  Widget _campoAutocomplete({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required IconData prefixIcon,
    required List<String> opciones,
    required IconData opcionIcon,
    String? excludeValue, // excluye esta opción del dropdown
  }) {
    return RawAutocomplete<String>(
      textEditingController: controller,
      focusNode: focusNode,
      optionsBuilder: (TextEditingValue v) {
        if (opciones.isEmpty) return const Iterable.empty();
        // Excluye la ciudad del campo opuesto (origen/destino)
        var base = excludeValue != null
            ? opciones.where(
                (o) => o.toLowerCase() != excludeValue.toLowerCase())
            : opciones;
        if (v.text.isEmpty) return base;
        return base.where(
          (o) => o.toLowerCase().contains(v.text.trim().toLowerCase()),
        );
      },
      onSelected: (_) {
        // Cerrar el dropdown quitando el foco del campo
        focusNode.unfocus();
        aplicarFiltros();
      },
      fieldViewBuilder: (_, ctrl, fn, __) => TextField(
        controller: ctrl,
        focusNode: fn,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(prefixIcon),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () {
                    controller.clear();
                    fn.unfocus(); // también cierra el dropdown
                    aplicarFiltros();
                  },
                )
              : null,
        ),
      ),
      optionsViewBuilder: (ctx, onSel, opts) =>
          _opcionesDropdown(ctx, onSel, opts, opcionIcon),
    );
  }

  /// Campo de fecha tappable que abre DatePicker.
  Widget _campoFecha(ColorScheme scheme) {
    return InkWell(
      onTap: _elegirFecha,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: "Fecha",
          prefixIcon: const Icon(Icons.calendar_month),
          suffixIcon: _fechaFiltro != null
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () {
                    setState(() => _fechaFiltro = null);
                    aplicarFiltros();
                  },
                )
              : const Icon(Icons.arrow_drop_down, size: 22),
        ),
        child: Text(
          _fechaFiltro != null
              ? Formato.fecha(_fechaFiltro!)
              : "Cualquier fecha",
          style: TextStyle(
            fontSize: 15,
            color: _fechaFiltro != null
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tecladoAbierto = MediaQuery.of(context).viewInsets.bottom > 0;

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text("AeroTech Reservas"),
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: abrirMisReservas,
            icon: const Icon(Icons.confirmation_number_outlined),
            tooltip: "Mis reservas",
          ),
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CrearVueloPage()),
            ).then((_) => cargarTodos()),
            icon: const Icon(Icons.add_circle_outline),
            tooltip: "Crear vuelo",
          ),
          IconButton(
            onPressed: cerrarSesion,
            icon: const Icon(Icons.logout),
            tooltip: "Cerrar sesión",
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Panel de filtros ──
          Container(
            color: scheme.primary,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    // Origen → Destino
                    Row(
                      children: [
                        Expanded(
                          child: _campoAutocomplete(
                            controller: origenCtrl,
                            focusNode: origenFocus,
                            label: "Origen",
                            prefixIcon: Icons.flight_takeoff,
                            opciones: _ciudades,
                            opcionIcon: Icons.location_city,
                            excludeValue: destinoCtrl.text.trim().isEmpty
                                ? null
                                : destinoCtrl.text.trim(),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Icon(Icons.arrow_forward,
                              color: scheme.primary, size: 20),
                        ),
                        Expanded(
                          child: _campoAutocomplete(
                            controller: destinoCtrl,
                            focusNode: destinoFocus,
                            label: "Destino",
                            prefixIcon: Icons.flight_land,
                            opciones: _ciudades,
                            opcionIcon: Icons.location_city,
                            excludeValue: origenCtrl.text.trim().isEmpty
                                ? null
                                : origenCtrl.text.trim(),
                          ),
                        ),
                      ],
                    ),
                    // Aviso origen == destino
                    if (_origenIgualDestino)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          children: [
                            Icon(Icons.warning_amber_rounded,
                                size: 16, color: Colors.orange.shade700),
                            const SizedBox(width: 6),
                            Text(
                              "El origen y el destino no pueden ser iguales",
                              style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.orange.shade800),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    // Aerolínea
                    _campoAutocomplete(
                      controller: aerolineaCtrl,
                      focusNode: aerolineaFocus,
                      label: "Aerolínea",
                      prefixIcon: Icons.airlines,
                      opciones: _aerolineas,
                      opcionIcon: Icons.flight,
                    ),
                    const SizedBox(height: 12),
                    // Fecha
                    _campoFecha(scheme),
                    const SizedBox(height: 12),
                    // Botones
                    Row(
                      children: [
                        if (_hayFiltrosActivos) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: limpiarFiltros,
                              icon: const Icon(Icons.filter_alt_off, size: 18),
                              label: const Text("Limpiar"),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: cargando ? null : cargarTodos,
                            icon: const Icon(Icons.refresh, size: 18),
                            label: Text(
                                cargando ? "Cargando..." : "Actualizar"),
                            style: FilledButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Chips de fechas disponibles (se ocultan con teclado abierto) ──
          if (_fechasDisponibles.isNotEmpty && !tecladoAbierto)
            Container(
              color: scheme.surfaceContainerLow,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Fechas disponibles",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _fechaChip("Todas", null, scheme),
                        ..._fechasDisponibles.map(
                          (f) => _fechaChip(Formato.fechaCorta(f), f, scheme),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // ── Contador ──
          if (todosLosVuelos.isNotEmpty && !cargando)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
              child: Row(
                children: [
                  Icon(Icons.airplane_ticket_outlined,
                      size: 15, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text(
                    "${vuelosFiltrados.length} vuelo${vuelosFiltrados.length != 1 ? 's' : ''} encontrado${vuelosFiltrados.length != 1 ? 's' : ''}",
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (_hayFiltrosActivos) ...[
                    const Spacer(),
                    TextButton.icon(
                      onPressed: limpiarFiltros,
                      icon: const Icon(Icons.clear, size: 14),
                      label: const Text("Quitar filtros",
                          style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 8)),
                    ),
                  ],
                ],
              ),
            ),

          // ── Lista de vuelos ──
          Expanded(
            child: cargando
                ? const Center(child: CircularProgressIndicator())
                : mensaje.isNotEmpty
                    ? _errorView()
                    : vuelosFiltrados.isEmpty
                        ? _emptyView()
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: vuelosFiltrados.length,
                            itemBuilder: (context, index) => VueloCard(
                              vuelo: vuelosFiltrados[index],
                              onReservar: () => abrirSeleccionAsientos(
                                  vuelosFiltrados[index]),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  // ── Widgets auxiliares ────────────────────────────────────
  Widget _fechaChip(String label, String? value, ColorScheme scheme) {
    final selected = _fechaFiltro == value;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        onSelected: (_) {
          setState(() => _fechaFiltro = selected ? null : value);
          aplicarFiltros();
        },
        selectedColor: scheme.primaryContainer,
        checkmarkColor: scheme.onPrimaryContainer,
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off, size: 56, color: Colors.red.shade300),
            const SizedBox(height: 12),
            Text(mensaje,
                style: TextStyle(color: Colors.red.shade700),
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: cargarTodos,
              icon: const Icon(Icons.refresh),
              label: const Text("Reintentar"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.airplanemode_inactive,
              size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(
            _hayFiltrosActivos
                ? "Sin vuelos con esos filtros"
                : "No hay vuelos disponibles",
            style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
                fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          if (_hayFiltrosActivos)
            TextButton.icon(
              onPressed: limpiarFiltros,
              icon: const Icon(Icons.filter_alt_off),
              label: const Text("Limpiar filtros"),
            )
          else
            Text("Intenta actualizar la lista",
                style:
                    TextStyle(color: Colors.grey.shade400, fontSize: 13)),
        ],
      ),
    );
  }
}
