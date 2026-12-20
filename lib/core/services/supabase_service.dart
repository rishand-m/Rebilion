
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/app_config.dart';

class SupabaseService {
  SupabaseService._();

  static Future<void> initialize() {
    return Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
