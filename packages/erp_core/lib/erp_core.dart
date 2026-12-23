import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

export 'src/cloud_app.dart' show ErpCoreApp;
export 'src/cloud_repository.dart' show ErpCloudRepository;
export 'src/models.dart';
export 'src/strings.dart' show tr;

Future<SupabaseClient> initializeErpSupabase({
  required String url,
  required String publishableKey,
}) async {
  await initializeDateFormatting('en_US');
  await initializeDateFormatting('ar_EG');
  await Supabase.initialize(url: url, publishableKey: publishableKey);
  return Supabase.instance.client;
}
