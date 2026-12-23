import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'cloud_repository.dart';
import 'models.dart';
import 'strings.dart';

class ErpCoreApp extends StatefulWidget {
  const ErpCoreApp({this.client, this.configurationError, super.key});

  final SupabaseClient? client;
  final String? configurationError;

  @override
  State<ErpCoreApp> createState() => _ErpCoreAppState();
}

class _ErpCoreAppState extends State<ErpCoreApp> {
  final ValueNotifier<bool> _english = ValueNotifier(false);

  @override
  void dispose() {
    _english.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: _english,
    builder: (context, english, _) => MaterialApp(
      title: tr(english, 'app'),
      debugShowCheckedModeBanner: false,
      builder: (context, child) => Directionality(
        textDirection: english ? ui.TextDirection.ltr : ui.TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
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
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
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
      home: widget.client == null
          ? _ConfigurationScreen(
              english: english,
              details: widget.configurationError,
              onLanguage: () => _english.value = !_english.value,
            )
          : _AuthGate(
              client: widget.client!,
              english: english,
              language: _english,
              onLanguage: () => _english.value = !_english.value,
            ),
    ),
  );
}

class _ConfigurationScreen extends StatelessWidget {
  const _ConfigurationScreen({
    required this.english,
    required this.onLanguage,
    this.details,
  });

  final bool english;
  final VoidCallback onLanguage;
  final String? details;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(english, 'app')),
      actions: [
        TextButton(onPressed: onLanguage, child: Text(english ? 'عربي' : 'EN')),
      ],
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_outlined,
                  size: 44,
                  color: Color(0xFF6D5CE8),
                ),
                const SizedBox(height: 14),
                Text(
                  tr(english, 'cloudConfigMissing'),
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  tr(english, 'cloudConfigHelp'),
                  textAlign: TextAlign.center,
                ),
                if (details != null) ...[
                  const SizedBox(height: 12),
                  SelectableText(details!, textAlign: TextAlign.center),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _AuthGate extends StatefulWidget {
  const _AuthGate({
    required this.client,
    required this.english,
    required this.language,
    required this.onLanguage,
  });

  final SupabaseClient client;
  final bool english;
  final ValueNotifier<bool> language;
  final VoidCallback onLanguage;

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  StreamSubscription<AuthState>? _subscription;
  bool _signedIn = false;

  @override
  void initState() {
    super.initState();
    _signedIn = widget.client.auth.currentSession != null;
    _subscription = widget.client.auth.onAuthStateChange.listen((_) {
      if (mounted) {
        setState(() => _signedIn = widget.client.auth.currentSession != null);
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _signedIn
      ? _CompanyChooser(
          client: widget.client,
          english: widget.english,
          language: widget.language,
          onLanguage: widget.onLanguage,
        )
      : _AuthScreen(
          client: widget.client,
          english: widget.english,
          onLanguage: widget.onLanguage,
        );
}

class _AuthScreen extends StatefulWidget {
  const _AuthScreen({
    required this.client,
    required this.english,
    required this.onLanguage,
  });

  final SupabaseClient client;
  final bool english;
  final VoidCallback onLanguage;

  @override
  State<_AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<_AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _creatingAccount = false;
  bool _busy = false;
  String? _message;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      if (_creatingAccount) {
        final response = await widget.client.auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
          data: {'display_name': _name.text.trim()},
        );
        if (response.session == null) {
          setState(() => _message = tr(widget.english, 'confirmEmail'));
        }
      } else {
        await widget.client.auth.signInWithPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
    } on AuthException catch (error) {
      setState(() => _error = error.message);
    } catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(en, 'app')),
        actions: [
          TextButton(
            onPressed: widget.onLanguage,
            child: Text(en ? 'عربي' : 'EN'),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 42,
                        color: Color(0xFF6D5CE8),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        tr(en, _creatingAccount ? 'signup' : 'login'),
                        style: Theme.of(context).textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      if (_creatingAccount) ...[
                        TextFormField(
                          controller: _name,
                          decoration: InputDecoration(
                            labelText: tr(en, 'fullName'),
                          ),
                          validator: (value) => _required(value, en),
                        ),
                        const SizedBox(height: 10),
                      ],
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(labelText: tr(en, 'email')),
                        validator: (value) =>
                            value == null || !value.contains('@')
                            ? tr(en, 'email')
                            : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _password,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: tr(en, 'password'),
                        ),
                        validator: (value) => value == null || value.length < 6
                            ? tr(en, 'password')
                            : null,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        _ErrorBox(message: _error!),
                      ],
                      if (_message != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _message!,
                          style: const TextStyle(color: Colors.green),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                tr(en, _creatingAccount ? 'signup' : 'login'),
                              ),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                _creatingAccount = !_creatingAccount;
                                _error = null;
                                _message = null;
                              }),
                        child: Text(
                          tr(en, _creatingAccount ? 'login' : 'createAccount'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompanyChooser extends StatefulWidget {
  const _CompanyChooser({
    required this.client,
    required this.english,
    required this.language,
    required this.onLanguage,
  });

  final SupabaseClient client;
  final bool english;
  final ValueNotifier<bool> language;
  final VoidCallback onLanguage;

  @override
  State<_CompanyChooser> createState() => _CompanyChooserState();
}

class _CompanyChooserState extends State<_CompanyChooser> {
  late final ErpCloudRepository _repository = ErpCloudRepository(
    widget.client,
    '',
  );
  List<ErpCompany> _companies = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final companies = await _repository.loadCompanies();
      if (mounted) setState(() => _companies = companies);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createCompany() async {
    final values = await _showForm(
      context,
      english: widget.english,
      title: tr(widget.english, 'createCompany'),
      fields: [_FieldSpec('name', tr(widget.english, 'companyName'))],
    );
    if (values == null) return;
    try {
      final companyId = await _repository.createCompany(values['name']!);
      await _load();
      ErpCompany? company;
      for (final item in _companies) {
        if (item.id == companyId) {
          company = item;
          break;
        }
      }
      if (company != null && mounted) _openCompany(company);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  void _openCompany(ErpCompany company) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ValueListenableBuilder<bool>(
          valueListenable: widget.language,
          builder: (context, english, _) => _CloudWorkspacePage(
            client: widget.client,
            company: company,
            english: english,
            onLanguage: widget.onLanguage,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(en, 'companies')),
        actions: [
          TextButton(
            onPressed: widget.onLanguage,
            child: Text(en ? 'عربي' : 'EN'),
          ),
          IconButton(
            tooltip: tr(en, 'signout'),
            onPressed: widget.client.auth.signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                tr(en, 'setupCompany'),
                style: TextStyle(color: Colors.blueGrey.shade600),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _createCompany,
                icon: const Icon(Icons.add_business_outlined),
                label: Text(tr(en, 'createCompany')),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                _ErrorBox(message: _error!),
              ],
              const SizedBox(height: 14),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_companies.isEmpty)
                _InfoCard(text: tr(en, 'noCompanies'))
              else
                ..._companies.map(
                  (company) => Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFF1EFFF),
                        child: Icon(Icons.apartment, color: Color(0xFF6D5CE8)),
                      ),
                      title: Text(company.name),
                      subtitle: Text(
                        '${tr(en, 'role')}: ${tr(en, company.role)} · ${company.currency}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openCompany(company),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CloudWorkspacePage extends StatefulWidget {
  const _CloudWorkspacePage({
    required this.client,
    required this.company,
    required this.english,
    required this.onLanguage,
  });

  final SupabaseClient client;
  final ErpCompany company;
  final bool english;
  final VoidCallback onLanguage;

  @override
  State<_CloudWorkspacePage> createState() => _CloudWorkspacePageState();
}

class _CloudWorkspacePageState extends State<_CloudWorkspacePage> {
  static const _pages = [
    'dashboard',
    'accounts',
    'journal',
    'sales',
    'purchases',
    'inventory',
    'employees',
    'reports',
    'glossary',
    'team',
    'settings',
  ];

  static const _icons = [
    Icons.space_dashboard_outlined,
    Icons.account_tree_outlined,
    Icons.receipt_long_outlined,
    Icons.point_of_sale_outlined,
    Icons.shopping_bag_outlined,
    Icons.inventory_2_outlined,
    Icons.groups_outlined,
    Icons.bar_chart_outlined,
    Icons.menu_book_outlined,
    Icons.people_alt_outlined,
    Icons.settings_outlined,
  ];

  late final ErpCloudRepository _repository = ErpCloudRepository(
    widget.client,
    widget.company.id,
  );
  late ErpCompany _company = widget.company;
  ErpWorkspaceData _data = ErpWorkspaceData.empty;
  bool _loading = true;
  String? _error;
  int _dataRevision = 0;
  int _selectedPage = 0;
  Timer? _refreshTimer;

  bool get en => widget.english;

  @override
  void initState() {
    super.initState();
    _load();
    _repository.subscribe(_onRealtime);
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    unawaited(_repository.unsubscribe());
    super.dispose();
  }

  void _onRealtime() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer(const Duration(milliseconds: 350), _load);
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _repository.loadWorkspace();
      if (mounted) {
        setState(() {
          _data = data;
          _dataRevision++;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr(en, 'posted'))));
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  String _pageLabel(String page) => tr(en, page);

  void _selectPage(int index, {bool closeDrawer = false}) {
    setState(() => _selectedPage = index);
    if (closeDrawer) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final desktop = constraints.maxWidth >= 900;
      return Scaffold(
        appBar: AppBar(
          title: Text(_pageLabel(_pages[_selectedPage])),
          actions: [
            IconButton(
              tooltip: tr(en, 'companies'),
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.business_outlined),
            ),
            IconButton(
              tooltip: tr(en, 'refresh'),
              onPressed: _load,
              icon: const Icon(Icons.refresh),
            ),
            TextButton(
              onPressed: widget.onLanguage,
              child: Text(en ? 'عربي' : 'EN'),
            ),
            IconButton(
              tooltip: tr(en, 'signout'),
              onPressed: () async {
                await widget.client.auth.signOut();
                if (context.mounted) Navigator.of(context).pop();
              },
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        drawer: desktop
            ? null
            : Drawer(child: SafeArea(child: _navigation(mobile: true))),
        body: Row(
          children: [
            if (desktop)
              SizedBox(
                width: 245,
                child: Material(
                  color: Colors.white,
                  child: SafeArea(child: _navigation()),
                ),
              ),
            if (desktop)
              const VerticalDivider(
                width: 1,
                thickness: 1,
                color: Color(0xFFE9EDF3),
              ),
            Expanded(child: _pageBody()),
          ],
        ),
      );
    },
  );

  Widget _navigation({bool mobile = false}) => Column(
    children: [
      if (mobile)
        DrawerHeader(
          decoration: const BoxDecoration(color: Color(0xFFF1EFFF)),
          child: Align(
            alignment: AlignmentDirectional.bottomStart,
            child: Text(
              '${tr(en, 'app')} · ${_company.name}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        )
      else
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 10, 14),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFF6D5CE8),
                foregroundColor: Colors.white,
                child: Text('د'),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  _company.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 9),
          itemCount: _pages.length,
          itemBuilder: (context, index) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: ListTile(
              selected: index == _selectedPage,
              selectedColor: const Color(0xFF5D4BD8),
              selectedTileColor: const Color(0xFFF1EFFF),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
              leading: Icon(_icons[index], size: 20),
              title: Text(
                _pageLabel(_pages[index]),
                style: const TextStyle(fontSize: 13),
              ),
              onTap: () => _selectPage(index, closeDrawer: mobile),
            ),
          ),
        ),
      ),
      if (!mobile)
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            tr(en, 'online'),
            style: const TextStyle(color: Colors.green, fontSize: 11),
          ),
        ),
    ],
  );

  Widget _pageBody() {
    if (_error != null) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ErrorBox(message: _error!),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                  label: Text(tr(en, 'refresh')),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (_loading && _data.accounts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final page = _pages[_selectedPage];
    return switch (page) {
      'dashboard' => _dashboard(),
      'accounts' => _accounts(),
      'journal' => _journal(),
      'sales' => _documents(sales: true),
      'purchases' => _documents(sales: false),
      'inventory' => _inventory(),
      'employees' => _employees(),
      'reports' => _reports(),
      'glossary' => _glossary(),
      'team' => _team(),
      'settings' => _settings(),
      _ => _dashboard(),
    };
  }

  Widget _pageContent(String title, Widget child) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(title, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 15),
      child,
    ],
  );

  double _balance(ErpAccount account) {
    var value = account.openingBalance;
    for (final entry in _data.entries) {
      for (final line in entry.lines) {
        if (line.accountId == account.id) value += line.debit - line.credit;
      }
    }
    return value;
  }

  double _typeTotal(String type) => _data.accounts
      .where((account) => account.type == type)
      .fold(0, (total, account) => total + _balance(account).abs());

  String _money(double amount) => NumberFormat.currency(
    locale: en ? 'en_US' : 'ar_EG',
    name: _company.currency,
    decimalDigits: 2,
  ).format(amount);

  String _date(DateTime date) =>
      DateFormat.yMMMd(en ? 'en_US' : 'ar_EG').format(date);

  Widget _dashboard() {
    final revenue = _typeTotal('revenue');
    final expenses = _typeTotal('expense');
    final cash = _data.accounts
        .where(
          (account) =>
              account.type == 'assets' &&
              RegExp(r'cash|bank|نقد|بنك', caseSensitive: false).hasMatch(
                '${account.nameEnglish} ${account.nameArabic} ${account.code}',
              ),
        )
        .fold(0.0, (sum, account) => sum + _balance(account));
    final stats = [
      _Metric(
        tr(en, 'revenue'),
        _money(revenue),
        Icons.trending_up,
        const Color(0xFF6D5CE8),
      ),
      _Metric(
        tr(en, 'expenses'),
        _money(expenses),
        Icons.trending_down,
        const Color(0xFFD58A45),
      ),
      _Metric(
        tr(en, 'netProfit'),
        _money(revenue - expenses),
        Icons.account_balance_wallet_outlined,
        const Color(0xFF20A879),
      ),
      _Metric(
        tr(en, 'cash'),
        _money(cash),
        Icons.payments_outlined,
        Colors.blue,
      ),
    ];
    return _pageContent(
      '${tr(en, 'welcome')} · ${_company.name}',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(en, 'overview'),
            style: TextStyle(color: Colors.blueGrey.shade600),
          ),
          const SizedBox(height: 13),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth > 900
                  ? (constraints.maxWidth - 36) / 4
                  : constraints.maxWidth > 570
                  ? (constraints.maxWidth - 12) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: stats
                    .map(
                      (metric) =>
                          SizedBox(width: width, child: _metricCard(metric)),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 15),
          _section(
            tr(en, 'quickActions'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _action(tr(en, 'newEntry'), Icons.add, _addJournalEntry),
                _action(
                  tr(en, 'newInvoice'),
                  Icons.point_of_sale,
                  () => _addDocument(sales: true),
                ),
                _action(
                  tr(en, 'newBill'),
                  Icons.shopping_bag,
                  () => _addDocument(sales: false),
                ),
                _action(
                  tr(en, 'newExpense'),
                  Icons.remove_circle_outline,
                  _addExpense,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _section(
            tr(en, 'recentEntries'),
            _data.entries.isEmpty
                ? _empty()
                : Column(
                    children: _data.entries.take(5).map((entry) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFF1EFFF),
                          child: Icon(
                            Icons.swap_horiz,
                            color: Color(0xFF6D5CE8),
                          ),
                        ),
                        title: Text(entry.description),
                        subtitle: Text(
                          '${entry.number} · ${_date(entry.date)}',
                        ),
                        trailing: Text(_money(entry.debitTotal)),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _metricCard(_Metric metric) => Card(
    child: Padding(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(metric.label)),
              Icon(metric.icon, color: metric.color),
            ],
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              metric.value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _company.currency,
            style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 11),
          ),
        ],
      ),
    ),
  );

  Widget _action(String label, IconData icon, VoidCallback action) =>
      OutlinedButton.icon(
        onPressed: action,
        icon: Icon(icon, size: 17),
        label: Text(label),
      );

  Widget _accounts() => _pageContent(
    tr(en, 'accounts'),
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_canWrite)
          FilledButton.icon(
            onPressed: _addAccount,
            icon: const Icon(Icons.add),
            label: Text(tr(en, 'newAccount')),
          ),
        const SizedBox(height: 10),
        _section(
          tr(en, 'accounts'),
          _data.accounts.isEmpty
              ? _empty()
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: [
                      DataColumn(label: Text(tr(en, 'accountCode'))),
                      DataColumn(label: Text(tr(en, 'account'))),
                      DataColumn(label: Text(tr(en, 'accountType'))),
                      DataColumn(label: Text(tr(en, 'balance'))),
                    ],
                    rows: _data.accounts
                        .map(
                          (account) => DataRow(
                            cells: [
                              DataCell(Text(account.code)),
                              DataCell(Text(account.name(en))),
                              DataCell(Text(_accountTypeLabel(account.type))),
                              DataCell(Text(_money(_balance(account).abs()))),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
        ),
      ],
    ),
  );

  Widget _journal() => _pageContent(
    tr(en, 'journal'),
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_canWrite)
          FilledButton.icon(
            onPressed: _addJournalEntry,
            icon: const Icon(Icons.add),
            label: Text(tr(en, 'newEntry')),
          ),
        const SizedBox(height: 10),
        _section(
          tr(en, 'journal'),
          _data.entries.isEmpty
              ? _empty()
              : Column(
                  children: _data.entries.map((entry) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.receipt_long_outlined),
                      title: Text(entry.description),
                      subtitle: Text('${entry.number} · ${_date(entry.date)}'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(_money(entry.debitTotal)),
                          Text(
                            entry.isBalanced
                                ? tr(en, 'posted')
                                : tr(en, 'balancedError'),
                            style: TextStyle(
                              fontSize: 10,
                              color: entry.isBalanced
                                  ? Colors.green
                                  : Colors.red,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    ),
  );

  Widget _documents({required bool sales}) {
    final documents = sales ? _data.sales : _data.purchases;
    final pageKey = sales ? 'sales' : 'purchases';
    return _pageContent(
      tr(en, pageKey),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_canWrite)
            FilledButton.icon(
              onPressed: () => _addDocument(sales: sales),
              icon: const Icon(Icons.add),
              label: Text(tr(en, sales ? 'newInvoice' : 'newBill')),
            ),
          const SizedBox(height: 10),
          _section(
            tr(en, pageKey),
            documents.isEmpty
                ? _empty()
                : Column(
                    children: documents.map((document) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          sales
                              ? Icons.request_quote_outlined
                              : Icons.inventory_outlined,
                        ),
                        title: Text(document.party),
                        subtitle: Text(
                          '${document.number} · ${_date(document.date)} · ${tr(en, 'dueDate')}: ${_date(document.dueDate)}',
                        ),
                        trailing: Text(_money(document.amount)),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _inventory() => _pageContent(
    tr(en, 'inventory'),
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_canWrite)
          FilledButton.icon(
            onPressed: _addItem,
            icon: const Icon(Icons.add),
            label: Text(tr(en, 'newItem')),
          ),
        const SizedBox(height: 10),
        _section(
          tr(en, 'inventory'),
          _data.items.isEmpty
              ? _empty()
              : Column(
                  children: _data.items.map((item) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.inventory_2_outlined),
                      title: Text(item.name),
                      subtitle: Text(
                        '${item.sku} · ${item.quantity} ${tr(en, 'quantity')}',
                      ),
                      trailing: Text(_money(item.quantity * item.unitCost)),
                    );
                  }).toList(),
                ),
        ),
      ],
    ),
  );

  Widget _employees() => _pageContent(
    tr(en, 'employees'),
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          en
              ? 'Basic employee register. Statutory payroll is not calculated.'
              : 'سجل أساسي للموظفين؛ لا يحسب الرواتب النظامية.',
          style: TextStyle(color: Colors.blueGrey.shade600),
        ),
        const SizedBox(height: 10),
        if (_canManage)
          FilledButton.icon(
            onPressed: _addEmployee,
            icon: const Icon(Icons.add),
            label: Text(tr(en, 'newEmployee')),
          ),
        const SizedBox(height: 10),
        _section(
          tr(en, 'employees'),
          _data.employees.isEmpty
              ? _empty()
              : Column(
                  children: _data.employees.map((employee) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        child: Icon(Icons.person_outline),
                      ),
                      title: Text(employee.name),
                      subtitle: Text(
                        '${employee.jobTitle} · ${employee.department}',
                      ),
                      trailing: Text(_money(employee.monthlySalary)),
                    );
                  }).toList(),
                ),
        ),
      ],
    ),
  );

  Widget _reports() {
    final revenue = _typeTotal('revenue');
    final expenses = _typeTotal('expense');
    var debit = 0.0;
    var credit = 0.0;
    for (final account in _data.accounts) {
      final balance = _balance(account);
      if (balance >= 0) {
        debit += balance;
      } else {
        credit -= balance;
      }
    }
    return _pageContent(
      tr(en, 'reports'),
      Column(
        children: [
          _section(
            tr(en, 'incomeStatement'),
            Column(
              children: [
                _reportRow(tr(en, 'revenue'), _money(revenue)),
                _reportRow(tr(en, 'expenses'), _money(expenses)),
                const Divider(),
                _reportRow(
                  tr(en, 'netProfit'),
                  _money(revenue - expenses),
                  bold: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _section(
            tr(en, 'trialBalance'),
            Column(
              children: [
                _reportRow(tr(en, 'totalDebit'), _money(debit)),
                _reportRow(tr(en, 'totalCredit'), _money(credit)),
                _reportRow(
                  (debit - credit).abs() < 0.005
                      ? tr(en, 'trialBalance')
                      : tr(en, 'balancedError'),
                  (debit - credit).abs() < 0.005
                      ? tr(en, 'posted')
                      : _money((debit - credit).abs()),
                  bold: true,
                ),
                const Divider(),
                ..._data.accounts.map((account) {
                  final balance = _balance(account);
                  if (balance == 0) return const SizedBox.shrink();
                  return _reportRow(
                    '${account.code} · ${account.name(en)}',
                    balance > 0
                        ? '${tr(en, 'debit')}: ${_money(balance)}'
                        : '${tr(en, 'credit')}: ${_money(-balance)}',
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              tr(en, 'reportsHint'),
              style: TextStyle(color: Colors.blueGrey.shade600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _team() => _TeamPanel(
    repository: _repository,
    company: _company,
    english: en,
    canManage: _canManage,
    refreshKey: _dataRevision,
    onError: (message) => setState(() => _error = message),
  );

  Widget _glossary() => _pageContent(
    tr(en, 'glossary'),
    Column(
      children: ErpGlossaryTerm.all
          .map(
            (term) => Card(
              child: ListTile(
                title: Text(en ? term.english : term.arabic),
                subtitle: Text(
                  en ? term.definitionEnglish : term.definitionArabic,
                ),
              ),
            ),
          )
          .toList(),
    ),
  );

  Widget _settings() => _SettingsPanel(
    repository: _repository,
    company: _company,
    english: en,
    canManage: _canManage,
    onSaved: (company) async {
      setState(() => _company = company);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr(en, 'saved'))));
      }
    },
  );

  bool get _canWrite =>
      ['owner', 'admin', 'accountant'].contains(_company.role);
  bool get _canManage => ['owner', 'admin'].contains(_company.role);

  String _accountTypeLabel(String type) => switch (type) {
    'assets' => tr(en, 'assets'),
    'liabilities' => tr(en, 'liabilities'),
    'equity' => tr(en, 'equity'),
    'revenue' => tr(en, 'revenueType'),
    'expense' => tr(en, 'expenseType'),
    _ => type,
  };

  Widget _section(String title, Widget child) => Card(
    child: Padding(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 9),
          child,
        ],
      ),
    ),
  );

  Widget _reportRow(String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ],
    ),
  );

  Widget _empty() => Padding(
    padding: const EdgeInsets.all(20),
    child: Center(child: Text(tr(en, 'noRecords'))),
  );

  Future<void> _addAccount() async {
    final values = await _showForm(
      context,
      english: en,
      title: tr(en, 'newAccount'),
      fields: [
        _FieldSpec('code', tr(en, 'accountCode')),
        _FieldSpec('name_ar', tr(en, 'nameArabic')),
        _FieldSpec('name_en', tr(en, 'nameEnglish')),
        _FieldSpec(
          'type',
          tr(en, 'accountType'),
          options: const [
            'assets',
            'liabilities',
            'equity',
            'revenue',
            'expense',
          ],
        ),
      ],
    );
    if (values == null) return;
    await _run(
      () => _repository.createAccount(
        code: values['code']!,
        nameArabic: values['name_ar']!,
        nameEnglish: values['name_en']!,
        type: values['type']!,
      ),
    );
  }

  Future<void> _addJournalEntry() async {
    final result = await showDialog<_EntryDraft>(
      context: context,
      builder: (_) => _JournalDialog(
        accounts: _data.accounts,
        english: en,
        currency: _company.currency,
      ),
    );
    if (result == null) return;
    await _run(
      () => _repository.createJournalEntry(
        number: result.number,
        date: result.date,
        description: result.description,
        lines: result.lines,
      ),
    );
  }

  Future<void> _addDocument({required bool sales}) async {
    final values = await _showForm(
      context,
      english: en,
      title: tr(en, sales ? 'newInvoice' : 'newBill'),
      fields: [
        _FieldSpec('number', tr(en, 'reference')),
        _FieldSpec('party', tr(en, 'party')),
        _FieldSpec('date', tr(en, 'date'), initialValue: _todayString()),
        _FieldSpec(
          'due_date',
          tr(en, 'dueDate'),
          initialValue: _dateString(
            DateTime.now().add(const Duration(days: 30)),
          ),
        ),
        _FieldSpec('amount', tr(en, 'amount'), decimal: true, positive: true),
      ],
    );
    if (values == null) return;
    await _run(
      () => _repository.createDocument(
        sales: sales,
        number: values['number']!,
        date: DateTime.parse(values['date']!),
        dueDate: DateTime.parse(values['due_date']!),
        party: values['party']!,
        amount: double.parse(values['amount']!),
      ),
    );
  }

  Future<void> _addExpense() async {
    final values = await _showForm(
      context,
      english: en,
      title: tr(en, 'newExpense'),
      fields: [
        _FieldSpec('description', tr(en, 'description')),
        _FieldSpec('date', tr(en, 'date'), initialValue: _todayString()),
        _FieldSpec('amount', tr(en, 'amount'), decimal: true, positive: true),
      ],
    );
    if (values == null) return;
    await _run(
      () => _repository.createExpense(
        date: DateTime.parse(values['date']!),
        description: values['description']!,
        amount: double.parse(values['amount']!),
        accounts: _data.accounts,
      ),
    );
  }

  Future<void> _addItem() async {
    final values = await _showForm(
      context,
      english: en,
      title: tr(en, 'newItem'),
      fields: [
        _FieldSpec('sku', tr(en, 'sku')),
        _FieldSpec('name', tr(en, 'itemName')),
        _FieldSpec(
          'category',
          tr(en, 'category'),
          options: const ['general', 'service'],
        ),
        _FieldSpec(
          'quantity',
          tr(en, 'quantity'),
          integer: true,
          nonNegative: true,
        ),
        _FieldSpec(
          'unit_cost',
          tr(en, 'unitCost'),
          decimal: true,
          nonNegative: true,
        ),
      ],
    );
    if (values == null) return;
    await _run(
      () => _repository.createInventoryItem(
        sku: values['sku']!,
        name: values['name']!,
        category: values['category']!,
        quantity: int.parse(values['quantity']!),
        unitCost: double.parse(values['unit_cost']!),
      ),
    );
  }

  Future<void> _addEmployee() async {
    final values = await _showForm(
      context,
      english: en,
      title: tr(en, 'newEmployee'),
      fields: [
        _FieldSpec('name', tr(en, 'fullName')),
        _FieldSpec('job_title', tr(en, 'jobTitle')),
        _FieldSpec('department', tr(en, 'department')),
        _FieldSpec(
          'monthly_salary',
          tr(en, 'salary'),
          decimal: true,
          nonNegative: true,
        ),
      ],
    );
    if (values == null) return;
    await _run(
      () => _repository.createEmployee(
        name: values['name']!,
        jobTitle: values['job_title']!,
        department: values['department']!,
        monthlySalary: double.parse(values['monthly_salary']!),
      ),
    );
  }
}

class _Metric {
  const _Metric(this.label, this.value, this.icon, this.color);

  final String label;
  final String value;
  final IconData icon;
  final Color color;
}

class _EntryDraft {
  const _EntryDraft({
    required this.number,
    required this.date,
    required this.description,
    required this.lines,
  });

  final String number;
  final DateTime date;
  final String description;
  final List<ErpJournalLine> lines;
}

class _LineDraft {
  String? accountId;
  final debit = TextEditingController(text: '0');
  final credit = TextEditingController(text: '0');

  void dispose() {
    debit.dispose();
    credit.dispose();
  }
}

class _JournalDialog extends StatefulWidget {
  const _JournalDialog({
    required this.accounts,
    required this.english,
    required this.currency,
  });

  final List<ErpAccount> accounts;
  final bool english;
  final String currency;

  @override
  State<_JournalDialog> createState() => _JournalDialogState();
}

class _JournalDialogState extends State<_JournalDialog> {
  final _formKey = GlobalKey<FormState>();
  final _number = TextEditingController(
    text: 'J-${DateTime.now().year}-${DateTime.now().microsecondsSinceEpoch}',
  );
  final _date = TextEditingController(text: _todayString());
  final _description = TextEditingController();
  final List<_LineDraft> _lines = [_LineDraft(), _LineDraft()];
  String? _error;

  @override
  void dispose() {
    _number.dispose();
    _date.dispose();
    _description.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  double get _debit =>
      _lines.fold(0, (total, line) => total + _parse(line.debit.text));
  double get _credit =>
      _lines.fold(0, (total, line) => total + _parse(line.credit.text));

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    return AlertDialog(
      title: Text(tr(en, 'newEntry')),
      content: SizedBox(
        width: math.min(MediaQuery.sizeOf(context).width * .84, 700),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _number,
                  decoration: InputDecoration(labelText: tr(en, 'reference')),
                  validator: (value) => _required(value, en),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _date,
                  decoration: InputDecoration(labelText: tr(en, 'date')),
                  validator: _dateValidator,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _description,
                  decoration: InputDecoration(labelText: tr(en, 'description')),
                  validator: (value) => _required(value, en),
                ),
                const Divider(height: 24),
                ..._lines.asMap().entries.map((entry) {
                  final index = entry.key;
                  final line = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: line.accountId,
                          decoration: InputDecoration(
                            labelText: tr(en, 'account'),
                          ),
                          items: widget.accounts
                              .map(
                                (account) => DropdownMenuItem(
                                  value: account.id,
                                  child: Text(
                                    '${account.code} · ${account.name(en)}',
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => line.accountId = value),
                          validator: (value) =>
                              value == null ? tr(en, 'account') : null,
                        ),
                        const SizedBox(height: 7),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: line.debit,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: InputDecoration(
                                  labelText: tr(en, 'debit'),
                                ),
                                onChanged: (_) => setState(() => _error = null),
                                validator: (value) =>
                                    _nonNegativeNumber(value, en),
                              ),
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: TextFormField(
                                controller: line.credit,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: InputDecoration(
                                  labelText: tr(en, 'credit'),
                                ),
                                onChanged: (_) => setState(() => _error = null),
                                validator: (value) =>
                                    _nonNegativeNumber(value, en),
                              ),
                            ),
                            IconButton(
                              onPressed: _lines.length <= 2
                                  ? null
                                  : () => setState(
                                      () => _lines.removeAt(index).dispose(),
                                    ),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _lines.add(_LineDraft())),
                    icon: const Icon(Icons.add),
                    label: Text(tr(en, 'addLine')),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${tr(en, 'totalDebit')}: ${_money(_debit, en, widget.currency)}',
                    ),
                    Text(
                      '${tr(en, 'totalCredit')}: ${_money(_credit, en, widget.currency)}',
                    ),
                  ],
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(en, 'cancel')),
        ),
        FilledButton(onPressed: _submit, child: Text(tr(en, 'save'))),
      ],
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final lines = _lines.map((draft) {
      final account = widget.accounts.firstWhere(
        (item) => item.id == draft.accountId,
      );
      return ErpJournalLine(
        accountId: account.id,
        accountCode: account.code,
        accountName: account.name(widget.english),
        debit: _parse(draft.debit.text),
        credit: _parse(draft.credit.text),
      );
    }).toList();
    if (lines.any((line) => line.debit > 0 && line.credit > 0)) {
      setState(() => _error = tr(widget.english, 'balancedError'));
      return;
    }
    final debits = lines.fold(0.0, (sum, line) => sum + line.debit);
    final credits = lines.fold(0.0, (sum, line) => sum + line.credit);
    if (debits <= 0 || (debits - credits).abs() >= 0.005) {
      setState(() => _error = tr(widget.english, 'balancedError'));
      return;
    }
    Navigator.pop(
      context,
      _EntryDraft(
        number: _number.text.trim(),
        date: DateTime.parse(_date.text.trim()),
        description: _description.text.trim(),
        lines: lines,
      ),
    );
  }
}

class _SettingsPanel extends StatefulWidget {
  const _SettingsPanel({
    required this.repository,
    required this.company,
    required this.english,
    required this.canManage,
    required this.onSaved,
  });

  final ErpCloudRepository repository;
  final ErpCompany company;
  final bool english;
  final bool canManage;
  final ValueChanged<ErpCompany> onSaved;

  @override
  State<_SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<_SettingsPanel> {
  late final _name = TextEditingController(text: widget.company.name);
  late String _currency = widget.company.currency;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          tr(en, 'settings'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(tr(en, 'settingsHint')),
                const SizedBox(height: 12),
                TextField(
                  controller: _name,
                  enabled: widget.canManage,
                  decoration: InputDecoration(labelText: tr(en, 'companyName')),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _currency,
                  decoration: InputDecoration(labelText: tr(en, 'currency')),
                  items: const ['EGP', 'USD', 'EUR', 'SAR', 'AED', 'GBP']
                      .map(
                        (value) =>
                            DropdownMenuItem(value: value, child: Text(value)),
                      )
                      .toList(),
                  onChanged: widget.canManage
                      ? (value) {
                          if (value != null) setState(() => _currency = value);
                        }
                      : null,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  _ErrorBox(message: _error!),
                ],
                if (widget.canManage) ...[
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _busy ? null : _save,
                    child: Text(tr(en, 'save')),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        _InfoCard(text: tr(en, 'dataOnlineOnly')),
        const SizedBox(height: 8),
        _InfoCard(text: tr(en, 'dataIsolated')),
      ],
    );
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = tr(widget.english, 'required'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.updateCompany(
        name: _name.text,
        currency: _currency,
      );
      widget.onSaved(
        ErpCompany(
          id: widget.company.id,
          name: _name.text.trim(),
          role: widget.company.role,
          currency: _currency,
        ),
      );
    } catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _TeamPanel extends StatefulWidget {
  const _TeamPanel({
    required this.repository,
    required this.company,
    required this.english,
    required this.canManage,
    required this.refreshKey,
    required this.onError,
  });

  final ErpCloudRepository repository;
  final ErpCompany company;
  final bool english;
  final bool canManage;
  final int refreshKey;
  final ValueChanged<String> onError;

  @override
  State<_TeamPanel> createState() => _TeamPanelState();
}

class _TeamPanelState extends State<_TeamPanel> {
  List<ErpMember> _members = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _TeamPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshKey != widget.refreshKey) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final members = await widget.repository.loadMembers();
      if (mounted) setState(() => _members = members);
    } catch (error) {
      widget.onError(error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addMember() async {
    final values = await _showForm(
      context,
      english: widget.english,
      title: tr(widget.english, 'inviteMember'),
      fields: [
        _FieldSpec('email', tr(widget.english, 'email')),
        _FieldSpec(
          'role',
          tr(widget.english, 'role'),
          options: const ['accountant', 'viewer', 'admin'],
        ),
      ],
    );
    if (values == null) return;
    try {
      await widget.repository.addMember(
        email: values['email']!,
        role: values['role']!,
      );
      await _load();
    } catch (error) {
      widget.onError(error.toString());
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(
        tr(widget.english, 'team'),
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 8),
      Text(tr(widget.english, 'membersHint')),
      const SizedBox(height: 12),
      if (widget.canManage)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton.icon(
            onPressed: _addMember,
            icon: const Icon(Icons.person_add_alt_1),
            label: Text(tr(widget.english, 'inviteMember')),
          ),
        ),
      const SizedBox(height: 10),
      if (_loading)
        const Center(child: CircularProgressIndicator())
      else if (_members.isEmpty)
        _InfoCard(text: tr(widget.english, 'noMembers'))
      else
        ..._members.map(
          (member) => Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(member.email),
              trailing: Chip(label: Text(tr(widget.english, member.role))),
            ),
          ),
        ),
    ],
  );
}

class _FieldSpec {
  const _FieldSpec(
    this.key,
    this.label, {
    this.initialValue = '',
    this.options,
    this.decimal = false,
    this.integer = false,
    this.positive = false,
    this.nonNegative = false,
  });

  final String key;
  final String label;
  final String initialValue;
  final List<String>? options;
  final bool decimal;
  final bool integer;
  final bool positive;
  final bool nonNegative;
}

Future<Map<String, String>?> _showForm(
  BuildContext context, {
  required bool english,
  required String title,
  required List<_FieldSpec> fields,
}) => showDialog<Map<String, String>>(
  context: context,
  builder: (_) =>
      _GenericFormDialog(english: english, title: title, fields: fields),
);

class _GenericFormDialog extends StatefulWidget {
  const _GenericFormDialog({
    required this.english,
    required this.title,
    required this.fields,
  });

  final bool english;
  final String title;
  final List<_FieldSpec> fields;

  @override
  State<_GenericFormDialog> createState() => _GenericFormDialogState();
}

class _GenericFormDialogState extends State<_GenericFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers = {
    for (final field in widget.fields.where((field) => field.options == null))
      field.key: TextEditingController(text: field.initialValue),
  };
  late final Map<String, String?> _selected = {
    for (final field in widget.fields.where((field) => field.options != null))
      field.key: field.initialValue.isEmpty ? null : field.initialValue,
  };

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: math.min(MediaQuery.sizeOf(context).width * .82, 480),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: widget.fields.map(_buildField).toList(),
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr(widget.english, 'cancel')),
      ),
      FilledButton(onPressed: _submit, child: Text(tr(widget.english, 'save'))),
    ],
  );

  Widget _buildField(_FieldSpec field) {
    if (field.options case final options?) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: DropdownButtonFormField<String>(
          initialValue: _selected[field.key],
          decoration: InputDecoration(labelText: field.label),
          items: options
              .map(
                (value) => DropdownMenuItem(
                  value: value,
                  child: Text(tr(widget.english, value)),
                ),
              )
              .toList(),
          onChanged: (value) => setState(() => _selected[field.key] = value),
          validator: (value) =>
              value == null ? tr(widget.english, 'required') : null,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: TextFormField(
        controller: _controllers[field.key],
        keyboardType: field.decimal || field.integer
            ? TextInputType.numberWithOptions(decimal: field.decimal)
            : null,
        decoration: InputDecoration(labelText: field.label),
        validator: (value) {
          final input = value?.trim() ?? '';
          if (input.isEmpty) return tr(widget.english, 'required');
          if (field.key == 'date' || field.key == 'due_date') {
            return DateTime.tryParse(input) == null
                ? tr(widget.english, 'date')
                : null;
          }
          if (field.key == 'email' && !input.contains('@')) {
            return tr(widget.english, 'email');
          }
          if (field.decimal || field.integer) {
            final number = field.integer
                ? int.tryParse(input)
                : double.tryParse(input.replaceAll(',', ''));
            if (number == null || (number is double && !number.isFinite)) {
              return tr(widget.english, 'invalidAmount');
            }
            if (field.decimal && input.contains('.')) {
              if (input.split('.').last.length > 2) {
                return tr(widget.english, 'invalidAmount');
              }
            }
            final amount = number.toDouble();
            if (field.positive && amount <= 0) {
              return tr(widget.english, 'invalidAmount');
            }
            if (field.nonNegative && amount < 0) {
              return tr(widget.english, 'invalidAmount');
            }
          }
          return null;
        },
      ),
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final values = <String, String>{
      for (final entry in _controllers.entries)
        entry.key: entry.value.text.trim(),
      for (final entry in _selected.entries)
        if (entry.value != null) entry.key: entry.value!,
    };
    Navigator.pop(context, values);
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: const EdgeInsets.all(16), child: Text(text)),
  );
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xFFFFF0F1),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Padding(
      padding: const EdgeInsets.all(11),
      child: Text(message, style: const TextStyle(color: Colors.red)),
    ),
  );
}

String? _required(String? value, bool english) =>
    value == null || value.trim().isEmpty ? tr(english, 'required') : null;

String? _nonNegativeNumber(String? value, bool english) {
  final input = (value ?? '').trim().replaceAll(',', '');
  final number = double.tryParse(input);
  if (number == null || !number.isFinite || number < 0) {
    return tr(english, 'invalidAmount');
  }
  if (input.contains('.') && input.split('.').last.length > 2) {
    return tr(english, 'invalidAmount');
  }
  return null;
}

String? _dateValidator(String? value) =>
    DateTime.tryParse((value ?? '').trim()) == null ? 'YYYY-MM-DD' : null;

double _parse(String value) =>
    double.tryParse(value.trim().replaceAll(',', '')) ?? 0;

String _money(double amount, bool english, String currency) =>
    NumberFormat.currency(
      locale: english ? 'en_US' : 'ar_EG',
      name: currency,
      decimalDigits: 2,
    ).format(amount);

String _todayString() => _dateString(DateTime.now());

String _dateString(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
