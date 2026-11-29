import 'package:material_ui/material_ui.dart';

/// Nombre de la app: "Pit" en primary y "Snoop" en tertiary (ámbar).
class LogoTexto extends StatelessWidget {
  const LogoTexto({super.key, this.estilo, this.textAlign});

  final TextStyle? estilo;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: 'Pit', style: TextStyle(color: colores.primary)),
        TextSpan(text: 'Snoop', style: TextStyle(color: colores.tertiary)),
      ]),
      style: estilo,
      textAlign: textAlign,
    );
  }
}
