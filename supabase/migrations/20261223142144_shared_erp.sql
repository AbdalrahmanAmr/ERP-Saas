create table public.companies (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) between 2 and 120),
  currency text not null default 'EGP'
    check (currency in ('EGP', 'USD', 'EUR', 'SAR', 'AED', 'GBP')),
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create table public.company_members (
  company_id uuid not null references public.companies(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('owner', 'admin', 'accountant', 'viewer')),
  created_at timestamptz not null default now(),
  primary key (company_id, user_id)
);
create index company_members_user_id_idx
  on public.company_members (user_id);

create table public.accounts (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  code text not null,
  name_ar text not null,
  name_en text not null,
  type text not null check (type in ('assets', 'liabilities', 'equity', 'revenue', 'expense')),
  opening_balance numeric(18, 2) not null default 0,
  created_at timestamptz not null default now(),
  unique (company_id, code),
  unique (id, company_id)
);

create table public.journal_entries (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  entry_number text not null,
  entry_date date not null,
  description text not null,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  unique (company_id, entry_number),
  unique (id, company_id)
);

create table public.journal_lines (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null,
  entry_id uuid not null,
  account_id uuid not null,
  debit numeric(18, 2) not null default 0 check (debit >= 0),
  credit numeric(18, 2) not null default 0 check (credit >= 0),
  created_at timestamptz not null default now(),
  foreign key (entry_id, company_id)
    references public.journal_entries(id, company_id) on delete restrict,
  foreign key (account_id, company_id)
    references public.accounts(id, company_id) on delete restrict,
  check ((debit > 0 and credit = 0) or (credit > 0 and debit = 0))
);

create table public.sales_invoices (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  invoice_number text not null,
  invoice_date date not null,
  due_date date not null,
  customer text not null,
  amount numeric(18, 2) not null check (amount > 0),
  journal_entry_id uuid not null,
  created_at timestamptz not null default now(),
  unique (company_id, invoice_number),
  foreign key (journal_entry_id, company_id)
    references public.journal_entries(id, company_id) on delete restrict
);

create table public.purchase_bills (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  bill_number text not null,
  bill_date date not null,
  due_date date not null,
  supplier text not null,
  amount numeric(18, 2) not null check (amount > 0),
  journal_entry_id uuid not null,
  created_at timestamptz not null default now(),
  unique (company_id, bill_number),
  foreign key (journal_entry_id, company_id)
    references public.journal_entries(id, company_id) on delete restrict
);

create table public.inventory_items (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  sku text not null,
  name text not null,
  category text not null default 'general',
  quantity integer not null default 0 check (quantity >= 0),
  unit_cost numeric(18, 2) not null default 0 check (unit_cost >= 0),
  created_at timestamptz not null default now(),
  unique (company_id, sku)
);

create table public.employees (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  name text not null,
  job_title text not null,
  department text not null,
  monthly_salary numeric(18, 2) not null default 0 check (monthly_salary >= 0),
  created_at timestamptz not null default now()
);

create index journal_entries_company_date_idx
  on public.journal_entries (company_id, entry_date desc);
create index journal_lines_entry_idx
  on public.journal_lines (entry_id);
create index sales_invoices_company_date_idx
  on public.sales_invoices (company_id, invoice_date desc);
create index purchase_bills_company_date_idx
  on public.purchase_bills (company_id, bill_date desc);

create schema if not exists private;

create or replace function private.has_company_role(
  target_company uuid,
  allowed_roles text[]
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.company_members membership
    where membership.company_id = target_company
      and membership.user_id = auth.uid()
      and membership.role = any (allowed_roles)
  );
$$;

revoke all on function private.has_company_role(uuid, text[]) from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.has_company_role(uuid, text[]) to authenticated;

create or replace function public.create_company(company_name text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_company_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Sign in before creating a company.';
  end if;
  if length(trim(company_name)) < 2 or length(trim(company_name)) > 120 then
    raise exception 'Company name must be between 2 and 120 characters.';
  end if;

  insert into public.companies (name, created_by)
  values (trim(company_name), auth.uid())
  returning id into new_company_id;

  insert into public.company_members (company_id, user_id, role)
  values (new_company_id, auth.uid(), 'owner');

  insert into public.accounts (company_id, code, name_ar, name_en, type)
  values
    (new_company_id, '1000', 'النقدية بالصندوق', 'Cash', 'assets'),
    (new_company_id, '1010', 'الحساب البنكي', 'Bank', 'assets'),
    (new_company_id, '1100', 'العملاء', 'Accounts receivable', 'assets'),
    (new_company_id, '1200', 'المخزون', 'Inventory', 'assets'),
    (new_company_id, '2000', 'الموردون', 'Accounts payable', 'liabilities'),
    (new_company_id, '2100', 'ضريبة مستحقة', 'Tax payable', 'liabilities'),
    (new_company_id, '3000', 'رأس المال', 'Owner equity', 'equity'),
    (new_company_id, '4000', 'إيرادات المبيعات', 'Sales revenue', 'revenue'),
    (new_company_id, '5000', 'تكلفة المبيعات', 'Cost of goods sold', 'expense'),
    (new_company_id, '6100', 'مصروفات إدارية', 'Administrative expenses', 'expense'),
    (new_company_id, '6200', 'مصروفات تشغيلية', 'General expenses', 'expense');

  return new_company_id;
end;
$$;

create or replace function public.create_journal_entry(
  target_company uuid,
  entry_number text,
  entry_date date,
  entry_description text,
  lines jsonb
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_entry_id uuid;
  debit_total numeric(18, 2);
  credit_total numeric(18, 2);
begin
  if not private.has_company_role(
    target_company,
    array['owner', 'admin', 'accountant']
  ) then
    raise exception 'You do not have permission to post entries for this company.';
  end if;
  if length(trim(entry_number)) = 0 or length(trim(entry_description)) = 0 then
    raise exception 'Entry number and description are required.';
  end if;
  if jsonb_typeof(lines) <> 'array' or jsonb_array_length(lines) < 2 then
    raise exception 'A journal entry needs at least two lines.';
  end if;
  if exists (
    select 1
    from jsonb_to_recordset(lines) as line(account_id uuid, debit numeric, credit numeric)
    where line.account_id is null
      or line.debit is null
      or line.credit is null
      or line.debit < 0
      or line.credit < 0
      or line.debit <> round(line.debit, 2)
      or line.credit <> round(line.credit, 2)
      or (line.debit = 0 and line.credit = 0)
      or (line.debit > 0 and line.credit > 0)
  ) then
    raise exception 'Each journal line must have one positive debit or credit.';
  end if;
  if exists (
    select 1
    from jsonb_to_recordset(lines) as line(account_id uuid, debit numeric, credit numeric)
    left join public.accounts account
      on account.id = line.account_id and account.company_id = target_company
    where account.id is null
  ) then
    raise exception 'Journal lines can only use accounts in this company.';
  end if;

  select coalesce(sum(line.debit), 0), coalesce(sum(line.credit), 0)
  into debit_total, credit_total
  from jsonb_to_recordset(lines) as line(account_id uuid, debit numeric, credit numeric);

  if debit_total <= 0 or debit_total <> credit_total then
    raise exception 'Journal entry debits and credits must balance.';
  end if;

  insert into public.journal_entries (
    company_id, entry_number, entry_date, description, created_by
  )
  values (
    target_company, trim(entry_number), entry_date, trim(entry_description), auth.uid()
  )
  returning id into new_entry_id;

  insert into public.journal_lines (
    company_id, entry_id, account_id, debit, credit
  )
  select target_company, new_entry_id, line.account_id, line.debit, line.credit
  from jsonb_to_recordset(lines) as line(account_id uuid, debit numeric, credit numeric);

  return new_entry_id;
end;
$$;

create or replace function public.create_business_document(
  target_company uuid,
  document_number text,
  document_date date,
  document_due_date date,
  counterparty text,
  document_amount numeric,
  is_sales boolean
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  receivable_or_payable uuid;
  revenue_or_expense uuid;
  journal_id uuid;
begin
  if not private.has_company_role(
    target_company,
    array['owner', 'admin', 'accountant']
  ) then
    raise exception 'You do not have permission to post documents for this company.';
  end if;
  if document_amount is null or document_amount <= 0 then
    raise exception 'Document amount must be greater than zero.';
  end if;
  if document_amount <> round(document_amount, 2) then
    raise exception 'Document amount cannot have more than two decimal places.';
  end if;
  if document_date is null or document_due_date < document_date then
    raise exception 'Document due date cannot be before its issue date.';
  end if;
  if length(trim(document_number)) = 0 or length(trim(counterparty)) = 0 then
    raise exception 'Document number and customer or supplier are required.';
  end if;

  if is_sales then
    select id into receivable_or_payable
    from public.accounts
    where company_id = target_company and code = '1100';
    select id into revenue_or_expense
    from public.accounts
    where company_id = target_company and code = '4000';
  else
    select id into receivable_or_payable
    from public.accounts
    where company_id = target_company and code = '2000';
    select id into revenue_or_expense
    from public.accounts
    where company_id = target_company and code = '6200';
  end if;

  if receivable_or_payable is null or revenue_or_expense is null then
    raise exception 'Required control accounts are missing from the chart of accounts.';
  end if;

  if is_sales then
    journal_id := public.create_journal_entry(
      target_company,
      trim(document_number),
      document_date,
      'Sales invoice — ' || trim(counterparty),
      jsonb_build_array(
        jsonb_build_object('account_id', receivable_or_payable, 'debit', document_amount, 'credit', 0),
        jsonb_build_object('account_id', revenue_or_expense, 'debit', 0, 'credit', document_amount)
      )
    );
    insert into public.sales_invoices (
      company_id, invoice_number, invoice_date, due_date, customer, amount, journal_entry_id
    )
    values (
      target_company, trim(document_number), document_date, document_due_date,
      trim(counterparty), document_amount, journal_id
    );
  else
    journal_id := public.create_journal_entry(
      target_company,
      trim(document_number),
      document_date,
      'Purchase bill — ' || trim(counterparty),
      jsonb_build_array(
        jsonb_build_object('account_id', revenue_or_expense, 'debit', document_amount, 'credit', 0),
        jsonb_build_object('account_id', receivable_or_payable, 'debit', 0, 'credit', document_amount)
      )
    );
    insert into public.purchase_bills (
      company_id, bill_number, bill_date, due_date, supplier, amount, journal_entry_id
    )
    values (
      target_company, trim(document_number), document_date, document_due_date,
      trim(counterparty), document_amount, journal_id
    );
  end if;

  return journal_id;
end;
$$;

create or replace function public.list_company_members(target_company uuid)
returns table (member_id uuid, member_email text, member_role text)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not private.has_company_role(
    target_company,
    array['owner', 'admin', 'accountant', 'viewer']
  ) then
    raise exception 'You do not belong to this company.';
  end if;

  return query
  select membership.user_id, users.email::text, membership.role
  from public.company_members membership
  join auth.users users on users.id = membership.user_id
  where membership.company_id = target_company
  order by membership.created_at;
end;
$$;

create or replace function public.add_company_member(
  target_company uuid,
  member_email text,
  member_role text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  invited_user_id uuid;
begin
  if member_email is null or length(trim(member_email)) = 0 then
    raise exception 'Member email is required.';
  end if;
  if not private.has_company_role(target_company, array['owner', 'admin']) then
    raise exception 'Only a company owner or admin can add team members.';
  end if;
  if member_role not in ('admin', 'accountant', 'viewer') then
    raise exception 'Choose an allowed company role.';
  end if;
  if member_role = 'admin'
     and not private.has_company_role(target_company, array['owner']) then
    raise exception 'Only the owner can assign the admin role.';
  end if;

  select users.id into invited_user_id
  from auth.users users
  where lower(users.email) = lower(trim(member_email))
  limit 1;
  if invited_user_id is null then
    raise exception 'The user must create an account before being added.';
  end if;

  insert into public.company_members (company_id, user_id, role)
  values (target_company, invited_user_id, member_role)
  on conflict (company_id, user_id)
  do update set role = excluded.role;
end;
$$;

revoke all on function public.create_company(text) from public, anon;
revoke all on function public.create_journal_entry(uuid, text, date, text, jsonb) from public, anon;
revoke all on function public.create_business_document(uuid, text, date, date, text, numeric, boolean) from public, anon;
revoke all on function public.list_company_members(uuid) from public, anon;
revoke all on function public.add_company_member(uuid, text, text) from public, anon;

grant execute on function public.create_company(text) to authenticated;
grant execute on function public.create_journal_entry(uuid, text, date, text, jsonb) to authenticated;
grant execute on function public.create_business_document(uuid, text, date, date, text, numeric, boolean) to authenticated;
grant execute on function public.list_company_members(uuid) to authenticated;
grant execute on function public.add_company_member(uuid, text, text) to authenticated;

alter table public.companies enable row level security;
alter table public.company_members enable row level security;
alter table public.accounts enable row level security;
alter table public.journal_entries enable row level security;
alter table public.journal_lines enable row level security;
alter table public.sales_invoices enable row level security;
alter table public.purchase_bills enable row level security;
alter table public.inventory_items enable row level security;
alter table public.employees enable row level security;

revoke all on
  public.companies,
  public.company_members,
  public.accounts,
  public.journal_entries,
  public.journal_lines,
  public.sales_invoices,
  public.purchase_bills,
  public.inventory_items,
  public.employees
from public, anon, authenticated;

grant select, update on public.companies to authenticated;
grant select on public.company_members to authenticated;
grant select, insert, update, delete on public.accounts to authenticated;
grant select on
  public.journal_entries,
  public.journal_lines,
  public.sales_invoices,
  public.purchase_bills
to authenticated;
grant select, insert, update, delete on
  public.inventory_items,
  public.employees
to authenticated;

create policy "company members can read their companies"
  on public.companies for select to authenticated
  using (private.has_company_role(id, array['owner', 'admin', 'accountant', 'viewer']));
create policy "company owners and admins can update company settings"
  on public.companies for update to authenticated
  using (private.has_company_role(id, array['owner', 'admin']))
  with check (private.has_company_role(id, array['owner', 'admin']));

create policy "members can read memberships in their companies"
  on public.company_members for select to authenticated
  using (
    user_id = auth.uid()
    or private.has_company_role(company_id, array['owner', 'admin', 'accountant', 'viewer'])
  );

create policy "members can read company accounts"
  on public.accounts for select to authenticated
  using (private.has_company_role(company_id, array['owner', 'admin', 'accountant', 'viewer']));
create policy "accountants can create company accounts"
  on public.accounts for insert to authenticated
  with check (private.has_company_role(company_id, array['owner', 'admin', 'accountant']));
create policy "accountants can update company accounts"
  on public.accounts for update to authenticated
  using (private.has_company_role(company_id, array['owner', 'admin', 'accountant']))
  with check (private.has_company_role(company_id, array['owner', 'admin', 'accountant']));
create policy "admins can delete company accounts"
  on public.accounts for delete to authenticated
  using (private.has_company_role(company_id, array['owner', 'admin']));

create policy "members can read journal entries"
  on public.journal_entries for select to authenticated
  using (private.has_company_role(company_id, array['owner', 'admin', 'accountant', 'viewer']));
create policy "members can read journal lines"
  on public.journal_lines for select to authenticated
  using (private.has_company_role(company_id, array['owner', 'admin', 'accountant', 'viewer']));

create policy "members can read sales invoices"
  on public.sales_invoices for select to authenticated
  using (private.has_company_role(company_id, array['owner', 'admin', 'accountant', 'viewer']));
create policy "members can read purchase bills"
  on public.purchase_bills for select to authenticated
  using (private.has_company_role(company_id, array['owner', 'admin', 'accountant', 'viewer']));

create policy "members can read inventory items"
  on public.inventory_items for select to authenticated
  using (private.has_company_role(company_id, array['owner', 'admin', 'accountant', 'viewer']));
create policy "accountants can manage inventory items"
  on public.inventory_items for all to authenticated
  using (private.has_company_role(company_id, array['owner', 'admin', 'accountant']))
  with check (private.has_company_role(company_id, array['owner', 'admin', 'accountant']));

create policy "members can read employees"
  on public.employees for select to authenticated
  using (private.has_company_role(company_id, array['owner', 'admin', 'accountant', 'viewer']));
create policy "admins can manage employee records"
  on public.employees for all to authenticated
  using (private.has_company_role(company_id, array['owner', 'admin']))
  with check (private.has_company_role(company_id, array['owner', 'admin']));

do $$
declare
  table_name text;
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    foreach table_name in array array[
      'companies',
      'company_members',
      'accounts',
      'journal_entries',
      'journal_lines',
      'sales_invoices',
      'purchase_bills',
      'inventory_items',
      'employees'
    ]
    loop
      if not exists (
        select 1 from pg_publication_tables
        where pubname = 'supabase_realtime'
          and schemaname = 'public'
          and tablename = table_name
      ) then
        execute format('alter publication supabase_realtime add table public.%I', table_name);
      end if;
    end loop;
  end if;
end;
$$;
