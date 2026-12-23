import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app_shell.dart';
import 'erp_repository.dart';
import 'strings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar_EG');
  await initializeDateFormatting('en_US');
  runApp(const DaftarApp());
}

class DaftarApp extends StatefulWidget {
  const DaftarApp({super.key});

  @override
  State<DaftarApp> createState() => _DaftarAppState();
}

class _DaftarAppState extends State<DaftarApp> {
  final ErpRepository _repository = ErpRepository();
  Object? _startupError;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _repository.initialize();
      if (mounted) setState(() => _ready = true);
    } catch (error) {
      if (mounted) setState(() => _startupError = error);
    }
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _repository,
      builder: (context, _) {
        final english = _repository.isEnglish;
        return MaterialApp(
          title: tr(english, 'appName'),
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF6D5CE8),
              surface: const Color(0xFFF7F8FC),
            ),
            scaffoldBackgroundColor: const Color(0xFFF7F8FC),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              elevation: 0,
              centerTitle: false,
            ),
            cardTheme: CardThemeData(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFFE9EDF3)),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9),
                borderSide: const BorderSide(color: Color(0xFFE5E9F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9),
                borderSide: const BorderSide(color: Color(0xFFE5E9F0)),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 12,
              ),
            ),
          ),
          home: Directionality(
            textDirection: english ? TextDirection.ltr : TextDirection.rtl,
            child: _startupError != null
                ? _StartupError(
                    error: _startupError!,
                    english: english,
                    retry: () {
                      setState(() => _startupError = null);
                      _initialize();
                    },
                  )
                : !_ready
                ? const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  )
                : AppShell(repository: _repository),
          ),
        );
      },
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({
    required this.error,
    required this.english,
    required this.retry,
  });

  final Object error;
  final bool english;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 44, color: Colors.red),
              const SizedBox(height: 12),
              Text(
                english
                    ? 'Could not open the local accounting database.'
                    : 'تعذر فتح قاعدة البيانات المحلية.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              SelectableText('$error', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: retry,
                child: Text(english ? 'Retry' : 'إعادة المحاولة'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
