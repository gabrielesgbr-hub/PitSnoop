# Plan — "Uber para mecánicos" (Proyecto final Móviles)

## Context
Proyecto final de *Programación de dispositivos móviles* (rúbrica en `references/ProyectoFinal_Moviles.docx`).
El proyecto Flutter está recién creado (solo el contador en `lib/main.dart`; `pubspec.yaml` solo tiene `material_ui`).
Objetivo: app con dos roles (cliente / mecánico). El cliente varado manda un aviso (falla, vehículo, fotos, GPS),
lo ven los mecánicos disponibles cercanos, el **primero que acepta** se lo queda, el cliente lo sigue en vivo en el mapa,
se finaliza y se califica. Backend: Supabase. Tema: FlexColorScheme `blumineBlue`, forzado a oscuro.
**Restricción: 1 persona, 1 semana** → solo lo listado aquí; nada de pagos, push con la app cerrada ni chat.

## Decisiones tomadas
| Tema | Decisión |
|---|---|
| Asignación | Primero que acepte (RPC atómica en Postgres evita que dos mecánicos acepten el mismo) |
| Mapas | `flutter_map` + OpenStreetMap (tiles oscuros, sin API key) + `latlong2` |
| Tracking | Sí, vía Supabase Realtime. Pago: precio acordado se registra, se paga en efectivo |
| Estado | `provider` + `ChangeNotifier` (visto en clase) |
| Extras | Fotos cámara/galería en el aviso, foto de INE del mecánico, calificación, acelerómetro (choque) |
| Alertas | Solo con app abierta (Realtime + vibración) |
| Local | `sqflite` (singleton) + `shared_preferences` |
| Apps | Una app, rol elegido al registrarse |
| Pruebas | Android físico (+ un 2º dispositivo o emulador para el otro rol) |

## Cobertura de la rúbrica
| Requisito | Dónde |
|---|---|
| Imágenes | Logo/onboarding en `assets/`, fotos de la falla, avatar, INE |
| Scroll (listas/cuadrículas) | `ListView.builder` avisos cercanos e historial; `GridView.builder` tipos de falla; `CustomScrollView`+`SliverAppBar` perfil del mecánico |
| Navegación | Named Routes en `MaterialApp.routes`, `Drawer` |
| Datos entre pantallas | `pushNamed(arguments: servicio)`; `Navigator.pop(vehiculoSeleccionado)` con `await` |
| Formularios | Texto (nombre, descripción), numérico (año, precio), lógico (`Switch` "¿enciende el motor?", `Checkbox` especialidades, `Switch` disponible), fecha (`showDatePicker` fecha de nacimiento), `DropdownButton` marca |
| Gadgets (≥2) | GPS `geolocator`, cámara/galería `image_picker`, acelerómetro `sensors_plus` |
| Almacenamiento físico | `sqflite`: tabla `vehiculos` (Mis vehículos) + `historial_cache`; `shared_preferences`: rol, último radio de búsqueda, onboarding visto |
| BD vía web services | Supabase PostgreSQL vía PostgREST/Realtime (`supabase_flutter`) |
| Artefactos web + script BD | `supabase/migrations/*.sql` (tablas, RLS, buckets, RPCs) |

## Backend Supabase (script en `supabase/migrations/`)
Extensión `postgis`. Entidades:
- `perfiles` (id = auth.uid, rol `cliente|mecanico`, nombre, telefono, fecha_nacimiento, avatar_url)
- `mecanicos` (id → perfiles, especialidades text[], ine_url, disponible bool, ubicacion geography, calificacion_prom)
- `vehiculos` (cliente_id, marca, modelo, anio, placas, color) — espejo de la tabla local sqflite
- `servicios` (cliente_id, mecanico_id null, vehiculo_desc, tipo_falla, descripcion, motor_enciende bool, ubicacion geography, mecanico_lat/lng, estado, precio_acordado, creado_en, aceptado_en, finalizado_en)
- `fotos_servicio` (servicio_id, url)
- `calificaciones` (servicio_id, autor_id, destinatario_id, estrellas 1-5, comentario)

Estados: `pendiente → aceptado → en_camino → en_sitio → finalizado | cancelado`.
RPCs (los "artefactos web"):
- `avisos_cercanos(lat, lng, radio_km)` → servicios pendientes con distancia (`ST_DWithin`).
- `aceptar_servicio(servicio_id)` → `UPDATE ... WHERE estado='pendiente' AND mecanico_id IS NULL` y regresa si ganó.
- Trigger que recalcula `calificacion_prom`.
Storage buckets: `fotos-servicio`, `avatares`, `ine` (privado). RLS en todas las tablas.

Reglas de negocio (van al PDF): un servicio activo por cliente y por mecánico; radio por defecto 10 km; aviso pendiente >30 min se considera expirado; el mecánico necesita INE subida para ponerse disponible; solo se califica un servicio finalizado, una vez por parte.

## Estructura Flutter (Feature-First, como en clase)
```
lib/
  main.dart                 Supabase.initialize + runApp
  app/  app.dart (MaterialApp, themeMode: dark)  routes.dart  theme.dart (AppTheme pegado)
  core/ supabase_client.dart  local_db.dart (singleton sqflite)  prefs.dart  location_service.dart
  features/
    auth/      login, registro (rol + fecha), registro_mecanico (especialidades, INE con cámara)
    cliente/   home_cliente (mapa + botón SOS + acelerómetro), mis_vehiculos, nuevo_aviso, seguimiento
    mecanico/  home_mecanico (switch disponible + lista avisos), detalle_aviso (fotos, mapa, aceptar), servicio_activo (envía ubicación)
    servicio/  servicio_model (fromJson/toJson), servicio_repository, servicio_provider, calificar, historial
```
Paquetes: `flex_color_scheme`, `cupertino_ui` (lo importa el tema), `supabase_flutter`, `provider`, `geolocator`, `flutter_map`, `latlong2`, `image_picker`, `sensors_plus`, `sqflite`, `path`, `shared_preferences`.
Riesgo: el tema usa `material_ui`/`cupertino_ui` (Flutter desacoplado); verificar al primer `flutter pub get` que `flex_color_scheme` 9 resuelve con ellos.
Claves: `SUPABASE_URL`/`SUPABASE_ANON_KEY` en `env.json` (gitignored) con `--dart-define-from-file`.

Flujos clave:
- Tracking: el mecánico en `servicio_activo` usa `Geolocator.getPositionStream` y actualiza `servicios.mecanico_lat/lng`; el cliente escucha con `supabase.from('servicios').stream(primaryKey:['id']).eq('id', id)`.
- Avisos en vivo: el mecánico disponible se suscribe a INSERTs en `servicios` y al recibir uno vuelve a llamar `avisos_cercanos`.
- Acelerómetro: en `home_cliente`, `userAccelerometerEventStream`; magnitud > umbral (constante ajustable para la demo) → diálogo "¿Tuviste un percance?" que abre `nuevo_aviso`.

## CLAUDE.md — sección a agregar (al ejecutar)
Al final del CLAUDE.md genérico: resumen del proyecto, stack, comandos (`flutter run --dart-define-from-file=env.json`, `flutter analyze`), estructura Feature-First, convenciones (Named Routes, Provider, código y UI en español, `const` donde se pueda), "usa lo visto en clase antes que alternativas", reglas de negocio, que el esquema vive solo en `supabase/migrations/` (nunca cambios manuales sin migración), y uso del MCP de Supabase.

## Conectar el MCP de Supabase
1. Crear el proyecto en supabase.com y copiar el *Project ref* (Settings → General).
2. En una terminal en la carpeta del proyecto:
   `claude mcp add --scope project --transport http supabase "https://mcp.supabase.com/mcp?project_ref=<REF>"`
   (Funciona con el plan gratis. Ojo: el proyecto gratis se pausa tras ~7 días sin actividad; reactivarlo desde el dashboard antes de grabar el video o presentar. Branching sí es de pago y no lo usamos.)
3. Al abrir una nueva sesión, autorizar el login de Supabase en el navegador (OAuth). Con eso Claude puede listar tablas, aplicar migraciones, correr SQL y revisar logs/advisors de seguridad.

## Calendario (7 días)
1. Supabase + MCP, migración inicial, dependencias, tema, rutas, estructura, login/registro con roles.
2. Registro de mecánico (INE con cámara, especialidades), Mis vehículos (sqflite + Supabase).
3. Nuevo aviso (formulario, fotos, GPS, subida a Storage); home mecánico con avisos cercanos + Realtime.
4. Detalle del aviso + aceptar (RPC), mapa, tracking en vivo.
5. Cambios de estado, finalizar, calificación, historial, acelerómetro.
6. Imágenes/pulido, manejo de errores, prueba con 2 dispositivos.
7. PDF (resumen, requerimientos, reglas, diagrama de implementación), exportar script de BD, video.

## Verificación
- `flutter analyze` sin errores al cerrar cada día.
- Recorrido completo con 2 dispositivos: registrar cliente y mecánico → mecánico disponible → cliente crea aviso con foto → aparece en el mecánico → aceptar → el cliente ve moverse el marcador → finalizar → calificar.
- Comprobar las filas y que la RLS bloquee accesos ajenos con `execute_sql` y los advisors de seguridad del MCP de Supabase.
- Modo avión: Mis vehículos sigue mostrándose desde sqflite.
