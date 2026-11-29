import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_client.dart';
import '../servicio/calificacion_model.dart';
import 'mecanico_model.dart';
import 'perfil_mecanico_model.dart';

class MecanicoRepository {
  String get _id => supabase.auth.currentUser!.id;

  Future<Mecanico> obtener() async {
    final json = await supabase.from('mecanicos').select().eq('id', _id).single();
    return Mecanico.fromJson(json);
  }

  /// RLS: lo ve él mismo o un cliente con quien compartió un servicio.
  Future<PerfilMecanico> perfilPublico(String mecanicoId) async {
    final (json, filas) = await (
      supabase
          .from('perfiles')
          .select('nombre, avatar_url, mecanicos(especialidades, calificacion_prom)')
          .eq('id', mecanicoId)
          .single(),
      supabase
          .from('calificaciones')
          .select()
          .eq('destinatario_id', mecanicoId)
          .order('creado_en', ascending: false)
          .limit(30),
    ).wait;
    return PerfilMecanico.fromJson(json, filas.map(Calificacion.fromJson).toList());
  }

  Future<String> subirIne(File foto) async {
    final ruta = '$_id/ine.jpg';
    await supabase.storage.from('ine').upload(
          ruta,
          foto,
          fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
        );
    return ruta;
  }

  /// La BD rechaza disponible sin INE.
  Future<Mecanico> cambiarDisponible(bool disponible) async {
    final json = await supabase
        .from('mecanicos')
        .update({'disponible': disponible})
        .eq('id', _id)
        .select()
        .single();
    return Mecanico.fromJson(json);
  }

  Future<void> actualizarUbicacion(double lat, double lng) async {
    await supabase.from('mecanicos').update({'lat': lat, 'lng': lng}).eq('id', _id);
  }

  Future<Mecanico> guardar({
    required List<String> especialidades,
    String? ineUrl,
  }) async {
    final json = await supabase
        .from('mecanicos')
        .update({
          'especialidades': especialidades,
          'ine_url': ?ineUrl,
        })
        .eq('id', _id)
        .select()
        .single();
    return Mecanico.fromJson(json);
  }
}
