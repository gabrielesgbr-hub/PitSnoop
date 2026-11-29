import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../core/widgets/avatar_usuario.dart';
import '../servicio/calificacion_model.dart';
import 'mecanico_repository.dart';
import 'perfil_mecanico_model.dart';

/// Argumento: id del mecánico.
class PerfilMecanicoScreen extends StatefulWidget {
  const PerfilMecanicoScreen({super.key});

  @override
  State<PerfilMecanicoScreen> createState() => _PerfilMecanicoScreenState();
}

class _PerfilMecanicoScreenState extends State<PerfilMecanicoScreen> {
  Future<PerfilMecanico>? _perfil;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _perfil ??= MecanicoRepository()
        .perfilPublico(ModalRoute.of(context)!.settings.arguments as String);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<PerfilMecanico>(
        future: _perfil,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return CustomScrollView(slivers: [
              const SliverAppBar(title: Text('Perfil')),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: TextButton.icon(
                    onPressed: () => setState(() => _perfil = MecanicoRepository()
                        .perfilPublico(
                            ModalRoute.of(context)!.settings.arguments as String)),
                    icon: const Icon(Icons.refresh),
                    label: const Text('No se pudo cargar el perfil. Reintentar'),
                  ),
                ),
              ),
            ]);
          }
          return _Perfil(perfil: snapshot.data!);
        },
      ),
    );
  }
}

class _Perfil extends StatelessWidget {
  const _Perfil({required this.perfil});

  final PerfilMecanico perfil;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final resenas = perfil.resenas;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 260,
          flexibleSpace: FlexibleSpaceBar(
            title: Text(perfil.nombre),
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [tema.colorScheme.primaryContainer, tema.scaffoldBackgroundColor],
                ),
              ),
              alignment: const Alignment(0, -0.1),
              child: AvatarUsuario(
                nombre: perfil.nombre,
                url: perfil.avatarUrl,
                radio: 64,
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _Estrellas(valor: perfil.calificacionProm, tamano: 28),
                    const SizedBox(width: 12),
                    Text(
                      resenas.isEmpty
                          ? 'Sin calificaciones aún'
                          : '${perfil.calificacionProm.toStringAsFixed(1)} · '
                              '${resenas.length} reseña${resenas.length == 1 ? '' : 's'}',
                      style: tema.textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Especialidades', style: tema.textTheme.titleLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final especialidad in perfil.especialidades)
                      Chip(label: Text(especialidad)),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Reseñas', style: tema.textTheme.titleLarge),
              ],
            ),
          ),
        ),
        if (resenas.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Todavía nadie ha dejado una reseña.'),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            sliver: SliverList.builder(
              itemCount: resenas.length,
              itemBuilder: (context, i) => _TarjetaResena(resena: resenas[i]),
            ),
          ),
      ],
    );
  }
}

class _TarjetaResena extends StatelessWidget {
  const _TarjetaResena({required this.resena});

  final Calificacion resena;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Estrellas(valor: resena.estrellas.toDouble(), tamano: 18),
                const Spacer(),
                if (resena.creadoEn != null)
                  Text(haceCuanto(resena.creadoEn!), style: tema.textTheme.bodySmall),
              ],
            ),
            if (resena.comentario != null) ...[
              const SizedBox(height: 8),
              Text(resena.comentario!),
            ],
          ],
        ),
      ),
    );
  }
}

class _Estrellas extends StatelessWidget {
  const _Estrellas({required this.valor, required this.tamano});

  final double valor;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.secondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            valor >= i
                ? Icons.star_rounded
                : valor >= i - 0.5
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded,
            size: tamano,
            color: color,
          ),
      ],
    );
  }
}
