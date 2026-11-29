import 'package:supabase_flutter/supabase_flutter.dart';

/// Claves de env.json (--dart-define-from-file).
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> inicializarSupabase() async {
  if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
    throw StateError(
      'Faltan las claves de Supabase. Ejecuta: '
      'flutter run --dart-define-from-file=env.json',
    );
  }
  // publishableKey también acepta la anon key.
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
}

SupabaseClient get supabase => Supabase.instance.client;
