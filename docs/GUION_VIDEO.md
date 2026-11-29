# Guion del video — partes 2 y 3 (≈ 4–6 min)

Preparación antes de grabar:
- Proyecto de Supabase activo (si está pausado: dashboard → Restore).
- App corriendo en el celular con sesión de **cliente** que ya tenga 1–2 vehículos y algún servicio en el historial.
- Abiertos en VS Code / Android Studio los archivos en el orden de abajo.
- Pestaña del navegador en el dashboard de Supabase (Table Editor).
- Opcional (se ve muy bien): Android Studio → **App Inspection → Database Inspector** con el celular conectado.

---

## Parte 2 — Almacenamiento en el dispositivo (≈ 2 min)

**Frase de entrada:** "La app guarda información en el teléfono de dos formas: una base de datos SQLite con `sqflite` para datos estructurados, y `SharedPreferences` para configuraciones simples, tal como vimos en clase."

### 2.1 SQLite — `lib/core/local_db.dart`
- **L4–7:** "Patrón **Singleton**: `LocalDb.instancia` garantiza una sola conexión a la base para toda la app."
- **L15–25:** "`db` abre la base solo la primera vez (`??=`). El archivo vive en la carpeta de bases de datos del teléfono (`getDatabasesPath`)."
- **L27–30 y L49–62:** "Al crearse, genera la tabla `vehiculos`…"
- **L37–47:** "…y `historial_cache`, que guarda cada servicio terminado como JSON."
- **L10–11 y L33–35:** "Tiene versionado: si alguien tenía la versión 1, `onUpgrade` le agrega solo la tabla que le faltaba."

### 2.2 Operaciones — `lib/features/cliente/vehiculos_local.dart`
- **L9–17:** `query` con `where`/`whereArgs` (consulta parametrizada, evita inyección SQL) y `fromJson` para convertir filas en objetos.
- **L20–27:** "`reemplazarTodos` usa un **Batch**: borra y vuelve a insertar en una sola transacción."
- **L29–39:** `insert` con `ConflictAlgorithm.replace` y `delete`.
- (Mencionar que `lib/features/servicio/historial_local.dart` hace lo mismo con el historial, usando `jsonEncode`/`jsonDecode`.)

### 2.3 Para qué sirve — modo offline
- `lib/features/cliente/vehiculos_repository.dart` **L5:** "Supabase es la fuente de verdad; sqflite, la copia offline." **L13–18:** al sincronizar, guarda la copia local.
- `lib/features/cliente/vehiculos_provider.dart` **L19–32:** "Primero muestra lo local y luego intenta sincronizar; si no hay internet, se queda con lo local y marca `sinConexion`."
- **DEMO:** activar **modo avión** → abrir *Mis vehículos* e *Historial* → siguen apareciendo. Desactivarlo.
- (Opcional) **Database Inspector:** mostrar `snoop_routes.db` con las tablas `vehiculos` e `historial_cache` y sus filas.

### 2.4 SharedPreferences — `lib/core/prefs.dart`
- **L4–6:** tres claves: rol del usuario, radio de búsqueda y si ya vio el onboarding.
- **L8–16:** `getBool`/`setBool` del onboarding. **L18–29:** radio con valor por defecto de 10 km (regla de negocio). **L31–45:** el rol, "para saber qué interfaz abrir aunque no haya internet".
- "Solo tipos primitivos y datos pequeños, por eso los vehículos van en SQLite y no aquí."

---

## Parte 3 — Artefactos web y base de datos (≈ 3 min)

**Frase de entrada:** "El backend es **Supabase**, un backend como servicio sobre **PostgreSQL**. Expone automáticamente una API REST de mis tablas y funciones, y además da Auth, Storage para fotos y Realtime."

### 3.1 Conexión — `lib/core/supabase_client.dart` y `lib/main.dart`
- `supabase_client.dart` **L3–5:** "La URL y la clave pública vienen de `env.json` con `--dart-define-from-file`; no están escritas en el código."
- **L7–16:** `Supabase.initialize`. `main.dart` **L13–15:** se inicializa antes de arrancar la app.

### 3.2 Script de base de datos — `supabase/migrations/20261128002212_esquema_inicial.sql`
"Este archivo es el **script de la base de datos**: crea todo desde cero."
- **L6:** extensión **PostGIS** para cálculos geográficos.
- **L19–108:** 6 tablas (`perfiles`, `mecanicos`, `vehiculos`, `servicios`, `fotos_servicio`, `calificaciones`). Detenerse en **`servicios` L58–78**: llaves foráneas, `check` de coordenadas, columna `ubicacion` calculada como punto geográfico.
- **L83–87:** "Regla de negocio en la propia BD: índice único → un solo servicio activo por cliente y por mecánico."
- **L166–232:** triggers: expira avisos de más de 30 min y **valida las transiciones de estado** (`pendiente → aceptado → en_camino…`). **L236–251:** recalcula el promedio de calificación.
- **L346–403:** **RLS**: "cada usuario solo ve y modifica lo suyo; por ejemplo, los vehículos solo los ve su dueño (L365–367)."
- **L408:** Realtime activado para `servicios`. **L413–430:** buckets de Storage; cada usuario solo escribe en su carpeta.

### 3.3 Artefactos web (RPCs = servicios web) — mismo archivo
- **`avisos_cercanos` L262–291:** "Recibe latitud, longitud y radio, y con `st_dwithin` regresa los avisos pendientes dentro del radio, ordenados por distancia."
- **`aceptar_servicio` L293–317:** "El `UPDATE … WHERE estado = 'pendiente' AND mecanico_id IS NULL` es **atómico**: si dos mecánicos aceptan al mismo tiempo, solo uno gana (`return found`)."
- **L319–322:** solo usuarios autenticados pueden llamarlas.

### 3.4 Consumo desde la app — `lib/features/servicio/servicio_repository.dart`
Ir mostrando cada operación (CRUD + RPC + Storage + Realtime):
- **Insertar** L23–36: crea el aviso (`insert().select().single()`) y traduce el error `23505` a "Ya tienes un aviso activo".
- **Storage** L38–54: sube las fotos al bucket y registra su URL en `fotos_servicio`.
- **Consultar** L58–68 y L147–158: servicio activo e historial (el historial además se guarda en SQLite → conecta con la parte 2).
- **RPC** L82–90 `aceptar_servicio` y L174–181 `avisos_cercanos`.
- **Actualizar** L110–115 (ubicación del mecánico para el tracking) y L118–126 (cambio de estado).
- **Realtime** L70–74 (`stream` del servicio para el seguimiento en vivo) y L184–192 (avisos nuevos para el mecánico).

### 3.5 DEMO en vivo (cierra con fuerza)
1. En la app (cliente) crea un aviso con foto.
2. En el dashboard: **Table Editor → `servicios`** → aparece la fila nueva; **`fotos_servicio`** → su URL; **Storage → `fotos-servicio`** → la imagen.
3. (Si tienes el 2º dispositivo) el mecánico lo acepta → refresca la tabla y el `estado` cambia a `aceptado`.
4. Opcional: **Database → Functions** para mostrar `avisos_cercanos` y `aceptar_servicio` registradas en el servidor.

**Cierre:** "Así, la app combina almacenamiento local con SQLite y SharedPreferences para funcionar sin internet, y una base de datos PostgreSQL en la nube consumida mediante servicios web REST, RPC y Realtime."
