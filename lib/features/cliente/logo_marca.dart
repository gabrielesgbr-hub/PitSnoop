import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Logo de la marca (Simple Icons, ver assets/marcas/FUENTE.txt).
class LogoMarca extends StatelessWidget {
  const LogoMarca(this.marca, {super.key, this.tamano = 22});

  final String marca;
  final double tamano;

  static const archivos = {
    'Acura': 'acura',
    'Audi': 'audi',
    'BMW': 'bmw',
    'Cadillac': 'cadillac',
    'Chevrolet': 'chevrolet',
    'Chrysler': 'chrysler',
    'Ducati': 'ducati',
    'Fiat': 'fiat',
    'Ford': 'ford',
    'Honda': 'honda',
    'Hyundai': 'hyundai',
    'Infiniti': 'infiniti',
    'Jeep': 'jeep',
    'Kia': 'kia',
    'KTM': 'ktm',
    'Mazda': 'mazda',
    'MG': 'mg',
    'Mini': 'mini',
    'Mitsubishi': 'mitsubishi',
    'Nissan': 'nissan',
    'Peugeot': 'peugeot',
    'Porsche': 'porsche',
    'RAM': 'ram',
    'Renault': 'renault',
    'SEAT': 'seat',
    'Subaru': 'subaru',
    'Suzuki': 'suzuki',
    'Tesla': 'tesla',
    'Toyota': 'toyota',
    'Volkswagen': 'volkswagen',
    'Volvo': 'volvo',
    'Yamaha': 'yamaha',
  };

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    final archivo = archivos[marca];
    if (archivo == null) return Icon(Icons.more_horiz, size: tamano, color: color);
    return SvgPicture.asset(
      'assets/marcas/$archivo.svg',
      width: tamano,
      height: tamano,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
