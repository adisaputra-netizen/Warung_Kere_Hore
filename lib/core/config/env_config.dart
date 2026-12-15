/// Konfigurasi kredensial environment aplikasi Warung Kere Hore.
///
/// Sesuai aturan keamanan `AGENTS.md`, seluruh URL dan API key dilarang
/// di-hardcode di dalam kode sumber dan wajib disuplai saat kompilasi/eksekusi
/// melalui `--dart-define`.
class EnvConfig {
  const EnvConfig._();

  /// URL proyek Supabase dari `--dart-define=SUPABASE_URL=...`.
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Anon public key Supabase dari `--dart-define=SUPABASE_ANON_KEY=...`.
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Bernilai `true` apabila kedua variabel environment sudah terisi.
  static bool get isConfigured =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  /// Memvalidasi kelengkapan dan format dasar kredensial environment.
  ///
  /// Melempar [StateError] apabila `SUPABASE_URL` atau `SUPABASE_ANON_KEY`
  /// belum disuplai melalui `--dart-define` atau format URL tidak valid.
  static void validate() {
    final missingKeys = <String>[];

    if (supabaseUrl.trim().isEmpty) {
      missingKeys.add('SUPABASE_URL');
    }
    if (supabaseAnonKey.trim().isEmpty) {
      missingKeys.add('SUPABASE_ANON_KEY');
    }

    if (missingKeys.isNotEmpty) {
      throw StateError(
        'Variabel environment wajib belum diatur: ${missingKeys.join(', ')}.\n'
        'Jalankan dengan: flutter run '
        '--dart-define=SUPABASE_URL=<url_supabase> '
        '--dart-define=SUPABASE_ANON_KEY=<anon_key_supabase>',
      );
    }

    final parsedUri = Uri.tryParse(supabaseUrl.trim());
    if (parsedUri == null ||
        (!parsedUri.isScheme('https') && !parsedUri.isScheme('http')) ||
        parsedUri.host.isEmpty) {
      throw StateError(
        'Format SUPABASE_URL tidak valid. Pastikan menggunakan URL lengkap '
        '(contoh: https://<project-ref>.supabase.co).',
      );
    }
  }
}
