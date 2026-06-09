import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Environment configuration loader
/// Loads and provides access to environment variables from .env file
class EnvConfig {
  // Private constructor to prevent instantiation
  EnvConfig._();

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
  /// 
  /// Throws [FormatException] if .env file is malformed
  /// Throws [FileSystemException] if .env file is not found
  static Future<void> load() async {
    try {
      await dotenv.load(fileName: '.env');
    } on FileSystemException catch (e) {
      throw Exception(
        'Failed to load .env file. File not found.\n'
        'Make sure .env file exists in the root directory.\n'
        'Copy .env.example to .env and fill in your credentials.\n'
        'Error: $e'
      );
    } on FormatException catch (e) {
      throw Exception(
        'Failed to parse .env file. Check file format.\n'
        'Expected format:\n'
        'SUPABASE_URL=your_url\n'
        'SUPABASE_PUBLISHABLE_KEY=your_key\n'
        'Error: $e'
      );
    } catch (e) {
      throw Exception(
        'Failed to load .env file.\n'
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
