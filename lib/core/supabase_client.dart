import 'package:supabase_flutter/supabase_flutter.dart';

/// Claves leídas de `env.json` con `--dart-define-from-file=env.json`.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> inicializarSupabase() async {
  if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
    throw StateError(
      'Faltan las claves de Supabase. Ejecuta: '
      'flutter run --dart-define-from-file=env.json',
    );
  }
  // `publishableKey` acepta tanto la anon key como la nueva sb_publishable_.
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
}

/// Acceso corto al cliente de Supabase.
SupabaseClient get supabase => Supabase.instance.client;
