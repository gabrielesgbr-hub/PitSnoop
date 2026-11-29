import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_client.dart';
import '../auth/perfil_model.dart';
import 'calificacion_model.dart';
import 'historial_local.dart';
import 'servicio_model.dart';

class AvisoException implements Exception {
  const AvisoException(this.mensaje);
  final String mensaje;
}

class ServicioRepository {
  final _historialLocal = HistorialLocal();

  String get _uid => supabase.auth.currentUser!.id;

  static const _estadosActivos = ['pendiente', 'aceptado', 'en_camino', 'en_sitio'];

  Future<(Servicio, int)> crear(NuevoAviso aviso, List<File> fotos) async {
    final Servicio servicio;
    try {
      final json =
          await supabase.from('servicios').insert(aviso.toJson()).select().single();
      servicio = Servicio.fromJson(json);
    } on PostgrestException catch (e) {
      // 23505 = ya tiene un aviso activo (índice único).
      throw AvisoException(e.code == '23505'
          ? 'Ya tienes un aviso activo.'
          : 'No se pudo enviar el aviso. Intenta de nuevo.');
    } catch (_) {
      throw const AvisoException('No se pudo enviar el aviso. Revisa tu conexión a internet.');
    }

    var fallidas = 0;
    for (var i = 0; i < fotos.length; i++) {
      try {
        final ruta = '$_uid/${servicio.id}/$i.jpg';
        await supabase.storage.from('fotos-servicio').upload(
              ruta,
              fotos[i],
              fileOptions: const FileOptions(contentType: 'image/jpeg'),
            );
        final url = supabase.storage.from('fotos-servicio').getPublicUrl(ruta);
        await supabase.from('fotos_servicio').insert({'servicio_id': servicio.id, 'url': url});
        // Borra la copia temporal de image_picker.
        await fotos[i].delete();
      } catch (_) {
        fallidas++;
      }
    }
    return (servicio, fallidas);
  }

  Future<Servicio?> activo(Rol rol) async {
    final json = await supabase
        .from('servicios')
        .select()
        .eq(rol == Rol.cliente ? 'cliente_id' : 'mecanico_id', _uid)
        .inFilter('estado', _estadosActivos)
        .order('creado_en', ascending: false)
        .limit(1)
        .maybeSingle();
    return json == null ? null : Servicio.fromJson(json);
  }

  Stream<Servicio?> escuchar(String id) => supabase
      .from('servicios')
      .stream(primaryKey: ['id'])
      .eq('id', id)
      .map((filas) => filas.isEmpty ? null : Servicio.fromJson(filas.first));

  Future<Servicio> obtener(String id) async {
    final json = await supabase.from('servicios').select().eq('id', id).single();
    return Servicio.fromJson(json);
  }

  /// RPC atómica: true si este mecánico ganó el servicio.
  Future<bool> aceptar(String id) async {
    try {
      return await supabase.rpc<bool>('aceptar_servicio', params: {'p_servicio_id': id});
    } on PostgrestException catch (e) {
      throw AvisoException(e.message);
    } catch (_) {
      throw const AvisoException('No se pudo aceptar. Revisa tu conexión a internet.');
    }
  }

  Future<List<String>> fotos(String servicioId) async {
    final filas = await supabase
        .from('fotos_servicio')
        .select('url')
        .eq('servicio_id', servicioId)
        .order('creado_en');
    return filas.map((f) => f['url'] as String).toList();
  }

  Future<Contraparte> contraparte(String perfilId) async {
    final json = await supabase
        .from('perfiles')
        .select('nombre, telefono, avatar_url, mecanicos(calificacion_prom)')
        .eq('id', perfilId)
        .single();
    return Contraparte.fromJson(json);
  }

  Future<void> actualizarUbicacionMecanico(String id, double lat, double lng) async {
    await supabase
        .from('servicios')
        .update({'mecanico_lat': lat, 'mecanico_lng': lng})
        .eq('id', id);
  }

  /// La BD valida la transición (trigger).
  Future<Servicio> cambiarEstado(String id, EstadoServicio estado, {double? precio}) async {
    final json = await supabase
        .from('servicios')
        .update({'estado': estado.valor, 'precio_acordado': ?precio})
        .eq('id', id)
        .select()
        .single();
    return Servicio.fromJson(json);
  }

  Future<void> calificar(Servicio servicio, int estrellas, String? comentario) async {
    final soyCliente = servicio.clienteId == _uid;
    try {
      await supabase.from('calificaciones').insert(Calificacion(
            servicioId: servicio.id,
            destinatarioId: soyCliente ? servicio.mecanicoId! : servicio.clienteId!,
            estrellas: estrellas,
            comentario: comentario,
          ).toJson());
    } on PostgrestException catch (e) {
      throw AvisoException(e.code == '23505'
          ? 'Ya calificaste este servicio.'
          : 'No se pudo guardar la calificación.');
    } catch (_) {
      throw const AvisoException('No se pudo guardar. Revisa tu conexión a internet.');
    }
  }

  /// También actualiza la copia local.
  Future<List<Servicio>> historial(Rol rol) async {
    final filas = await supabase
        .from('servicios')
        .select()
        .eq(rol == Rol.cliente ? 'cliente_id' : 'mecanico_id', _uid)
        .inFilter('estado', ['finalizado', 'cancelado'])
        .order('creado_en', ascending: false)
        .limit(50);
    final servicios = filas.map(Servicio.fromJson).toList();
    await _historialLocal.reemplazarTodos(_uid, servicios);
    return servicios;
  }

  Future<List<Servicio>> historialLocal() => _historialLocal.listar(_uid);

  Future<Set<String>> serviciosCalificados() async {
    final filas = await supabase
        .from('calificaciones')
        .select('servicio_id')
        .eq('autor_id', _uid);
    return filas.map((f) => f['servicio_id'] as String).toSet();
  }

  Future<void> cancelar(String id) async {
    await supabase.from('servicios').update({'estado': 'cancelado'}).eq('id', id);
  }

  Future<List<Servicio>> avisosCercanos(double lat, double lng, int radioKm) async {
    final filas = await supabase.rpc<List<dynamic>>('avisos_cercanos', params: {
      'p_lat': lat,
      'p_lng': lng,
      'p_radio_km': radioKm,
    });
    return filas.cast<Map<String, dynamic>>().map(Servicio.fromJson).toList();
  }

  /// Los mecánicos reciben los pendientes por RLS.
  RealtimeChannel escucharAvisosNuevos(void Function() alLlegar) => supabase
      .channel('avisos-nuevos')
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'servicios',
        callback: (_) => alLlegar(),
      )
      .subscribe();

  Future<void> dejarDeEscuchar(RealtimeChannel canal) => supabase.removeChannel(canal);
}
