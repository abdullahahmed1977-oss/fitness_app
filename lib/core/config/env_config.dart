import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Environment configuration loader
/// Loads and provides access to environment variables from .env file
class EnvConfig {
  /// Supabase project URL
  static String get supabaseUrl => dotenv.env['SUPABASE_URL'] ?? '';

  /// Supabase publishable (anon) key
  static String get supabaseKey => dotenv.env['SUPABASE_PUBLISHABLE_KEY'] ?? '';

  /// Check if environment is properly configured
  static bool get isConfigured => 
      supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;

  /// Load environment variables from .env file
  /// 
  /// Should be called before app initialization:
  /// ```dart
  /// await EnvConfig.load();
  /// ```
  static Future<void> load() async {
    try {
      await dotenv.load(fileName: '.env');
    } catch (e) {
      throw Exception(
        'Failed to load .env file. '
        'Make sure .env file exists in the root directory with:\n'
        'SUPABASE_URL=your_url\n'
        'SUPABASE_PUBLISHABLE_KEY=your_key\n'
        'Error: $e'
      );
    }
  }

  /// Validate that all required environment variables are set
  static void validate() {
    if (!isConfigured) {
      throw Exception(
        'Environment not configured! '
        'Please check your .env file contains:\n'
        '- SUPABASE_URL\n'
        '- SUPABASE_PUBLISHABLE_KEY'
      );
    }
  }
}
