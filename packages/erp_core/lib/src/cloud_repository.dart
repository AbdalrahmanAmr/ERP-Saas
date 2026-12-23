import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

class ErpCloudRepository {
  ErpCloudRepository(this.client, this.companyId);

  final SupabaseClient client;
  final String companyId;
  RealtimeChannel? _channel;

  Future<List<ErpCompany>> loadCompanies() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return [];

    final memberships = await client
        .from('company_members')
        .select('company_id, role')
        .eq('user_id', userId);
    if (memberships.isEmpty) return [];

    final roles = <String, String>{
      for (final membership in memberships)
        membership['company_id'] as String: membership['role'] as String,
    };
    final companies = await client
        .from('companies')
        .select('id, name, currency')
        .inFilter('id', roles.keys.toList());
    return companies
        .map(
          (company) =>
              ErpCompany.fromMap(company, roles[company['id']] ?? 'viewer'),
        )
        .toList();
  }

  Future<String> createCompany(String name) async {
    final result = await client.rpc(
      'create_company',
      params: {'company_name': name.trim()},
    );
    return result as String;
  }

  Future<void> updateCompany({
    required String name,
    required String currency,
  }) async {
    final updated = await client
        .from('companies')
        .update({'name': name.trim(), 'currency': currency})
        .eq('id', companyId)
        .select('id');
    if (updated.isEmpty) {
      throw StateError('Company settings were not updated.');
    }
  }

  Future<ErpWorkspaceData> loadWorkspace() async {
    final results = await Future.wait<dynamic>([
      client
          .from('accounts')
          .select('id, code, name_ar, name_en, type, opening_balance')
          .eq('company_id', companyId)
          .order('code'),
      client
          .from('journal_entries')
          .select('id, entry_number, entry_date, description')
          .eq('company_id', companyId)
          .order('entry_date', ascending: false)
          .order('created_at', ascending: false),
      client
          .from('journal_lines')
          .select('entry_id, account_id, debit, credit')
          .eq('company_id', companyId),
      client
          .from('sales_invoices')
          .select(
            'id, invoice_number, invoice_date, due_date, customer, amount',
          )
          .eq('company_id', companyId)
          .order('invoice_date', ascending: false),
      client
          .from('purchase_bills')
          .select('id, bill_number, bill_date, due_date, supplier, amount')
          .eq('company_id', companyId)
          .order('bill_date', ascending: false),
      client
          .from('inventory_items')
          .select('id, sku, name, category, quantity, unit_cost')
          .eq('company_id', companyId)
          .order('name'),
      client
          .from('employees')
          .select('id, name, job_title, department, monthly_salary')
          .eq('company_id', companyId)
          .order('name'),
    ]);

    final accounts = (results[0] as List)
        .map((row) => ErpAccount.fromMap(row))
        .toList();
    final accountById = {for (final account in accounts) account.id: account};
    final rawLines = results[2] as List;
    final linesByEntry = <String, List<ErpJournalLine>>{};
    for (final row in rawLines) {
      final account = accountById[row['account_id']];
      if (account == null) continue;
      (linesByEntry[row['entry_id'] as String] ??= []).add(
        ErpJournalLine(
          accountId: account.id,
          accountCode: account.code,
          accountName: account.nameEnglish,
          debit: _asDouble(row['debit']),
          credit: _asDouble(row['credit']),
        ),
      );
    }

    final entries = (results[1] as List).map((row) {
      final id = row['id'] as String;
      return ErpJournalEntry(
        id: id,
        number: row['entry_number'] as String,
        date: DateTime.parse(row['entry_date'] as String),
        description: row['description'] as String,
        lines: linesByEntry[id] ?? const [],
      );
    }).toList();

    return ErpWorkspaceData(
      accounts: accounts,
      entries: entries,
      sales: (results[3] as List)
          .map(
            (row) => ErpDocument.fromMap(
              row,
              numberKey: 'invoice_number',
              dateKey: 'invoice_date',
              partyKey: 'customer',
            ),
          )
          .toList(),
      purchases: (results[4] as List)
          .map(
            (row) => ErpDocument.fromMap(
              row,
              numberKey: 'bill_number',
              dateKey: 'bill_date',
              partyKey: 'supplier',
            ),
          )
          .toList(),
      items: (results[5] as List)
          .map((row) => ErpInventoryItem.fromMap(row))
          .toList(),
      employees: (results[6] as List)
          .map((row) => ErpEmployee.fromMap(row))
          .toList(),
    );
  }

  Future<void> createAccount({
    required String code,
    required String nameArabic,
    required String nameEnglish,
    required String type,
  }) async {
    await client.from('accounts').insert({
      'company_id': companyId,
      'code': code.trim(),
      'name_ar': nameArabic.trim(),
      'name_en': nameEnglish.trim(),
      'type': type,
    });
  }

  Future<void> createJournalEntry({
    required String number,
    required DateTime date,
    required String description,
    required List<ErpJournalLine> lines,
  }) async {
    if (!_isBalanced(lines)) {
      throw ArgumentError('Journal entry debits and credits must balance.');
    }
    await client.rpc(
      'create_journal_entry',
      params: {
        'target_company': companyId,
        'entry_number': number.trim(),
        'entry_date': _date(date),
        'entry_description': description.trim(),
        'lines': lines
            .map(
              (line) => {
                'account_id': line.accountId,
                'debit': line.debit,
                'credit': line.credit,
              },
            )
            .toList(),
      },
    );
  }

  Future<void> createDocument({
    required bool sales,
    required String number,
    required DateTime date,
    required DateTime dueDate,
    required String party,
    required double amount,
  }) async {
    if (amount <= 0 || !_hasTwoDecimalPlaces(amount)) {
      throw ArgumentError('Document amount must be greater than zero.');
    }
    await client.rpc(
      'create_business_document',
      params: {
        'target_company': companyId,
        'document_number': number.trim(),
        'document_date': _date(date),
        'document_due_date': _date(dueDate),
        'counterparty': party.trim(),
        'document_amount': amount,
        'is_sales': sales,
      },
    );
  }

  Future<void> createExpense({
    required DateTime date,
    required String description,
    required double amount,
    required List<ErpAccount> accounts,
  }) async {
    final expense = accounts.where((account) => account.type == 'expense');
    final cash = accounts.where(
      (account) =>
          account.type == 'assets' &&
          RegExp(r'cash|bank|نقد|بنك', caseSensitive: false).hasMatch(
            '${account.nameEnglish} ${account.nameArabic} ${account.code}',
          ),
    );
    if (expense.isEmpty || cash.isEmpty) {
      throw StateError(
        'Add an expense account and cash or bank account first.',
      );
    }
    final now = DateTime.now();
    final number = 'J-${now.year}-${now.microsecondsSinceEpoch}';
    await createJournalEntry(
      number: number,
      date: date,
      description: description,
      lines: [
        ErpJournalLine(
          accountId: expense.first.id,
          accountCode: expense.first.code,
          accountName: expense.first.nameEnglish,
          debit: amount,
          credit: 0,
        ),
        ErpJournalLine(
          accountId: cash.first.id,
          accountCode: cash.first.code,
          accountName: cash.first.nameEnglish,
          debit: 0,
          credit: amount,
        ),
      ],
    );
  }

  Future<void> createInventoryItem({
    required String sku,
    required String name,
    required String category,
    required int quantity,
    required double unitCost,
  }) async {
    if (quantity < 0 || unitCost < 0 || !_hasTwoDecimalPlaces(unitCost)) {
      throw ArgumentError('Inventory quantity and unit cost must be valid.');
    }
    await client.from('inventory_items').insert({
      'company_id': companyId,
      'sku': sku.trim(),
      'name': name.trim(),
      'category': category,
      'quantity': quantity,
      'unit_cost': unitCost,
    });
  }

  Future<void> createEmployee({
    required String name,
    required String jobTitle,
    required String department,
    required double monthlySalary,
  }) async {
    if (monthlySalary < 0 || !_hasTwoDecimalPlaces(monthlySalary)) {
      throw ArgumentError('Monthly salary must be a valid amount.');
    }
    await client.from('employees').insert({
      'company_id': companyId,
      'name': name.trim(),
      'job_title': jobTitle.trim(),
      'department': department.trim(),
      'monthly_salary': monthlySalary,
    });
  }

  Future<List<ErpMember>> loadMembers() async {
    final result = await client.rpc(
      'list_company_members',
      params: {'target_company': companyId},
    );
    return (result as List)
        .map((row) => ErpMember.fromMap(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<void> addMember({required String email, required String role}) async {
    await client.rpc(
      'add_company_member',
      params: {
        'target_company': companyId,
        'member_email': email.trim(),
        'member_role': role,
      },
    );
  }

  RealtimeChannel subscribe(void Function() onChanged) {
    final channel = client.channel('company:$companyId');
    for (final table in const [
      'accounts',
      'journal_entries',
      'journal_lines',
      'sales_invoices',
      'purchase_bills',
      'inventory_items',
      'employees',
      'company_members',
    ]) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'company_id',
          value: companyId,
        ),
        callback: (_) => onChanged(),
      );
    }
    channel.subscribe();
    _channel = channel;
    return channel;
  }

  Future<void> unsubscribe() async {
    final channel = _channel;
    _channel = null;
    if (channel != null) await client.removeChannel(channel);
  }

  static bool _isBalanced(List<ErpJournalLine> lines) {
    if (lines.length < 2) return false;
    var debitCents = 0;
    var creditCents = 0;
    for (final line in lines) {
      if (line.debit < 0 ||
          line.credit < 0 ||
          !_hasTwoDecimalPlaces(line.debit) ||
          !_hasTwoDecimalPlaces(line.credit) ||
          (line.debit > 0 && line.credit > 0) ||
          (line.debit == 0 && line.credit == 0)) {
        return false;
      }
      debitCents += (line.debit * 100).round();
      creditCents += (line.credit * 100).round();
    }
    return debitCents > 0 && debitCents == creditCents;
  }

  static bool _hasTwoDecimalPlaces(double amount) =>
      amount.isFinite && (amount * 100 - (amount * 100).round()).abs() < 1e-7;

  static double _asDouble(Object? value) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
