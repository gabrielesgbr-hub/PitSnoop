import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../core/formato.dart';
import '../../core/widgets/menu_lateral.dart';
import '../auth/auth_provider.dart';
import '../auth/perfil_model.dart';
import '../servicio/servicio_model.dart';
import '../servicio/servicio_provider.dart';
import 'avisos_provider.dart';
import 'mecanico_provider.dart';

class HomeMecanicoScreen extends StatefulWidget {
  const HomeMecanicoScreen({super.key});

  @override
  State<HomeMecanicoScreen> createState() => _HomeMecanicoScreenState();
}

class _HomeMecanicoScreenState extends State<HomeMecanicoScreen> {
  // Referencia para detener los avisos en dispose().
  late final AvisosProvider _avisos;
  bool _cambiandoDisponible = false;

  @override
  void initState() {
    super.initState();
    _avisos = context.read<AvisosProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargar());
  }

  @override
  void dispose() {
    _avisos.detener(notificar: false);
    super.dispose();
  }

  Future<void> _cargar() async {
    final mecanicos = context.read<MecanicoProvider>();
    final servicios = context.read<ServicioProvider>();
    await Future.wait([mecanicos.cargar(), servicios.cargarActivo(Rol.mecanico)]);
    // Con un servicio en curso no se buscan avisos.
    if (servicios.activo == null && mecanicos.mecanico?.disponible == true) {
      await _avisos.iniciar();
    }
  }

  Future<void> _abrirRegistro() async {
    await Navigator.pushNamed(context, Rutas.registroMecanico, arguments: false);
    if (mounted) _cargar();
  }

  Future<void> _cambiarDisponible(bool disponible) async {
    setState(() => _cambiandoDisponible = true);
    try {
      await context.read<MecanicoProvider>().cambiarDisponible(disponible);
      if (!mounted) return;
      final enServicio = context.read<ServicioProvider>().activo != null;
      if (disponible && !enServicio) {
        await _avisos.iniciar();
      } else {
        _avisos.detener();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('No se pudo cambiar tu disponibilidad. Revisa tu conexión.')));
      }
    }
    if (mounted) setState(() => _cambiandoDisponible = false);
  }

  @override
  Widget build(BuildContext context) {
    final nombre = context.watch<AuthProvider>().perfil?.nombre ?? '';
    final provider = context.watch<MecanicoProvider>();
    final mecanico = provider.mecanico;
    final servicioActivo = context.watch<ServicioProvider>().activo;
    final tema = Theme.of(context);

    final Widget contenido;
    if (provider.cargando) {
      contenido = const Center(child: CircularProgressIndicator());
    } else if (provider.error != null) {
      contenido = _Mensaje(
        texto: provider.error!,
        accion: OutlinedButton(onPressed: _cargar, child: const Text('Reintentar')),
      );
    } else if (mecanico != null && !mecanico.registroCompleto) {
      contenido = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Card(
          color: tema.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Completa tu registro', style: tema.textTheme.titleLarge),
                const SizedBox(height: 8),
                const Text(
                    'Sube tu INE y elige tus especialidades para poder recibir servicios.'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _abrirRegistro,
                  child: const Text('Completar ahora'),
                ),
              ],
            ),
          ),
        ),
      );
    } else if (mecanico != null) {
      contenido = Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              child: SwitchListTile(
                value: mecanico.disponible,
                onChanged: _cambiandoDisponible ? null : _cambiarDisponible,
                title: Text(mecanico.disponible ? 'Disponible' : 'No disponible',
                    style: tema.textTheme.titleMedium),
                subtitle: Text(mecanico.disponible
                    ? 'Recibes avisos cercanos'
                    : 'Actívalo para recibir avisos'),
                secondary: Icon(mecanico.disponible
                    ? Icons.wifi_tethering
                    : Icons.wifi_tethering_off),
              ),
            ),
          ),
          if (servicioActivo != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                color: tema.colorScheme.primaryContainer,
                child: ListTile(
                  leading: Icon(servicioActivo.falla.icono),
                  title: const Text('Tienes un servicio en curso'),
                  subtitle: Text(
                      '${servicioActivo.falla.nombre} · ${servicioActivo.estado.texto}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pushNamed(context, Rutas.servicioActivo),
                ),
              ),
            )
          else if (mecanico.disponible)
            const Expanded(child: _ListaAvisos()),
        ],
      );
    } else {
      contenido = const SizedBox.shrink();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Panel del mecánico')),
      drawer: const MenuLateral(rol: Rol.mecanico),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Text('Hola, $nombre', style: tema.textTheme.headlineSmall),
          ),
          Expanded(child: contenido),
        ],
      ),
    );
  }
}

class _ListaAvisos extends StatelessWidget {
  const _ListaAvisos();

  @override
  Widget build(BuildContext context) {
    final avisos = context.watch<AvisosProvider>();
    final lista = avisos.avisos;

    final Widget cuerpo;
    if (avisos.error != null) {
      cuerpo = _Mensaje(
        texto: avisos.error!,
        accion: OutlinedButton(
          onPressed: () => avisos.actualizar(conUbicacion: true),
          child: const Text('Reintentar'),
        ),
      );
    } else if (lista.isEmpty && avisos.cargando) {
      cuerpo = const Center(child: CircularProgressIndicator());
    } else {
      cuerpo = RefreshIndicator(
        onRefresh: () => avisos.actualizar(conUbicacion: true),
        child: lista.isEmpty
            ? ListView(children: const [
                _Mensaje(
                  icono: Icons.radar,
                  texto: 'No hay avisos cerca por ahora.\n'
                      'Tu teléfono vibrará cuando llegue uno.',
                ),
              ])
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: lista.length,
                itemBuilder: (context, i) => _TarjetaAviso(aviso: lista[i]),
              ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              const Text('Radio'),
              const SizedBox(width: 12),
              Expanded(
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    for (final km in AvisosProvider.radiosKm)
                      ButtonSegment(value: km, label: Text('$km km')),
                  ],
                  selected: {avisos.radioKm},
                  onSelectionChanged: (s) => avisos.cambiarRadio(s.first),
                ),
              ),
            ],
          ),
        ),
        Expanded(child: cuerpo),
      ],
    );
  }
}

class _TarjetaAviso extends StatelessWidget {
  const _TarjetaAviso({required this.aviso});

  final Servicio aviso;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final falla = aviso.falla;
    return Card(
      child: ListTile(
        onTap: () => Navigator.pushNamed(context, Rutas.detalleAviso, arguments: aviso),
        leading: CircleAvatar(child: Icon(falla.icono)),
        title: Text(falla.nombre, style: tema.textTheme.titleMedium),
        subtitle: Text(
          '${aviso.vehiculoDesc}\n'
          '${aviso.motorEnciende ? 'El motor enciende' : 'El motor no enciende'}'
          ' · ${haceCuanto(aviso.creadoEn)}',
        ),
        isThreeLine: true,
        trailing: aviso.distanciaM == null
            ? null
            : Text(formatearDistancia(aviso.distanciaM!),
                style: tema.textTheme.titleSmall),
      ),
    );
  }
}

class _Mensaje extends StatelessWidget {
  const _Mensaje({required this.texto, this.icono, this.accion});

  final String texto;
  final IconData? icono;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
          ],
          Text(texto, textAlign: TextAlign.center),
          if (accion != null) ...[const SizedBox(height: 12), accion!],
        ],
      ),
    );
  }
}
