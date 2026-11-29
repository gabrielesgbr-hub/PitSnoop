import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import 'auth_provider.dart';
import 'perfil_model.dart';
import 'validadores.dart';

class RegistroScreen extends StatefulWidget {
  const RegistroScreen({super.key});

  @override
  State<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends State<RegistroScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmarPasswordCtrl = TextEditingController();
  final _fechaCtrl = TextEditingController();
  Rol _rol = Rol.cliente;
  DateTime? _fechaNacimiento;

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _emailCtrl.dispose();
    _telefonoCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmarPasswordCtrl.dispose();
    _fechaCtrl.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaNacimiento ?? DateTime(hoy.year - 25),
      firstDate: DateTime(1920),
      lastDate: hoy,
      helpText: 'Fecha de nacimiento',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (fecha == null) return;
    setState(() {
      _fechaNacimiento = fecha;
      _fechaCtrl.text =
          '${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';
    });
  }

  Future<void> _registrar() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final telefono = _telefonoCtrl.text.trim();
    final ok = await auth.registrar(
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
      nombre: _nombreCtrl.text.trim(),
      rol: _rol,
      fechaNacimiento: _fechaNacimiento!,
      telefono: telefono.isEmpty ? null : telefono,
    );
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(auth.error!)));
    } else if (auth.perfil?.rol == Rol.mecanico) {
      Navigator.pushNamedAndRemoveUntil(
          context, Rutas.registroMecanico, (_) => false,
          arguments: true);
    } else if (auth.perfil != null) {
      Navigator.pushNamedAndRemoveUntil(
          context, Rutas.homePara(auth.perfil!.rol), (_) => false);
    } else {
      // Supabase pide confirmar el correo.
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirma tu correo'),
          content: Text(
              'Te enviamos un enlace a ${_emailCtrl.text.trim()}. '
              'Ábrelo y después inicia sesión.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cargando = context.watch<AuthProvider>().cargando;

    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('¿Cómo vas a usar la app?',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                SegmentedButton<Rol>(
                  segments: const [
                    ButtonSegment(
                      value: Rol.cliente,
                      label: Text('Necesito ayuda'),
                      icon: Icon(Icons.person_outline),
                    ),
                    ButtonSegment(
                      value: Rol.mecanico,
                      label: Text('Soy mecánico'),
                      icon: Icon(Icons.build_outlined),
                    ),
                  ],
                  selected: {_rol},
                  onSelectionChanged: (seleccion) =>
                      setState(() => _rol = seleccion.first),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nombreCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Escribe tu nombre' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: validarEmail,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _telefonoCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Teléfono (opcional)',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (v) {
                    final texto = v?.trim() ?? '';
                    if (texto.isNotEmpty && !RegExp(r'^\d{10}$').hasMatch(texto)) {
                      return 'Debe tener 10 dígitos';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _fechaCtrl,
                  readOnly: true,
                  onTap: _elegirFecha,
                  decoration: const InputDecoration(
                    labelText: 'Fecha de nacimiento',
                    prefixIcon: Icon(Icons.cake_outlined),
                  ),
                  validator: (_) =>
                      _fechaNacimiento == null ? 'Elige tu fecha de nacimiento' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: validarPassword,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirmarPasswordCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirmar contraseña',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Vuelve a escribir tu contraseña';
                    if (v != _passwordCtrl.text) return 'Las contraseñas no coinciden';
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: cargando ? null : _registrar,
                  child: cargando
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Crear cuenta'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
