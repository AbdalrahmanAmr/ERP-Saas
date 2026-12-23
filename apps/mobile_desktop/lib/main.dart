import 'package:erp_core/erp_core.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  if (url.isEmpty || publishableKey.isEmpty) {
    runApp(const ErpCoreApp());
    return;
  }

  try {
    final client = await initializeErpSupabase(
      url: url,
      publishableKey: publishableKey,
    );
    runApp(ErpCoreApp(client: client));
  } catch (error) {
    runApp(ErpCoreApp(configurationError: error.toString()));
  }
}
