import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/prefs.dart';

/// Bienvenida; solo se muestra la primera vez.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _paginas = [
    (
      imagen: 'assets/onboarding/pedir_ayuda.svg',
      titulo: '¿Te quedaste varado?',
      texto: 'Pide ayuda en segundos: dinos qué le pasa a tu vehículo, '
          'agrega fotos y compartimos tu ubicación.',
    ),
    (
      imagen: 'assets/onboarding/mecanico_cerca.svg',
      titulo: 'Un mecánico cerca de ti',
      texto: 'Los mecánicos disponibles a tu alrededor reciben tu aviso. '
          'El primero que acepta va en camino.',
    ),
    (
      imagen: 'assets/onboarding/seguir_calificar.svg',
      titulo: 'Síguelo en vivo',
      texto: 'Ve en el mapa cómo se acerca, paga en efectivo al terminar '
          'y califica el servicio.',
    ),
  ];

  final _paginador = PageController();
  int _pagina = 0;

  bool get _ultima => _pagina == _paginas.length - 1;

  @override
  void dispose() {
    _paginador.dispose();
    super.dispose();
  }

  Future<void> _terminar() async {
    await Prefs.marcarOnboardingVisto();
    if (mounted) Navigator.pushReplacementNamed(context, Rutas.login);
  }

  void _siguiente() {
    if (_ultima) {
      _terminar();
    } else {
      _paginador.nextPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Visibility(
                visible: !_ultima,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: TextButton(onPressed: _terminar, child: const Text('Saltar')),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _paginador,
                itemCount: _paginas.length,
                onPageChanged: (i) => setState(() => _pagina = i),
                itemBuilder: (context, i) {
                  final pagina = _paginas[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.asset(pagina.imagen, height: 240),
                        const SizedBox(height: 40),
                        Text(pagina.titulo,
                            textAlign: TextAlign.center,
                            style: tema.textTheme.headlineMedium),
                        const SizedBox(height: 12),
                        Text(pagina.texto,
                            textAlign: TextAlign.center,
                            style: tema.textTheme.bodyLarge),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _paginas.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _pagina ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _pagina
                          ? tema.colorScheme.primary
                          : tema.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: _siguiente,
                child: Text(_ultima ? 'Empezar' : 'Siguiente'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
