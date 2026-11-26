/// SQLite schema, version 1.
///
/// Differences from the MySQL version:
///  * No users table: the app has one owner, protected by a PIN kept in `settings`.
///  * ONE stock table, `stock_ledger`. Every event that changes stock writes rows
///    into it. Current stock = SUM(qty_change) per product and location (voided = 0).
///  * FOC, adjustments and transfers have no tables of their own: they are ledger rows.
///    purchases / sales keep their document tables (header + items) for receipts and prices.
///  * Money is stored as whole Ks (INTEGER).
///
/// Version 3 adds the Kitchen module (`k_*` tables). Quantities there are whole
/// thousandths (1.5 = 1500) so fractions such as 2.5 ပိဿာ never suffer rounding drift.
const int schemaVersion = 8;

const List<String> _barStatements = [
  '''
  CREATE TABLE settings (
    key   TEXT PRIMARY KEY,
    value TEXT NOT NULL
  )''',
  '''
  CREATE TABLE categories (
    category_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    category_name TEXT NOT NULL UNIQUE,
    description   TEXT,
    is_active     INTEGER NOT NULL DEFAULT 1
  )''',
  '''
  CREATE TABLE size_types (
    size_type_id INTEGER PRIMARY KEY AUTOINCREMENT,
    code         TEXT NOT NULL UNIQUE,
    name         TEXT NOT NULL,
    unit         TEXT NOT NULL DEFAULT 'piece',
    description  TEXT,
    is_active    INTEGER NOT NULL DEFAULT 1
  )''',
  '''
  CREATE TABLE products (
    product_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    product_name TEXT NOT NULL,
    category_id  INTEGER NOT NULL REFERENCES categories(category_id),
    size_type_id INTEGER REFERENCES size_types(size_type_id),
    description  TEXT,
    sell_price   INTEGER NOT NULL DEFAULT 0,
    is_active    INTEGER NOT NULL DEFAULT 1,
    created_at   TEXT NOT NULL DEFAULT (datetime('now','localtime'))
  )''',
  '''
  CREATE UNIQUE INDEX uq_product ON products(product_name, category_id, IFNULL(size_type_id, 0))''',
  '''
  CREATE TABLE suppliers (
    supplier_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    supplier_name TEXT NOT NULL UNIQUE,
    phone         TEXT,
    address       TEXT,
    description   TEXT,
    is_active     INTEGER NOT NULL DEFAULT 1
  )''',
  '''
  CREATE TABLE purchases (
    purchase_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    supplier_id   INTEGER REFERENCES suppliers(supplier_id),
    purchase_date TEXT NOT NULL,
    total_amount  INTEGER NOT NULL DEFAULT 0,
    description   TEXT,
    status        TEXT NOT NULL DEFAULT 'completed' CHECK (status IN ('completed','voided'))
  )''',
  '''
  CREATE TABLE purchase_items (
    purchase_item_id INTEGER PRIMARY KEY AUTOINCREMENT,
    purchase_id      INTEGER NOT NULL REFERENCES purchases(purchase_id) ON DELETE CASCADE,
    product_id       INTEGER NOT NULL REFERENCES products(product_id),
    quantity         INTEGER NOT NULL CHECK (quantity > 0),
    unit_price       INTEGER NOT NULL CHECK (unit_price >= 0)
  )''',
  '''
  CREATE TABLE sales (
    sale_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    sale_date      TEXT NOT NULL,
    total_amount   INTEGER NOT NULL DEFAULT 0,
    payment_method TEXT NOT NULL DEFAULT 'Cash',
    status         TEXT NOT NULL DEFAULT 'completed' CHECK (status IN ('completed','voided'))
  )''',
  '''
  CREATE TABLE sale_items (
    sale_item_id INTEGER PRIMARY KEY AUTOINCREMENT,
    sale_id      INTEGER NOT NULL REFERENCES sales(sale_id) ON DELETE CASCADE,
    product_id   INTEGER NOT NULL REFERENCES products(product_id),
    quantity     INTEGER NOT NULL CHECK (quantity > 0),
    unit_price   INTEGER NOT NULL CHECK (unit_price >= 0),
    unit_cost    INTEGER NOT NULL CHECK (unit_cost >= 0)
  )''',
  // The ledger. qty_change is signed: + adds stock to `location`, - removes it.
  '''
  CREATE TABLE stock_ledger (
    ledger_id  INTEGER PRIMARY KEY AUTOINCREMENT,
    product_id INTEGER NOT NULL REFERENCES products(product_id),
    location   TEXT NOT NULL CHECK (location IN ('wh','sale')),
    qty_change INTEGER NOT NULL,
    event_type TEXT NOT NULL CHECK (event_type IN (
      'purchase','sale','transfer_in','transfer_out','foc_in','foc_out',
      'adjustment','count','count_adjust')),
    event_date TEXT NOT NULL,           -- 'YYYY-MM-DD HH:MM:SS'
    event_day  TEXT NOT NULL,           -- 'YYYY-MM-DD'
    ref_id     INTEGER,                 -- purchase_id / sale_id for those events
    group_id   INTEGER,                 -- links the two rows of one transfer
    reason     TEXT,                    -- adjustment kind: damaged, lost, found, correction, other
    note       TEXT,
    voided     INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now','localtime'))
  )''',
  'CREATE INDEX ix_ledger_stock ON stock_ledger(product_id, location, voided, event_day)',
  'CREATE INDEX ix_ledger_ref ON stock_ledger(event_type, ref_id)',
  '''
  CREATE TABLE daily_counts (
    daily_count_id     INTEGER PRIMARY KEY AUTOINCREMENT,
    product_id         INTEGER NOT NULL REFERENCES products(product_id),
    inventory_date     TEXT NOT NULL,
    location           TEXT NOT NULL CHECK (location IN ('wh','sale')),
    opening_quantity   INTEGER NOT NULL,
    calculated_closing INTEGER NOT NULL,
    physical_closing   INTEGER NOT NULL,
    difference         INTEGER NOT NULL,
    description        TEXT,
    UNIQUE (product_id, inventory_date, location)
  )''',
];

/// Kitchen module: items with a buying unit and a recipe / stock unit, purchases, one ledger.
const List<String> kitchenStatements = [
  '''
  CREATE TABLE k_items (
    item_id      INTEGER PRIMARY KEY AUTOINCREMENT,
    item_name    TEXT NOT NULL,
    kind         TEXT NOT NULL DEFAULT 'dry' CHECK (kind IN ('wet','dry')),
    buy_unit     TEXT NOT NULL,
    use_unit     TEXT NOT NULL,
    factor_milli INTEGER NOT NULL DEFAULT 1000 CHECK (factor_milli > 0), -- use units in 1 buy unit, x1000
    is_active    INTEGER NOT NULL DEFAULT 1,
    general      INTEGER NOT NULL DEFAULT 0, -- 1 = shared by all departments (can be moved to each of them)
    grp          TEXT                        -- group shown to the user: wet, dry, juice, vegetable
  )''',
  'CREATE UNIQUE INDEX uq_k_item_name ON k_items(item_name COLLATE NOCASE)',
  '''
  CREATE TABLE k_purchases (
    purchase_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    supplier_id   INTEGER REFERENCES suppliers(supplier_id),
    purchase_date TEXT NOT NULL,
    total_amount  INTEGER NOT NULL DEFAULT 0,
    description   TEXT,
    status        TEXT NOT NULL DEFAULT 'completed' CHECK (status IN ('completed','voided'))
  )''',
  '''
  CREATE TABLE k_purchase_items (
    purchase_item_id INTEGER PRIMARY KEY AUTOINCREMENT,
    purchase_id      INTEGER NOT NULL REFERENCES k_purchases(purchase_id) ON DELETE CASCADE,
    item_id          INTEGER NOT NULL REFERENCES k_items(item_id),
    buy_qty_milli    INTEGER NOT NULL CHECK (buy_qty_milli > 0),  -- in the buying unit
    unit_price       INTEGER NOT NULL CHECK (unit_price >= 0),     -- Ks per buying unit
    use_qty_milli    INTEGER NOT NULL CHECK (use_qty_milli > 0)    -- the same goods in the stock unit
  )''',
  // qty_milli is signed and always in the item's stock (recipe) unit.
  '''
  CREATE TABLE k_ledger (
    ledger_id  INTEGER PRIMARY KEY AUTOINCREMENT,
    item_id    INTEGER NOT NULL REFERENCES k_items(item_id),
    location   TEXT NOT NULL CHECK (location IN ('wh','kitchen','bbq','staff','juice','pounded')),
    qty_milli  INTEGER NOT NULL,
    event_type TEXT NOT NULL CHECK (event_type IN (
      'purchase','transfer_in','transfer_out','sale_use','employee_use',
      'adjustment','count','count_adjust')),
    event_date TEXT NOT NULL,
    event_day  TEXT NOT NULL,
    ref_id     INTEGER,
    group_id   INTEGER,
    reason     TEXT,
    note       TEXT,
    voided     INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now','localtime'))
  )''',
  'CREATE INDEX ix_k_ledger_stock ON k_ledger(item_id, location, voided, event_day)',
  'CREATE INDEX ix_k_ledger_ref ON k_ledger(event_type, ref_id)',
];

/// Version 4: kitchen menu, recipes and sales. A sale uses up the recipe's ingredients from the
/// section (Kitchen or BBQ) that sells the dish; those rows are 'sale_use' in k_ledger.
const List<String> kitchenSalesStatements = [
  '''
  CREATE TABLE k_menu (
    menu_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    menu_name TEXT NOT NULL,
    section   TEXT NOT NULL DEFAULT 'kitchen' CHECK (section IN ('kitchen','bbq','juice','pounded')),
    price     INTEGER NOT NULL DEFAULT 0 CHECK (price >= 0),
    packing_price INTEGER NOT NULL DEFAULT 0 CHECK (packing_price >= 0), -- service charge per dish when take away
    is_active INTEGER NOT NULL DEFAULT 1
  )''',
  'CREATE UNIQUE INDEX uq_k_menu_name ON k_menu(menu_name COLLATE NOCASE)',
  '''
  CREATE TABLE k_recipe (
    recipe_id INTEGER PRIMARY KEY AUTOINCREMENT,
    menu_id   INTEGER NOT NULL REFERENCES k_menu(menu_id) ON DELETE CASCADE,
    item_id   INTEGER NOT NULL REFERENCES k_items(item_id),
    qty_milli INTEGER NOT NULL CHECK (qty_milli > 0),  -- stock unit used by ONE serving
    UNIQUE (menu_id, item_id)
  )''',
  '''
  CREATE TABLE k_sales (
    sale_id      INTEGER PRIMARY KEY AUTOINCREMENT,
    sale_date    TEXT NOT NULL,
    total_amount INTEGER NOT NULL DEFAULT 0,   -- dishes + packing service charge
    order_type   TEXT NOT NULL DEFAULT 'eat',  -- 'eat' (eat in) or 'take' (take away)
    note         TEXT,
    status       TEXT NOT NULL DEFAULT 'completed' CHECK (status IN ('completed','voided'))
  )''',
  '''
  CREATE TABLE k_sale_items (
    sale_item_id INTEGER PRIMARY KEY AUTOINCREMENT,
    sale_id      INTEGER NOT NULL REFERENCES k_sales(sale_id) ON DELETE CASCADE,
    menu_id      INTEGER NOT NULL REFERENCES k_menu(menu_id),
    section      TEXT NOT NULL,
    qty          INTEGER NOT NULL CHECK (qty > 0),
    unit_price   INTEGER NOT NULL CHECK (unit_price >= 0),
    packing_price INTEGER NOT NULL DEFAULT 0 CHECK (packing_price >= 0)  -- per serving, 0 when eat in
  )''',
];

/// Version 5: kitchen staff. Employees, daily attendance, salary payments, and staff food.
/// Staff food from the main WH uses stock ('employee_use' rows in k_ledger); food bought outside
/// is only an expense and never touches stock.
const List<String> kitchenStaffStatements = [
  '''
  CREATE TABLE k_employees (
    employee_id    INTEGER PRIMARY KEY AUTOINCREMENT,
    emp_name       TEXT NOT NULL,
    position       TEXT,
    phone          TEXT,
    monthly_salary INTEGER NOT NULL DEFAULT 0 CHECK (monthly_salary >= 0),
    is_active      INTEGER NOT NULL DEFAULT 1
  )''',
  'CREATE UNIQUE INDEX uq_k_emp_name ON k_employees(emp_name COLLATE NOCASE)',
  '''
  CREATE TABLE k_attendance (
    attendance_id INTEGER PRIMARY KEY AUTOINCREMENT,
    employee_id   INTEGER NOT NULL REFERENCES k_employees(employee_id),
    att_day       TEXT NOT NULL,
    status        TEXT NOT NULL CHECK (status IN ('present','late','leave','absent')),
    UNIQUE (employee_id, att_day)
  )''',
  '''
  CREATE TABLE k_salaries (
    salary_id    INTEGER PRIMARY KEY AUTOINCREMENT,
    employee_id  INTEGER NOT NULL REFERENCES k_employees(employee_id),
    salary_month TEXT NOT NULL,           -- 'YYYY-MM'
    base_amount  INTEGER NOT NULL CHECK (base_amount >= 0),
    bonus        INTEGER NOT NULL DEFAULT 0 CHECK (bonus >= 0),
    deduction    INTEGER NOT NULL DEFAULT 0 CHECK (deduction >= 0),
    net_amount   INTEGER NOT NULL CHECK (net_amount >= 0),
    paid_date    TEXT NOT NULL,
    note         TEXT,
    status       TEXT NOT NULL DEFAULT 'completed' CHECK (status IN ('completed','voided'))
  )''',
  "CREATE UNIQUE INDEX uq_k_salary_month ON k_salaries(employee_id, salary_month) WHERE status = 'completed'",
  '''
  CREATE TABLE k_staff_food (
    food_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    food_date TEXT NOT NULL,
    source    TEXT NOT NULL CHECK (source IN ('wh','external')),
    amount    INTEGER NOT NULL DEFAULT 0 CHECK (amount >= 0),
    note      TEXT,
    status    TEXT NOT NULL DEFAULT 'completed' CHECK (status IN ('completed','voided'))
  )''',
  '''
  CREATE TABLE k_staff_food_items (
    food_item_id INTEGER PRIMARY KEY AUTOINCREMENT,
    food_id      INTEGER NOT NULL REFERENCES k_staff_food(food_id) ON DELETE CASCADE,
    item_id      INTEGER NOT NULL REFERENCES k_items(item_id),
    qty_milli    INTEGER NOT NULL CHECK (qty_milli > 0),  -- stock unit taken from the WH
    amount       INTEGER NOT NULL CHECK (amount >= 0)     -- Ks at the latest buying price
  )''',
];

const List<String> createStatements = [
  ..._barStatements,
  ...kitchenStatements,
  ...kitchenSalesStatements,
  ...kitchenStaffStatements,
];