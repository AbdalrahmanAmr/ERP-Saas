import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'erp_repository.dart';
import 'models.dart';
import 'strings.dart';

class AppShell extends StatefulWidget {
  const AppShell({required this.repository, super.key});

  final ErpRepository repository;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _pages = [
    'dashboard',
    'accounts',
    'journal',
    'sales',
    'purchases',
    'inventory',
    'people',
    'reports',
    'glossary',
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
    Icons.settings_outlined,
  ];

  int _selectedPage = 0;
  final _settingsFormKey = GlobalKey<FormState>();
  late final TextEditingController _companyController;
  late String _currency;

  ErpRepository get repo => widget.repository;
  bool get en => repo.isEnglish;

  @override
  void initState() {
    super.initState();
    _companyController = TextEditingController(text: repo.companyName);
    _currency = repo.currency;
  }

  @override
  void dispose() {
    _companyController.dispose();
    super.dispose();
  }

  String _pageName(String page) {
    const keys = {
      'dashboard': 'dashboard',
      'accounts': 'accounts',
      'journal': 'journal',
      'sales': 'sales',
      'purchases': 'purchases',
      'inventory': 'inventory',
      'people': 'people',
      'reports': 'reports',
      'glossary': 'glossary',
      'settings': 'settings',
    };
    return tr(en, keys[page] ?? page);
  }

  void _selectPage(int index, {bool closeDrawer = false}) {
    setState(() => _selectedPage = index);
    if (closeDrawer) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _perform(Future<void> Function() action) async {
    try {
      await action();
      if (mounted) {
        setState(() {
          _companyController.text = repo.companyName;
          _currency = repo.currency;
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr(en, 'saved'))));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_errorMessage(error))));
      }
    }
  }

  String _errorMessage(Object error) {
    final message = error.toString();
    if (message.contains('already in use')) {
      return en
          ? 'That code or reference is already in use.'
          : 'رمز الحساب أو المرجع مستخدم بالفعل.';
    }
    if (message.contains('Debits and credits') ||
        message.contains('valid debit')) {
      return tr(en, 'journalMustBalance');
    }
    if (message.contains('accounts receivable')) {
      return tr(en, 'accountReceivableMissing');
    }
    if (message.contains('accounts payable')) {
      return tr(en, 'accountPayableMissing');
    }
    if (message.contains('UNIQUE constraint failed')) {
      return en ? 'This code already exists.' : 'هذا الرمز مسجل بالفعل.';
    }
    return '${tr(en, 'unexpectedError')} $message';
  }

  String _money(int cents) => NumberFormat.currency(
    locale: en ? 'en_US' : 'ar_EG',
    name: repo.currency,
    decimalDigits: 2,
  ).format(cents / 100);

  String _date(DateTime date) =>
      DateFormat.yMMMd(en ? 'en_US' : 'ar_EG').format(date);

  String _accountType(AccountType type) => switch (type) {
    AccountType.assets => tr(en, 'accountTypeAssets'),
    AccountType.liabilities => tr(en, 'accountTypeLiabilities'),
    AccountType.equity => tr(en, 'accountTypeEquity'),
    AccountType.revenue => tr(en, 'accountTypeRevenue'),
    AccountType.expense => tr(en, 'accountTypeExpense'),
  };

  int _totalFor(AccountType type) => repo.accounts
      .where((account) => account.type == type)
      .fold(0, (total, account) => total + repo.balanceCents(account).abs());

  Widget _navList({bool mobile = false}) {
    return Column(
      children: [
        if (!mobile)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 19, 18, 20),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF6D5CE8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    en ? 'D' : 'د',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(en, 'appName'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        tr(en, 'subtitle'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.blueGrey.shade400,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (mobile)
          DrawerHeader(
            decoration: const BoxDecoration(color: Color(0xFFF2F0FF)),
            child: Align(
              alignment: AlignmentDirectional.bottomStart,
              child: Text(
                '${tr(en, 'appName')} · ${repo.companyName}',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            itemCount: _pages.length,
            itemBuilder: (context, index) {
              final selected = _selectedPage == index;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: ListTile(
                  selected: selected,
                  selectedColor: const Color(0xFF5D4BD8),
                  selectedTileColor: const Color(0xFFF1EFFF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                  leading: Icon(_icons[index], size: 20),
                  title: Text(
                    _pageName(_pages[index]),
                    style: const TextStyle(fontSize: 13),
                  ),
                  onTap: () => _selectPage(index, closeDrawer: mobile),
                ),
              );
            },
          ),
        ),
        if (!mobile)
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              repo.companyName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 11),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 850;
        final page = _currentPage();
        return Scaffold(
          appBar: AppBar(
            title: Text(_pageName(_pages[_selectedPage])),
            actions: [
              IconButton(
                tooltip: tr(en, 'newJournal'),
                onPressed: _addJournalEntry,
                icon: const Icon(Icons.add_circle_outline),
              ),
              TextButton(
                onPressed: _toggleLanguage,
                child: Text(en ? 'عربي' : 'EN'),
              ),
              const SizedBox(width: 8),
            ],
          ),
          drawer: desktop
              ? null
              : Drawer(child: SafeArea(child: _navList(mobile: true))),
          body: Row(
            children: [
              if (desktop)
                SizedBox(
                  width: 245,
                  child: Material(
                    color: Colors.white,
                    child: SafeArea(child: _navList()),
                  ),
                ),
              if (desktop)
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: Color(0xFFE9EDF3),
                ),
              Expanded(child: SafeArea(top: false, child: page)),
            ],
          ),
        );
      },
    );
  }

  Widget _currentPage() => switch (_pages[_selectedPage]) {
    'dashboard' => _dashboard(),
    'accounts' => _accounts(),
    'journal' => _journal(),
    'sales' => _documents(isSales: true),
    'purchases' => _documents(isSales: false),
    'inventory' => _inventory(),
    'people' => _people(),
    'reports' => _reports(),
    'glossary' => _glossary(),
    'settings' => _settings(),
    _ => _dashboard(),
  };

  Widget _pageContent({required String title, required Widget child}) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),
        child,
      ],
    );
  }

  Widget _dashboard() {
    final revenue = _totalFor(AccountType.revenue);
    final expenses = _totalFor(AccountType.expense);
    final cash = repo.accounts
        .where(
          (account) =>
              account.type == AccountType.assets &&
              RegExp(
                r'cash|bank|نقد|بنك',
                caseSensitive: false,
              ).hasMatch('${account.name} ${account.code}'),
        )
        .fold(0, (total, account) => total + repo.balanceCents(account));
    final stats = [
      _StatData(
        tr(en, 'revenue'),
        _money(revenue),
        Icons.trending_up,
        const Color(0xFF6D5CE8),
      ),
      _StatData(
        tr(en, 'expenses'),
        _money(expenses),
        Icons.trending_down,
        const Color(0xFFD58A45),
      ),
      _StatData(
        tr(en, 'netProfit'),
        _money(revenue - expenses),
        Icons.account_balance_wallet_outlined,
        const Color(0xFF20A879),
      ),
      _StatData(
        tr(en, 'cash'),
        _money(cash),
        Icons.payments_outlined,
        Colors.blue,
      ),
    ];
    return _pageContent(
      title: '${tr(en, 'welcome')}، ${en ? 'Mohamed' : 'محمد'} 👋',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(en, 'overview'),
            style: TextStyle(color: Colors.blueGrey.shade500),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth > 900
                  ? (constraints.maxWidth - 36) / 4
                  : constraints.maxWidth > 560
                  ? (constraints.maxWidth - 12) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: stats
                    .map(
                      (stat) => SizedBox(width: width, child: _statCard(stat)),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 18),
          _sectionCard(
            title: tr(en, 'quickActions'),
            child: Wrap(
              spacing: 9,
              runSpacing: 9,
              children: [
                _actionButton(
                  tr(en, 'newSales'),
                  Icons.point_of_sale,
                  () => _addDocument(isSales: true),
                ),
                _actionButton(
                  tr(en, 'newPurchase'),
                  Icons.shopping_bag,
                  () => _addDocument(isSales: false),
                ),
                _actionButton(
                  tr(en, 'newExpenseAction'),
                  Icons.remove_circle_outline,
                  _addExpense,
                ),
                _actionButton(
                  tr(en, 'newAccount'),
                  Icons.add_box_outlined,
                  _addAccount,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _sectionCard(
            title: tr(en, 'recentEntries'),
            trailing: TextButton(
              onPressed: () => _selectPage(2),
              child: Text(tr(en, 'viewAll')),
            ),
            child: repo.entries.isEmpty
                ? _empty()
                : Column(
                    children: repo.entries.take(5).map((entry) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFF1EFFF),
                          child: Icon(
                            Icons.swap_horiz,
                            color: Color(0xFF6D5CE8),
                          ),
                        ),
                        title: Text(
                          entry.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text('${entry.id} · ${_date(entry.date)}'),
                        trailing: Text(
                          _money(entry.totalDebitCents),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(_StatData stat) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: Text(stat.title)),
              Icon(stat.icon, color: stat.color),
            ],
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              stat.value,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            repo.currency,
            style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 11),
          ),
        ],
      ),
    ),
  );

  Widget _actionButton(String label, IconData icon, VoidCallback onPressed) =>
      OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 17),
        label: Text(label),
      );

  Widget _accounts() => _pageContent(
    title: tr(en, 'accounts'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(en, 'chartHint'),
          style: TextStyle(color: Colors.blueGrey.shade500),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton.icon(
            onPressed: _addAccount,
            icon: const Icon(Icons.add),
            label: Text(tr(en, 'newAccount')),
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          title: tr(en, 'accounts'),
          child: repo.accounts.isEmpty
              ? _empty()
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: [
                      DataColumn(label: Text(tr(en, 'code'))),
                      DataColumn(label: Text(tr(en, 'name'))),
                      DataColumn(label: Text(tr(en, 'type'))),
                      DataColumn(label: Text(tr(en, 'balance'))),
                    ],
                    rows: repo.accounts
                        .map(
                          (account) => DataRow(
                            cells: [
                              DataCell(Text(account.code)),
                              DataCell(Text(account.name)),
                              DataCell(Text(_accountType(account.type))),
                              DataCell(
                                Text(_money(repo.balanceCents(account).abs())),
                              ),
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
    title: tr(en, 'journal'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton.icon(
            onPressed: _addJournalEntry,
            icon: const Icon(Icons.add),
            label: Text(tr(en, 'newJournal')),
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          title: '${tr(en, 'entryCounts')}: ${repo.entries.length}',
          child: repo.entries.isEmpty
              ? _empty()
              : Column(
                  children: repo.entries.map((entry) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.receipt_long_outlined),
                      title: Text(entry.description),
                      subtitle: Text('${entry.id} · ${_date(entry.date)}'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(_money(entry.totalDebitCents)),
                          Text(
                            entry.isBalanced
                                ? tr(en, 'posted')
                                : tr(en, 'trialUnbalanced'),
                            style: TextStyle(
                              fontSize: 11,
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

  Widget _documents({required bool isSales}) {
    final documents = isSales ? repo.invoices : repo.bills;
    return _pageContent(
      title: tr(en, isSales ? 'sales' : 'purchases'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.icon(
              onPressed: () => _addDocument(isSales: isSales),
              icon: const Icon(Icons.add),
              label: Text(tr(en, isSales ? 'newInvoice' : 'newBill')),
            ),
          ),
          const SizedBox(height: 12),
          _sectionCard(
            title: tr(en, isSales ? 'sales' : 'purchases'),
            child: documents.isEmpty
                ? _empty()
                : Column(
                    children: documents.map((document) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          isSales
                              ? Icons.request_quote_outlined
                              : Icons.inventory_outlined,
                        ),
                        title: Text(document.party),
                        subtitle: Text(
                          '${document.id} · ${_date(document.date)}',
                        ),
                        trailing: Text(
                          _money(document.amountCents),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _inventory() => _pageContent(
    title: tr(en, 'inventory'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(en, 'inventoryHint'),
          style: TextStyle(color: Colors.blueGrey.shade500),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton.icon(
            onPressed: _addItem,
            icon: const Icon(Icons.add),
            label: Text(tr(en, 'newItem')),
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          title: tr(en, 'inventory'),
          child: repo.items.isEmpty
              ? _empty()
              : Column(
                  children: repo.items.map((item) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.inventory_2_outlined),
                      title: Text(item.name),
                      subtitle: Text(
                        '${item.sku} · ${item.category == 'service' ? tr(en, 'service') : tr(en, 'general')} · ${tr(en, 'quantity')}: ${item.quantity}',
                      ),
                      trailing: Text(
                        _money(item.quantity * item.unitCostCents),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    ),
  );

  Widget _people() => _pageContent(
    title: tr(en, 'people'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(en, 'employeesHint'),
          style: TextStyle(color: Colors.blueGrey.shade500),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton.icon(
            onPressed: _addEmployee,
            icon: const Icon(Icons.add),
            label: Text(tr(en, 'newEmployee')),
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          title: tr(en, 'people'),
          child: repo.employees.isEmpty
              ? _empty()
              : Column(
                  children: repo.employees.map((employee) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        child: Icon(Icons.person_outline),
                      ),
                      title: Text(employee.name),
                      subtitle: Text(
                        '${employee.role} · ${employee.department}',
                      ),
                      trailing: Text(_money(employee.monthlySalaryCents)),
                    );
                  }).toList(),
                ),
        ),
      ],
    ),
  );

  Widget _reports() {
    final revenue = _totalFor(AccountType.revenue);
    final expenses = _totalFor(AccountType.expense);
    var debit = 0;
    var credit = 0;
    for (final account in repo.accounts) {
      final balance = repo.balanceCents(account);
      if (balance >= 0) {
        debit += balance;
      } else {
        credit += -balance;
      }
    }
    return _pageContent(
      title: tr(en, 'reports'),
      child: Column(
        children: [
          _sectionCard(
            title: tr(en, 'incomeStatement'),
            child: Column(
              children: [
                _reportRow(tr(en, 'income'), _money(revenue)),
                _reportRow(tr(en, 'expenseTotal'), _money(expenses)),
                const Divider(),
                _reportRow(
                  tr(en, 'netIncome'),
                  _money(revenue - expenses),
                  bold: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _sectionCard(
            title: tr(en, 'trialBalance'),
            trailing: Text(
              (debit == credit)
                  ? tr(en, 'trialBalanced')
                  : tr(en, 'trialUnbalanced'),
              style: TextStyle(
                color: debit == credit ? Colors.green : Colors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Column(
              children: [
                _reportRow(tr(en, 'totalDebit'), _money(debit)),
                _reportRow(tr(en, 'totalCredit'), _money(credit)),
                const Divider(),
                ...repo.accounts.map((account) {
                  final balance = repo.balanceCents(account);
                  if (balance == 0) return const SizedBox.shrink();
                  return _reportRow(
                    '${account.code} · ${account.name}',
                    balance > 0
                        ? '${tr(en, 'debit')}: ${_money(balance)}'
                        : '${tr(en, 'credit')}: ${_money(-balance)}',
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              tr(en, 'reportsHint'),
              style: TextStyle(color: Colors.blueGrey.shade500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _glossary() => _pageContent(
    title: tr(en, 'glossary'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(en, 'termsHint'),
          style: TextStyle(color: Colors.blueGrey.shade500),
        ),
        const SizedBox(height: 12),
        ...GlossaryTerm.all.map(
          (term) => Card(
            child: ListTile(
              title: Text(
                en ? term.english : term.arabic,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  en ? term.definitionEnglish : term.definitionArabic,
                ),
              ),
              isThreeLine: true,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _settings() => _pageContent(
    title: tr(en, 'settings'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionCard(
          title: tr(en, 'settings'),
          child: Form(
            key: _settingsFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _companyController,
                  decoration: InputDecoration(labelText: tr(en, 'companyName')),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? tr(en, 'companyName')
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _currency,
                  decoration: InputDecoration(labelText: tr(en, 'currency')),
                  items: const ['EGP', 'USD', 'EUR', 'SAR', 'AED', 'GBP']
                      .map(
                        (value) =>
                            DropdownMenuItem(value: value, child: Text(value)),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _currency = value);
                  },
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: _saveSettings,
                  child: Text(tr(en, 'save')),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          title: tr(en, 'cashBasis'),
          child: Text(tr(en, 'localWarning')),
        ),
      ],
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

  Widget _sectionCard({
    required String title,
    required Widget child,
    Widget? trailing,
  }) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 9),
          child,
        ],
      ),
    ),
  );

  Widget _empty() => Padding(
    padding: const EdgeInsets.all(20),
    child: Center(
      child: Text(
        tr(en, 'noRecords'),
        style: TextStyle(color: Colors.blueGrey.shade500),
      ),
    ),
  );

  Future<void> _toggleLanguage() async {
    await _perform(
      () => repo.updateSettings(
        company: repo.companyName,
        currencyCode: repo.currency,
        english: !repo.isEnglish,
      ),
    );
  }

  Future<void> _saveSettings() async {
    if (!(_settingsFormKey.currentState?.validate() ?? false)) return;
    await _perform(
      () => repo.updateSettings(
        company: _companyController.text,
        currencyCode: _currency,
        english: repo.isEnglish,
      ),
    );
  }

  Future<void> _addAccount() async {
    final account = await showDialog<Account>(
      context: context,
      builder: (_) => _AccountDialog(english: en),
    );
    if (account != null) {
      await _perform(() => repo.createAccount(account));
    }
  }

  Future<void> _addJournalEntry() async {
    final entry = await showDialog<JournalEntry>(
      context: context,
      builder: (_) => _JournalDialog(
        accounts: repo.accounts,
        english: en,
        currency: repo.currency,
      ),
    );
    if (entry != null) {
      await _perform(() => repo.createJournalEntry(entry));
    }
  }

  Future<void> _addDocument({required bool isSales}) async {
    final document = await showDialog<BusinessDocument>(
      context: context,
      builder: (_) => _DocumentDialog(isSales: isSales, english: en),
    );
    if (document != null) {
      await _perform(
        () => repo.createDocument(isSales: isSales, document: document),
      );
    }
  }

  Future<void> _addExpense() async {
    final expense = await showDialog<_ExpenseDraft>(
      context: context,
      builder: (_) => _ExpenseDialog(english: en),
    );
    if (expense != null) {
      await _perform(
        () => repo.createExpense(
          date: expense.date,
          description: expense.description,
          amountCents: expense.amountCents,
        ),
      );
    }
  }

  Future<void> _addItem() async {
    final item = await showDialog<InventoryItem>(
      context: context,
      builder: (_) => _ItemDialog(english: en),
    );
    if (item != null) {
      await _perform(() => repo.createItem(item));
    }
  }

  Future<void> _addEmployee() async {
    final employee = await showDialog<Employee>(
      context: context,
      builder: (_) => _EmployeeDialog(english: en),
    );
    if (employee != null) {
      await _perform(() => repo.createEmployee(employee));
    }
  }
}

class _StatData {
  const _StatData(this.title, this.value, this.icon, this.color);

  final String title;
  final String value;
  final IconData icon;
  final Color color;
}

int _parseCents(String value) {
  final amount = double.tryParse(value.trim().replaceAll(',', '')) ?? 0;
  return (amount * 100).round();
}

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

class _AccountDialog extends StatefulWidget {
  const _AccountDialog({required this.english});

  final bool english;

  @override
  State<_AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<_AccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _name = TextEditingController();
  AccountType? _type;

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    return AlertDialog(
      title: Text(tr(en, 'newAccount')),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 430,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _code,
                decoration: InputDecoration(labelText: tr(en, 'code')),
                validator: (value) => _required(value, en),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _name,
                decoration: InputDecoration(labelText: tr(en, 'name')),
                validator: (value) => _required(value, en),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<AccountType>(
                initialValue: _type,
                decoration: InputDecoration(labelText: tr(en, 'accountType')),
                items: AccountType.values
                    .map(
                      (type) => DropdownMenuItem(
                        value: type,
                        child: Text(_typeLabel(en, type)),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _type = value),
                validator: (value) =>
                    value == null ? tr(en, 'selectType') : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(en, 'cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(
              context,
              Account(
                code: _code.text.trim(),
                name: _name.text.trim(),
                type: _type!,
              ),
            );
          },
          child: Text(tr(en, 'save')),
        ),
      ],
    );
  }
}

class _JournalDraftLine {
  String? account;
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

  final List<Account> accounts;
  final bool english;
  final String currency;

  @override
  State<_JournalDialog> createState() => _JournalDialogState();
}

class _JournalDialogState extends State<_JournalDialog> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _reference = TextEditingController();
  DateTime _date = _today();
  String? _error;
  final List<_JournalDraftLine> _lines = [
    _JournalDraftLine(),
    _JournalDraftLine(),
  ];

  @override
  void dispose() {
    _description.dispose();
    _reference.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  int get _debitTotal =>
      _lines.fold(0, (sum, line) => sum + _parseCents(line.debit.text));
  int get _creditTotal =>
      _lines.fold(0, (sum, line) => sum + _parseCents(line.credit.text));

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    return AlertDialog(
      title: Text(tr(en, 'newJournal')),
      content: SizedBox(
        width: 720,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _reference,
                  decoration: InputDecoration(labelText: tr(en, 'reference')),
                ),
                const SizedBox(height: 9),
                TextFormField(
                  controller: _description,
                  decoration: InputDecoration(labelText: tr(en, 'description')),
                  validator: (value) => _required(value, en),
                ),
                const SizedBox(height: 9),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr(en, 'date')),
                  subtitle: Text(
                    DateFormat.yMMMd(en ? 'en_US' : 'ar_EG').format(_date),
                  ),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: () async {
                    final selected = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (selected != null) setState(() => _date = selected);
                  },
                ),
                const Divider(),
                ..._lines.asMap().entries.map((entry) {
                  final index = entry.key;
                  final line = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: line.account,
                          decoration: InputDecoration(
                            labelText: tr(en, 'lineAccount'),
                          ),
                          items: widget.accounts
                              .map(
                                (account) => DropdownMenuItem(
                                  value: account.code,
                                  child: Text(
                                    '${account.code} · ${account.name}',
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => line.account = value),
                          validator: (value) =>
                              value == null ? tr(en, 'lineAccount') : null,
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
                                validator: (value) => _nonNegative(value, en),
                              ),
                            ),
                            const SizedBox(width: 8),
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
                                validator: (value) => _nonNegative(value, en),
                              ),
                            ),
                            IconButton(
                              tooltip: tr(en, 'cancel'),
                              onPressed: _lines.length <= 2
                                  ? null
                                  : () => setState(() {
                                      _lines.removeAt(index).dispose();
                                    }),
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
                    onPressed: () =>
                        setState(() => _lines.add(_JournalDraftLine())),
                    icon: const Icon(Icons.add),
                    label: Text(tr(en, 'newLine')),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${tr(en, 'totalDebit')}: ${_moneyOf(_debitTotal, en, widget.currency)}',
                    ),
                    Text(
                      '${tr(en, 'totalCredit')}: ${_moneyOf(_creditTotal, en, widget.currency)}',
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
    final lines = _lines
        .map(
          (line) => JournalLine(
            accountCode: line.account!,
            debitCents: _parseCents(line.debit.text),
            creditCents: _parseCents(line.credit.text),
          ),
        )
        .toList();
    final validLines =
        JournalEntry.isValidLines(lines) &&
        lines.every((line) => !(line.debitCents > 0 && line.creditCents > 0));
    final debit = lines.fold<int>(0, (sum, line) => sum + line.debitCents);
    final credit = lines.fold<int>(0, (sum, line) => sum + line.creditCents);
    if (!validLines || debit <= 0 || debit != credit) {
      setState(() => _error = tr(widget.english, 'journalMustBalance'));
      return;
    }
    final id = _reference.text.trim().isEmpty
        ? 'J-${_date.year}-${DateTime.now().microsecondsSinceEpoch}'
        : _reference.text.trim();
    Navigator.pop(
      context,
      JournalEntry(
        id: id,
        date: _date,
        description: _description.text.trim(),
        lines: lines,
      ),
    );
  }
}

class _DocumentDialog extends StatefulWidget {
  const _DocumentDialog({required this.isSales, required this.english});

  final bool isSales;
  final bool english;

  @override
  State<_DocumentDialog> createState() => _DocumentDialogState();
}

class _DocumentDialogState extends State<_DocumentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reference = TextEditingController();
  final _party = TextEditingController();
  final _amount = TextEditingController();
  DateTime _date = _today();
  DateTime _dueDate = _today().add(const Duration(days: 30));

  @override
  void dispose() {
    _reference.dispose();
    _party.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    final title = tr(en, widget.isSales ? 'newInvoice' : 'newBill');
    return AlertDialog(
      title: Text(title),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _reference,
                decoration: InputDecoration(labelText: tr(en, 'reference')),
                validator: (value) => _required(value, en),
              ),
              const SizedBox(height: 9),
              TextFormField(
                controller: _party,
                decoration: InputDecoration(labelText: tr(en, 'party')),
                validator: (value) => _required(value, en),
              ),
              const SizedBox(height: 5),
              _datePickerTile(
                context,
                label: tr(en, 'date'),
                date: _date,
                onChanged: (value) => setState(() => _date = value),
                english: en,
              ),
              _datePickerTile(
                context,
                label: tr(en, 'dueDate'),
                date: _dueDate,
                onChanged: (value) => setState(() => _dueDate = value),
                english: en,
              ),
              TextFormField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: tr(en, 'amount')),
                validator: (value) {
                  final amount = _parseCents(value ?? '');
                  return amount > 0 ? null : tr(en, 'amount');
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(en, 'cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(
              context,
              BusinessDocument(
                id: _reference.text.trim(),
                date: _date,
                dueDate: _dueDate,
                party: _party.text.trim(),
                amountCents: _parseCents(_amount.text),
              ),
            );
          },
          child: Text(tr(en, 'save')),
        ),
      ],
    );
  }
}

class _ExpenseDraft {
  const _ExpenseDraft(this.date, this.description, this.amountCents);

  final DateTime date;
  final String description;
  final int amountCents;
}

class _ExpenseDialog extends StatefulWidget {
  const _ExpenseDialog({required this.english});

  final bool english;

  @override
  State<_ExpenseDialog> createState() => _ExpenseDialogState();
}

class _ExpenseDialogState extends State<_ExpenseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _amount = TextEditingController();
  DateTime _date = _today();

  @override
  void dispose() {
    _description.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    return AlertDialog(
      title: Text(tr(en, 'newExpense')),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 430,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _description,
                decoration: InputDecoration(labelText: tr(en, 'description')),
                validator: (value) => _required(value, en),
              ),
              _datePickerTile(
                context,
                label: tr(en, 'date'),
                date: _date,
                onChanged: (value) => setState(() => _date = value),
                english: en,
              ),
              TextFormField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: tr(en, 'amount')),
                validator: (value) =>
                    _parseCents(value ?? '') > 0 ? null : tr(en, 'amount'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(en, 'cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(
              context,
              _ExpenseDraft(
                _date,
                _description.text.trim(),
                _parseCents(_amount.text),
              ),
            );
          },
          child: Text(tr(en, 'save')),
        ),
      ],
    );
  }
}

class _ItemDialog extends StatefulWidget {
  const _ItemDialog({required this.english});

  final bool english;

  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  final _formKey = GlobalKey<FormState>();
  final _sku = TextEditingController();
  final _name = TextEditingController();
  final _quantity = TextEditingController(text: '0');
  final _cost = TextEditingController(text: '0');
  String _category = 'general';

  @override
  void dispose() {
    _sku.dispose();
    _name.dispose();
    _quantity.dispose();
    _cost.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    return AlertDialog(
      title: Text(tr(en, 'newItem')),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 450,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _sku,
                decoration: InputDecoration(labelText: tr(en, 'sku')),
                validator: (value) => _required(value, en),
              ),
              const SizedBox(height: 9),
              TextFormField(
                controller: _name,
                decoration: InputDecoration(labelText: tr(en, 'name')),
                validator: (value) => _required(value, en),
              ),
              const SizedBox(height: 9),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: InputDecoration(labelText: tr(en, 'category')),
                items: [
                  DropdownMenuItem(
                    value: 'general',
                    child: Text(tr(en, 'general')),
                  ),
                  DropdownMenuItem(
                    value: 'service',
                    child: Text(tr(en, 'service')),
                  ),
                ],
                onChanged: (value) =>
                    setState(() => _category = value ?? 'general'),
              ),
              const SizedBox(height: 9),
              TextFormField(
                controller: _quantity,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: tr(en, 'quantity')),
                validator: (value) => _nonNegativeInteger(value, en),
              ),
              const SizedBox(height: 9),
              TextFormField(
                controller: _cost,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: tr(en, 'unitCost')),
                validator: (value) => _nonNegative(value, en),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(en, 'cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(
              context,
              InventoryItem(
                sku: _sku.text.trim(),
                name: _name.text.trim(),
                category: _category,
                quantity: int.tryParse(_quantity.text) ?? 0,
                unitCostCents: _parseCents(_cost.text),
              ),
            );
          },
          child: Text(tr(en, 'save')),
        ),
      ],
    );
  }
}

class _EmployeeDialog extends StatefulWidget {
  const _EmployeeDialog({required this.english});

  final bool english;

  @override
  State<_EmployeeDialog> createState() => _EmployeeDialogState();
}

class _EmployeeDialogState extends State<_EmployeeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _role = TextEditingController();
  final _department = TextEditingController();
  final _salary = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    _department.dispose();
    _salary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    return AlertDialog(
      title: Text(tr(en, 'newEmployee')),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 450,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                decoration: InputDecoration(labelText: tr(en, 'employee')),
                validator: (value) => _required(value, en),
              ),
              const SizedBox(height: 9),
              TextFormField(
                controller: _role,
                decoration: InputDecoration(labelText: tr(en, 'job')),
                validator: (value) => _required(value, en),
              ),
              const SizedBox(height: 9),
              TextFormField(
                controller: _department,
                decoration: InputDecoration(labelText: tr(en, 'department')),
                validator: (value) => _required(value, en),
              ),
              const SizedBox(height: 9),
              TextFormField(
                controller: _salary,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: tr(en, 'salary')),
                validator: (value) => value == null || value.trim().isEmpty
                    ? tr(en, 'required')
                    : _nonNegative(value, en),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(en, 'cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(
              context,
              Employee(
                id: null,
                name: _name.text.trim(),
                role: _role.text.trim(),
                department: _department.text.trim(),
                monthlySalaryCents: _parseCents(_salary.text),
              ),
            );
          },
          child: Text(tr(en, 'save')),
        ),
      ],
    );
  }
}

Widget _datePickerTile(
  BuildContext context, {
  required String label,
  required DateTime date,
  required ValueChanged<DateTime> onChanged,
  required bool english,
}) => ListTile(
  contentPadding: EdgeInsets.zero,
  title: Text(label),
  subtitle: Text(DateFormat.yMMMd(english ? 'en_US' : 'ar_EG').format(date)),
  trailing: const Icon(Icons.calendar_today_outlined),
  onTap: () async {
    final selected = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected != null) onChanged(selected);
  },
);

String? _required(String? value, bool english) =>
    value == null || value.trim().isEmpty ? tr(english, 'required') : null;

String? _nonNegative(String? value, bool english) {
  final amount = double.tryParse((value ?? '').trim().replaceAll(',', ''));
  return amount == null || amount < 0 ? tr(english, 'invalidNumber') : null;
}

String? _nonNegativeInteger(String? value, bool english) {
  final amount = int.tryParse((value ?? '').trim());
  return amount == null || amount < 0 ? tr(english, 'invalidNumber') : null;
}

String _typeLabel(bool english, AccountType type) => switch (type) {
  AccountType.assets => tr(english, 'accountTypeAssets'),
  AccountType.liabilities => tr(english, 'accountTypeLiabilities'),
  AccountType.equity => tr(english, 'accountTypeEquity'),
  AccountType.revenue => tr(english, 'accountTypeRevenue'),
  AccountType.expense => tr(english, 'accountTypeExpense'),
};

String _moneyOf(int cents, bool english, String currency) =>
    NumberFormat.currency(
      locale: english ? 'en_US' : 'ar_EG',
      name: currency,
      decimalDigits: 2,
    ).format(cents / 100);
