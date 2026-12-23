double _number(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

class ErpCompany {
  const ErpCompany({
    required this.id,
    required this.name,
    required this.role,
    this.currency = 'EGP',
  });

  final String id;
  final String name;
  final String role;
  final String currency;

  factory ErpCompany.fromMap(Map<String, dynamic> map, String role) =>
      ErpCompany(
        id: map['id'] as String,
        name: map['name'] as String,
        role: role,
        currency: map['currency'] as String? ?? 'EGP',
      );
}

class ErpAccount {
  const ErpAccount({
    required this.id,
    required this.code,
    required this.nameArabic,
    required this.nameEnglish,
    required this.type,
    required this.openingBalance,
  });

  final String id;
  final String code;
  final String nameArabic;
  final String nameEnglish;
  final String type;
  final double openingBalance;

  String name(bool english) => english ? nameEnglish : nameArabic;

  factory ErpAccount.fromMap(Map<String, dynamic> map) => ErpAccount(
    id: map['id'] as String,
    code: map['code'] as String,
    nameArabic: map['name_ar'] as String,
    nameEnglish: map['name_en'] as String,
    type: map['type'] as String,
    openingBalance: _number(map['opening_balance']),
  );
}

class ErpJournalLine {
  const ErpJournalLine({
    required this.accountId,
    required this.accountCode,
    required this.accountName,
    required this.debit,
    required this.credit,
  });

  final String accountId;
  final String accountCode;
  final String accountName;
  final double debit;
  final double credit;
}

class ErpJournalEntry {
  const ErpJournalEntry({
    required this.id,
    required this.number,
    required this.date,
    required this.description,
    required this.lines,
  });

  final String id;
  final String number;
  final DateTime date;
  final String description;
  final List<ErpJournalLine> lines;

  double get debitTotal => lines.fold(0, (sum, line) => sum + line.debit);
  double get creditTotal => lines.fold(0, (sum, line) => sum + line.credit);
  bool get isBalanced =>
      lines.length >= 2 &&
      debitTotal > 0 &&
      (debitTotal - creditTotal).abs() < 0.005;
}

class ErpDocument {
  const ErpDocument({
    required this.id,
    required this.number,
    required this.date,
    required this.dueDate,
    required this.party,
    required this.amount,
  });

  final String id;
  final String number;
  final DateTime date;
  final DateTime dueDate;
  final String party;
  final double amount;

  factory ErpDocument.fromMap(
    Map<String, dynamic> map, {
    required String numberKey,
    required String dateKey,
    required String partyKey,
  }) => ErpDocument(
    id: map['id'] as String,
    number: map[numberKey] as String,
    date: DateTime.parse(map[dateKey] as String),
    dueDate: DateTime.parse(map['due_date'] as String),
    party: map[partyKey] as String,
    amount: _number(map['amount']),
  );
}

class ErpInventoryItem {
  const ErpInventoryItem({
    required this.id,
    required this.sku,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unitCost,
  });

  final String id;
  final String sku;
  final String name;
  final String category;
  final int quantity;
  final double unitCost;

  factory ErpInventoryItem.fromMap(Map<String, dynamic> map) =>
      ErpInventoryItem(
        id: map['id'] as String,
        sku: map['sku'] as String,
        name: map['name'] as String,
        category: map['category'] as String,
        quantity: map['quantity'] as int,
        unitCost: _number(map['unit_cost']),
      );
}

class ErpEmployee {
  const ErpEmployee({
    required this.id,
    required this.name,
    required this.jobTitle,
    required this.department,
    required this.monthlySalary,
  });

  final String id;
  final String name;
  final String jobTitle;
  final String department;
  final double monthlySalary;

  factory ErpEmployee.fromMap(Map<String, dynamic> map) => ErpEmployee(
    id: map['id'] as String,
    name: map['name'] as String,
    jobTitle: map['job_title'] as String,
    department: map['department'] as String,
    monthlySalary: _number(map['monthly_salary']),
  );
}

class ErpMember {
  const ErpMember({required this.id, required this.email, required this.role});

  final String id;
  final String email;
  final String role;

  factory ErpMember.fromMap(Map<String, dynamic> map) => ErpMember(
    id: map['member_id'] as String,
    email: map['member_email'] as String? ?? '',
    role: map['member_role'] as String,
  );
}

class ErpWorkspaceData {
  const ErpWorkspaceData({
    required this.accounts,
    required this.entries,
    required this.sales,
    required this.purchases,
    required this.items,
    required this.employees,
  });

  final List<ErpAccount> accounts;
  final List<ErpJournalEntry> entries;
  final List<ErpDocument> sales;
  final List<ErpDocument> purchases;
  final List<ErpInventoryItem> items;
  final List<ErpEmployee> employees;

  static const empty = ErpWorkspaceData(
    accounts: [],
    entries: [],
    sales: [],
    purchases: [],
    items: [],
    employees: [],
  );
}

class ErpGlossaryTerm {
  const ErpGlossaryTerm(
    this.arabic,
    this.english,
    this.definitionArabic,
    this.definitionEnglish,
  );

  final String arabic;
  final String english;
  final String definitionArabic;
  final String definitionEnglish;

  static const all = <ErpGlossaryTerm>[
    ErpGlossaryTerm(
      'الأصول',
      'Assets',
      'موارد تملكها المنشأة أو تسيطر عليها ويتوقع أن تحقق منافع اقتصادية مستقبلية.',
      'Resources controlled by a business that are expected to provide future economic benefit.',
    ),
    ErpGlossaryTerm(
      'الالتزامات',
      'Liabilities',
      'ديون وتعهدات على المنشأة تجاه أطراف أخرى، مثل الموردين والقروض.',
      'Obligations owed by a business to other parties, such as suppliers or lenders.',
    ),
    ErpGlossaryTerm(
      'حقوق الملكية',
      'Equity',
      'صافي حصة المالكين بعد خصم الالتزامات من الأصول.',
      'The owners’ residual interest after liabilities are deducted from assets.',
    ),
    ErpGlossaryTerm(
      'الإيرادات',
      'Revenue',
      'المبالغ الناتجة عن النشاط خلال فترة مالية قبل خصم المصروفات.',
      'Amounts earned from business activities before expenses.',
    ),
    ErpGlossaryTerm(
      'المصروفات',
      'Expenses',
      'تكاليف استهلاك الموارد اللازمة لتشغيل النشاط وتحقيق الإيرادات.',
      'Costs incurred to operate the business and generate revenue.',
    ),
    ErpGlossaryTerm(
      'القيد المزدوج',
      'Double-entry',
      'كل معاملة تسجل في طرف مدين وطرف دائن متساويين للمحافظة على توازن الدفاتر.',
      'Each transaction records equal debits and credits to keep the books in balance.',
    ),
    ErpGlossaryTerm(
      'المدين',
      'Debit',
      'الطرف الأيسر من القيد؛ يزيد الأصول والمصروفات عادةً.',
      'The left side of an entry; generally increases assets and expenses.',
    ),
    ErpGlossaryTerm(
      'الدائن',
      'Credit',
      'الطرف الأيمن من القيد؛ يزيد الالتزامات وحقوق الملكية والإيرادات عادةً.',
      'The right side of an entry; generally increases liabilities, equity and revenue.',
    ),
    ErpGlossaryTerm(
      'دفتر الأستاذ',
      'General ledger',
      'السجل الذي يجمع الحركات المرحلة لكل حساب.',
      'The record that collects posted transactions for each account.',
    ),
    ErpGlossaryTerm(
      'ميزان المراجعة',
      'Trial balance',
      'قائمة أرصدة للتحقق من تساوي مجموع المدين والدائن.',
      'A listing of account balances used to verify total debits equal total credits.',
    ),
    ErpGlossaryTerm(
      'الذمم المدينة',
      'Accounts receivable',
      'مبالغ مستحقة للمنشأة من العملاء مقابل مبيعات آجلة.',
      'Amounts due to the business from customers for credit sales.',
    ),
    ErpGlossaryTerm(
      'الذمم الدائنة',
      'Accounts payable',
      'مبالغ مستحقة على المنشأة للموردين.',
      'Amounts the business owes suppliers for goods or services received.',
    ),
    ErpGlossaryTerm(
      'أساس الاستحقاق',
      'Accrual basis',
      'إثبات الإيراد والمصروف عند تحقق الاستحقاق.',
      'Recognizing income and expenses when earned or incurred.',
    ),
    ErpGlossaryTerm(
      'الأساس النقدي',
      'Cash basis',
      'إثبات الإيراد والمصروف عند قبض النقد أو دفعه.',
      'Recognizing income and expenses when cash is received or paid.',
    ),
    ErpGlossaryTerm(
      'الفترة المالية',
      'Fiscal period',
      'المدة الزمنية التي تعد عنها التقارير والقوائم المالية.',
      'A period for which financial statements and reports are prepared.',
    ),
    ErpGlossaryTerm(
      'القيد الافتتاحي',
      'Opening entry',
      'قيد لإثبات الأرصدة المرحلة عند بدء استخدام النظام.',
      'An entry recording brought-forward balances at system setup.',
    ),
    ErpGlossaryTerm(
      'الإهلاك',
      'Depreciation',
      'توزيع تكلفة الأصل الملموس على عمره الإنتاجي.',
      'Allocating the cost of a tangible asset over its useful life.',
    ),
    ErpGlossaryTerm(
      'المخصص',
      'Provision',
      'مبلغ يثبت لمواجهة التزام أو خسارة محتملة قابلة للتقدير.',
      'An amount recognized for a probable obligation or estimable loss.',
    ),
    ErpGlossaryTerm(
      'التسوية البنكية',
      'Bank reconciliation',
      'مطابقة كشف البنك مع رصيد البنك في دفاتر المنشأة.',
      'Matching a bank statement balance with the balance in the books.',
    ),
    ErpGlossaryTerm(
      'قائمة الدخل',
      'Income statement',
      'قائمة تلخص الإيرادات والمصروفات وصافي الربح أو الخسارة.',
      'A report summarizing revenue, expenses and net income or loss.',
    ),
    ErpGlossaryTerm(
      'الميزانية العمومية',
      'Balance sheet',
      'قائمة الأصول والالتزامات وحقوق الملكية في تاريخ محدد.',
      'A statement of assets, liabilities and equity at a specific date.',
    ),
    ErpGlossaryTerm(
      'التدفق النقدي',
      'Cash flow',
      'حركة النقد الداخل والخارج مصنفة حسب طبيعة النشاط.',
      'Cash inflows and outflows classified by activity.',
    ),
    ErpGlossaryTerm(
      'تكلفة البضاعة المباعة',
      'Cost of goods sold',
      'التكلفة المباشرة للبضائع أو المنتجات التي تم بيعها.',
      'Direct costs of goods or products sold.',
    ),
    ErpGlossaryTerm(
      'ضريبة القيمة المضافة',
      'VAT',
      'ضريبة استهلاك غير مباشرة تختلف متطلباتها حسب الدولة.',
      'An indirect consumption tax whose rules vary by jurisdiction.',
    ),
    ErpGlossaryTerm(
      'مركز التكلفة',
      'Cost center',
      'وحدة تنظيمية تجمع التكاليف لقياس الإنفاق والمسؤولية.',
      'An organizational unit used to track costs and accountability.',
    ),
    ErpGlossaryTerm(
      'السنة المالية',
      'Fiscal year',
      'دورة سنوية تحددها المنشأة لإعداد التقارير.',
      'A 12-month accounting period chosen for reporting.',
    ),
  ];
}
