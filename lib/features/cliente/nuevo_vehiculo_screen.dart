import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'logo_marca.dart';
import 'vehiculo_model.dart';
import 'vehiculos_provider.dart';

class NuevoVehiculoScreen extends StatefulWidget {
  const NuevoVehiculoScreen({super.key});

  @override
  State<NuevoVehiculoScreen> createState() => _NuevoVehiculoScreenState();
}

class _NuevoVehiculoScreenState extends State<NuevoVehiculoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _modeloCtrl = TextEditingController();
  final _anioCtrl = TextEditingController();
  final _placasCtrl = TextEditingController();
  final _colorCtrl = TextEditingController();
  final _otraMarcaCtrl = TextEditingController();
  bool _esMoto = false;
  String? _marca;
  bool _guardando = false;

  @override
  void dispose() {
    _otraMarcaCtrl.dispose();
    _modeloCtrl.dispose();
    _anioCtrl.dispose();
    _placasCtrl.dispose();
    _colorCtrl.dispose();
    super.dispose();
  }

  String? _textoOpcional(TextEditingController ctrl) {
    final texto = ctrl.text.trim();
    return texto.isEmpty ? null : texto;
  }

  String? _validarAnio(String? valor) {
    final anio = int.tryParse(valor ?? '');
    final maximo = DateTime.now().year + 1;
    if (anio == null) return 'Escribe el año';
    if (anio < 1950 || anio > maximo) return 'Entre 1950 y $maximo';
    return null;
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      final guardado = await context.read<VehiculosProvider>().agregar(Vehiculo(
            marca: _marca == marcaOtra ? _otraMarcaCtrl.text.trim() : _marca!,
            modelo: _modeloCtrl.text.trim(),
            anio: int.parse(_anioCtrl.text),
            placas: _textoOpcional(_placasCtrl)?.toUpperCase(),
            color: _textoOpcional(_colorCtrl),
          ));
      if (mounted) Navigator.pop(context, guardado);
    } catch (_) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No se pudo guardar. Revisa tu conexión a internet.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Agregar vehículo')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      label: Text('Auto'),
                      icon: Icon(Icons.directions_car_outlined),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text('Moto'),
                      icon: Icon(Icons.two_wheeler_outlined),
                    ),
                  ],
                  selected: {_esMoto},
                  onSelectionChanged: (seleccion) => setState(() {
                    _esMoto = seleccion.first;
                    _marca = null;
                  }),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  // La key recrea el campo al cambiar de Auto a Moto.
                  key: ValueKey(_esMoto),
                  initialValue: _marca,
                  isExpanded: true,
                  menuMaxHeight: 400,
                  decoration: InputDecoration(
                    labelText: 'Marca',
                    prefixIcon: Icon(_esMoto
                        ? Icons.two_wheeler_outlined
                        : Icons.directions_car_outlined),
                  ),
                  items: [
                    for (final marca in _esMoto ? marcasMotos : marcasAutos)
                      DropdownMenuItem(
                        value: marca,
                        child: Row(
                          children: [
                            LogoMarca(marca),
                            const SizedBox(width: 12),
                            Flexible(child: Text(marca, overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (valor) => setState(() => _marca = valor),
                  validator: (v) => v == null ? 'Elige la marca' : null,
                ),
                if (_marca == marcaOtra) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _otraMarcaCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: '¿Qué marca?',
                      prefixIcon: Icon(Icons.edit_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Escribe la marca' : null,
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  controller: _modeloCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Modelo',
                    hintText: 'Ej. Versa',
                    prefixIcon: Icon(Icons.label_outline),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Escribe el modelo' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _anioCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Año',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  validator: _validarAnio,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _placasCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Placas (opcional)',
                    prefixIcon: Icon(Icons.pin_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _colorCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Color (opcional)',
                    prefixIcon: Icon(Icons.palette_outlined),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _guardando ? null : _guardar,
                  child: _guardando
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Guardar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
