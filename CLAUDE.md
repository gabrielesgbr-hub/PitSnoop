# CLAUDE.md

Behavioral guidelines to reduce common LLM coding mistakes. Merge with project-specific instructions as needed.

**Tradeoff:** These guidelines bias toward caution over speed. For trivial tasks, use judgment.

## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

## 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.

---

**These guidelines are working if:** fewer unnecessary changes in diffs, fewer rewrites due to overcomplication, and clarifying questions come before implementation rather than after mistakes.

---

# Proyecto: App tipo Uber para mecánicos

**Lee `docs/PLAN.md` antes de empezar cualquier tarea.** Es el plan aprobado (alcance, modelo de datos, rúbrica, calendario de 7 días). No agregues features fuera de ese plan sin preguntar.

## Contexto
- Proyecto final escolar de *Programación de dispositivos móviles*. 1 persona, 1 semana.
- Rúbrica: `references/ProyectoFinal_Moviles.docx`. Material de clase: `references/*.pdf`.
- Una sola app con dos roles (cliente / mecánico). El cliente varado envía un aviso (falla, vehículo, fotos, GPS); el primer mecánico cercano que acepta se lo queda; tracking en vivo; finalizar y calificar.

## Stack
- Flutter (usa `material_ui` / `cupertino_ui`, no `package:flutter/material.dart`).
- Supabase (Auth, PostgreSQL + PostGIS, Storage, Realtime) vía `supabase_flutter`.
- Tema: FlexColorScheme `blumineBlue`, siempre modo oscuro (`themeMode: ThemeMode.dark`).
- Estado: `provider` + `ChangeNotifier`. Mapas: `flutter_map` + OSM. Local: `sqflite` (singleton) + `shared_preferences`.

## Comandos
- Ejecutar: `flutter run --dart-define-from-file=env.json`
- Analizar: `flutter analyze` (debe quedar sin errores al terminar cada tarea)
- `env.json` (raíz, gitignored) tiene `SUPABASE_URL` y `SUPABASE_ANON_KEY`. Nunca uses ni pidas la `service_role` key.

## Convenciones
- **Prioriza lo visto en clase** (references/*.pdf) antes que alternativas: Named Routes en `MaterialApp.routes` con `arguments`, Provider, sqflite singleton, `Form`/`TextFormField`, `FutureBuilder`, `fromJson`/`toJson`, geolocator, image_picker, sensors_plus.
- Arquitectura **Feature-First**: `lib/app/`, `lib/core/`, `lib/features/<feature>/`.
- Nombres de código, UI y comentarios en español. Usa `const` donde se pueda.
- El esquema de BD vive **solo** en `supabase/migrations/*.sql`. Todo cambio de esquema es una nueva migración (aplicada con el MCP de Supabase); nunca cambios manuales sin archivo.
- RLS activado en todas las tablas.

## Reglas de negocio
- Un servicio activo a la vez por cliente y por mecánico.
- Radio de búsqueda por defecto: 10 km. Aviso pendiente > 30 min = expirado.
- Estados: `pendiente → aceptado → en_camino → en_sitio → finalizado | cancelado`.
- Aceptar es atómico (RPC `aceptar_servicio`): gana el primero.
- El mecánico necesita INE subida para ponerse disponible.
- Solo se califica un servicio finalizado, una vez por parte.

## Supabase MCP
Configurado a nivel proyecto (`.mcp.json`). Úsalo para aplicar migraciones, correr SQL de verificación y revisar los advisors de seguridad. Plan gratis: si el proyecto está pausado, pedirle al usuario que lo reactive en el dashboard.