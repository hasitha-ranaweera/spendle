-- =========================================
-- 1. Partial UNIQUE indexes (soft-delete aware)
-- =========================================

-- Active exchange rates per user + currency pair
CREATE UNIQUE INDEX IF NOT EXISTS exchange_rates_user_from_to_active_unique
ON finance.exchange_rates (profile_id, from_currency, to_currency)
WHERE deleted_at IS NULL;

-- Active accounts per user, account name, and type (case-insensitive)
CREATE UNIQUE INDEX IF NOT EXISTS accounts_user_name_type_active_unique
ON finance.accounts (profile_id, lower(account_name), type)
WHERE deleted_at IS NULL;

-- Active expense categories per user
CREATE UNIQUE INDEX IF NOT EXISTS expense_categories_user_name_active_unique
ON finance.expense_categories (profile_id, lower(name))
WHERE deleted_at IS NULL;

-- Active expense subcategories per category
CREATE UNIQUE INDEX IF NOT EXISTS expense_subcategories_category_name_active_unique
ON finance.expense_subcategories (category_id, lower(name))
WHERE deleted_at IS NULL;

-- Active income sources per user
CREATE UNIQUE INDEX IF NOT EXISTS income_sources_user_name_active_unique
ON finance.income_sources (profile_id, lower(name))
WHERE deleted_at IS NULL;

-- Active counterparties per user + name + type
CREATE UNIQUE INDEX IF NOT EXISTS counterparties_user_name_type_active_unique
ON finance.counterparties (profile_id, lower(name), type)
WHERE deleted_at IS NULL;

-- Active recurring transaction templates
CREATE UNIQUE INDEX IF NOT EXISTS transactions_recurring_template_active_unique
ON finance.transactions_recurring (transaction_template_id)
WHERE deleted_at IS NULL;

-- Active audit table registry entries
CREATE UNIQUE INDEX IF NOT EXISTS audit_table_registry_schema_name_active_unique
ON audit.audit_table_registry (table_schema, table_name)
WHERE deleted_at IS NULL;

-- Active API rate limits per user + endpoint
CREATE UNIQUE INDEX IF NOT EXISTS api_rate_limits_user_endpoint_active_unique
ON api.api_rate_limits (profile_id, endpoint)
WHERE deleted_at IS NULL;

-- Active investment accounts per account_no
CREATE UNIQUE INDEX IF NOT EXISTS investment_accounts_account_no_active_unique
ON finance.investment_accounts (account_no)
WHERE deleted_at IS NULL;

-- Active investment assets per type + symbol + exchange
CREATE UNIQUE INDEX IF NOT EXISTS investment_assets_type_symbol_exchange_active_unique
ON finance.investment_assets (asset_type, symbol, exchange)
WHERE deleted_at IS NULL;

-- Active investment holdings per account + asset
CREATE UNIQUE INDEX IF NOT EXISTS unique_investment_account_asset
ON finance.investment_holdings (account_id, asset_id)
WHERE deleted_at IS NULL;

-- =========================================
-- 2. Foreign key / per-user indexes (for RLS and joins)
-- =========================================

-- Accounts
CREATE INDEX IF NOT EXISTS idx_accounts_profile_id ON finance.accounts(profile_id);

-- Expense categories & subcategories
CREATE INDEX IF NOT EXISTS idx_expense_categories_profile_id ON finance.expense_categories(profile_id);
CREATE INDEX IF NOT EXISTS idx_expense_subcategories_category_id ON finance.expense_subcategories(category_id);

-- Income sources & counterparties
CREATE INDEX IF NOT EXISTS idx_income_sources_profile_id ON finance.income_sources(profile_id);
CREATE INDEX IF NOT EXISTS idx_counterparties_profile_id ON finance.counterparties(profile_id);

-- Transactions
CREATE INDEX IF NOT EXISTS idx_transactions_profile_id ON finance.transactions(profile_id);
CREATE INDEX IF NOT EXISTS idx_transactions_type ON finance.transactions(type);

-- Specialized Accounts (FKs)
CREATE INDEX IF NOT EXISTS idx_cash_accounts_account_id ON finance.cash_accounts(account_id);
CREATE INDEX IF NOT EXISTS idx_bank_accounts_account_id ON finance.bank_accounts(account_id);
CREATE INDEX IF NOT EXISTS idx_credit_card_accounts_account_id ON finance.credit_card_accounts(account_id);
CREATE INDEX IF NOT EXISTS idx_loan_accounts_account_id ON finance.loan_accounts(account_id);
CREATE INDEX IF NOT EXISTS idx_loan_accounts_counterparty_id ON finance.loan_accounts(counterparty_id);
CREATE INDEX IF NOT EXISTS idx_wallet_accounts_account_id ON finance.wallet_accounts(account_id);
CREATE INDEX IF NOT EXISTS idx_receivable_accounts_account_id ON finance.receivable_accounts(account_id);
CREATE INDEX IF NOT EXISTS idx_receivable_accounts_counterparty_id ON finance.receivable_accounts(counterparty_id);

-- Investment holdings
CREATE INDEX IF NOT EXISTS idx_investment_holdings_investment_account_id ON finance.investment_holdings(investment_account_id);
CREATE INDEX IF NOT EXISTS idx_investment_holdings_asset_id ON finance.investment_holdings(asset_id);

-- =========================================
-- 3. Soft-delete-aware partial indexes
-- =========================================

CREATE INDEX IF NOT EXISTS idx_accounts_active ON finance.accounts(profile_id, type) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_transactions_active ON finance.transactions(profile_id, created_at) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_counterparties_active ON finance.counterparties(profile_id, type) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_expense_categories_active ON finance.expense_categories(profile_id, name) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_expense_subcategories_active ON finance.expense_subcategories(category_id, name) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_income_sources_active ON finance.income_sources(profile_id, name) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_transactions_recurring_deleted_at ON finance.transactions_recurring(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_transactions_deleted_at ON finance.transactions(deleted_at);

-- Specialized accounts soft-delete indexes
CREATE INDEX IF NOT EXISTS idx_cash_accounts_deleted_at ON finance.cash_accounts(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_bank_accounts_deleted_at ON finance.bank_accounts(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_credit_card_accounts_deleted_at ON finance.credit_card_accounts(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_loan_accounts_deleted_at ON finance.loan_accounts(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_wallet_accounts_deleted_at ON finance.wallet_accounts(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_receivable_accounts_deleted_at ON finance.receivable_accounts(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_investment_holdings_deleted_at ON finance.investment_holdings(deleted_at) WHERE deleted_at IS NULL;

-- =========================================
-- 4. Transactions-specific indexes (for analytics & reports)
-- =========================================

CREATE INDEX IF NOT EXISTS idx_transactions_user_transaction_date 
    ON finance.transactions(profile_id, transaction_date DESC) WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_transactions_user_type_transaction_date
    ON finance.transactions(profile_id, type, transaction_date DESC) WHERE deleted_at IS NULL;

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_transactions_original_amount_range
    ON finance.transactions(profile_id, original_amount)
    WHERE deleted_at IS NULL;

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_transactions_converted_amount_range
    ON finance.transactions(profile_id, converted_amount)
    WHERE deleted_at IS NULL;

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_transactions_transaction_month
    ON finance.transactions(profile_id, transaction_month)
    WHERE deleted_at IS NULL;

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_transaction_details_jsonb
    ON finance.transactions USING gin(type_amount_jsonb)
    WHERE deleted_at IS NULL;

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_recent_transactions
    ON finance.transactions(profile_id, transaction_date DESC)
    WHERE deleted_at IS NULL
    AND is_recent = TRUE;

-- =========================================
-- 5. Transaction-type table indexes
-- =========================================

-- Income
CREATE INDEX IF NOT EXISTS idx_txi_txid ON finance.transactions_income(transaction_id);
CREATE INDEX IF NOT EXISTS idx_txi_account_id ON finance.transactions_income(account_id);
CREATE INDEX IF NOT EXISTS idx_txi_source_id ON finance.transactions_income(source_id);

-- Expense
CREATE INDEX IF NOT EXISTS idx_txe_txid ON finance.transactions_expense(transaction_id);
CREATE INDEX IF NOT EXISTS idx_txe_account_id ON finance.transactions_expense(account_id);
CREATE INDEX IF NOT EXISTS idx_txe_category_id ON finance.transactions_expense(category_id);

-- Investment
CREATE INDEX IF NOT EXISTS idx_txin_txid ON finance.transactions_investment(transaction_id);
CREATE INDEX IF NOT EXISTS idx_txin_funding_account_id ON finance.transactions_investment(funding_account_id);
CREATE INDEX IF NOT EXISTS idx_txin_investment_account_id ON finance.transactions_investment(investment_account_id);
CREATE INDEX IF NOT EXISTS idx_txin_asset_id ON finance.transactions_investment(asset_id);

-- Borrow
CREATE INDEX IF NOT EXISTS idx_txb_txid ON finance.transactions_borrow(transaction_id);
CREATE INDEX IF NOT EXISTS idx_txb_loan_account_id ON finance.transactions_borrow(loan_account_id);
CREATE INDEX IF NOT EXISTS idx_txb_disbursement_account_id ON finance.transactions_borrow(disbursement_account_id);

-- Lend
CREATE INDEX IF NOT EXISTS idx_txl_txid ON finance.transactions_lend(transaction_id);
CREATE INDEX IF NOT EXISTS idx_txl_funding_account_id ON finance.transactions_lend(funding_account_id);
CREATE INDEX IF NOT EXISTS idx_txl_receivable_account_id ON finance.transactions_lend(receivable_account_id);

-- Transfer
CREATE INDEX IF NOT EXISTS idx_txt_txid ON finance.transactions_transfer(transaction_id);
CREATE INDEX IF NOT EXISTS idx_txt_from_account ON finance.transactions_transfer(from_account);
CREATE INDEX IF NOT EXISTS idx_txt_to_account ON finance.transactions_transfer(to_account);

-- Adjustment
CREATE INDEX IF NOT EXISTS idx_txa_txid ON finance.transactions_adjustment(transaction_id);
CREATE INDEX IF NOT EXISTS idx_txa_account_id ON finance.transactions_adjustment(account_id);

-- =========================================
-- 6. Recurring transactions scheduler index
-- =========================================

CREATE INDEX IF NOT EXISTS idx_transactions_recurring_profile_next
ON finance.transactions_recurring(profile_id, next_occurrence)
WHERE deleted_at IS NULL;

-- =========================================
-- 7. Accounts analytics index
-- =========================================

CREATE INDEX IF NOT EXISTS idx_accounts_profile_type_balance
ON finance.accounts(profile_id, type)
WHERE deleted_at IS NULL;

-- =========================================
-- 8. Exchange rates latest lookup index
-- =========================================

CREATE INDEX IF NOT EXISTS idx_exchange_rates_from_to_created
ON finance.exchange_rates(from_currency, to_currency, created_at DESC)
WHERE deleted_at IS NULL;
