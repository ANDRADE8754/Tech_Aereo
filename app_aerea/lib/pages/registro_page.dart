import 'package:flutter/material.dart';
import '../models/usuario_registro.dart';
import '../services/auth_service.dart';

class RegistroPage extends StatefulWidget {
  const RegistroPage({super.key});

  @override
  State<RegistroPage> createState() => _RegistroPageState();
}

class _RegistroPageState extends State<RegistroPage> {
  final usuarioCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();
  final nombreCtrl = TextEditingController();
  final correoCtrl = TextEditingController();
  final cedulaCtrl = TextEditingController();
  final AuthService authService = AuthService();
  bool cargando = false;
  bool verPassword = false;
  String mensaje = "";

  Future<void> registrar() async {
    final campos = [
      usuarioCtrl.text.trim(),
      passwordCtrl.text.trim(),
      nombreCtrl.text.trim(),
      correoCtrl.text.trim(),
      cedulaCtrl.text.trim(),
    ];
    if (campos.any((c) => c.isEmpty)) {
      setState(() => mensaje = "Todos los campos son obligatorios");
      return;
    }
    setState(() {
      cargando = true;
      mensaje = "";
    });
    try {
      await authService.registrar(UsuarioRegistro(
        usuario: usuarioCtrl.text.trim(),
        password: passwordCtrl.text.trim(),
        nombreCompleto: nombreCtrl.text.trim(),
        correo: correoCtrl.text.trim(),
        cedula: cedulaCtrl.text.trim(),
      ));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Cuenta creada. Ya puedes iniciar sesión."),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      setState(() => mensaje = "No se pudo registrar: $e");
    } finally {
      setState(() => cargando = false);
    }
  }

  @override
  void dispose() {
    usuarioCtrl.dispose();
    passwordCtrl.dispose();
    nombreCtrl.dispose();
    correoCtrl.dispose();
    cedulaCtrl.dispose();
    super.dispose();
  }

  Widget _campo({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscure = false,
    TextInputType? keyboardType,
    TextInputAction? action,
    Widget? suffix,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      textInputAction: action ?? TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: suffix,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text("Crear cuenta"),
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Encabezado
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  Icon(Icons.person_add, size: 52, color: scheme.primary),
                  const SizedBox(height: 8),
                  Text(
                    "Únete a AeroTech",
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Completa tus datos para registrarte",
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _campo(
                      controller: usuarioCtrl,
                      label: "Usuario",
                      icon: Icons.person_outline,
                    ),
                    const SizedBox(height: 14),
                    _campo(
                      controller: passwordCtrl,
                      label: "Contraseña",
                      icon: Icons.lock_outline,
                      obscure: !verPassword,
                      suffix: IconButton(
                        icon: Icon(verPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined),
                        onPressed: () =>
                            setState(() => verPassword = !verPassword),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _campo(
                      controller: nombreCtrl,
                      label: "Nombre completo",
                      icon: Icons.badge_outlined,
                    ),
                    const SizedBox(height: 14),
                    _campo(
                      controller: correoCtrl,
                      label: "Correo electrónico",
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 14),
                    _campo(
                      controller: cedulaCtrl,
                      label: "Cédula",
                      icon: Icons.credit_card,
                      keyboardType: TextInputType.number,
                      action: TextInputAction.done,
                    ),
                    if (mensaje.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline,
                                color: Colors.red.shade700, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                mensaje,
                                style: TextStyle(
                                    color: Colors.red.shade700, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: cargando ? null : registrar,
                      icon: cargando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.check_circle_outline),
                      label:
                          Text(cargando ? "Registrando..." : "Crear cuenta"),
                      style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
