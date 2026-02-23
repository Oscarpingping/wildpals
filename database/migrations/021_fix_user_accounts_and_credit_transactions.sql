-- 017_fix_user_accounts_and_credit_transactions.sql
-- 修正 user_accounts 和 credit_transactions 表的字段问题

-- 1. 修正 credit_transactions 表 - 添加 balance_before 字段
ALTER TABLE credit_transactions 
ADD COLUMN IF NOT EXISTS balance_before INTEGER NOT NULL DEFAULT 0;

-- 2. 修正 credit_transactions 表 - 重命名字段（如果存在错误命名）
-- 注意：如果字段名已经正确，这个操作会失败，但不影响其他操作
DO $$ 
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'credit_transactions' 
        AND column_name = 'credits_balance_after'
    ) THEN
        ALTER TABLE credit_transactions 
        RENAME COLUMN credits_balance_after TO balance_after;
    END IF;
END $$;

-- 3. 确保 balance_after 字段存在且为 NOT NULL
ALTER TABLE credit_transactions 
ALTER COLUMN balance_after SET NOT NULL;

-- 4. 移除 user_accounts 表中的冗余字段
-- 移除 referral_code（推荐码应该在 users 表中）
ALTER TABLE user_accounts 
DROP COLUMN IF EXISTS referral_code;

-- 移除 session_count（预留字段，不使用）
ALTER TABLE user_accounts 
DROP COLUMN IF EXISTS session_count;

-- 移除 credit_balance 和 credit_used（使用 balance 字段统一管理）
ALTER TABLE user_accounts 
DROP COLUMN IF EXISTS credit_balance;

ALTER TABLE user_accounts 
DROP COLUMN IF EXISTS credit_used;

-- 6. 移除 consumption_details 表的 CHECK 约束（改用定时清理任务）
DO $$ 
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.table_constraints 
        WHERE constraint_name = 'recent_consumption' 
        AND table_name = 'consumption_details'
    ) THEN
        ALTER TABLE consumption_details 
        DROP CONSTRAINT recent_consumption;
    END IF;
END $$;

-- 7. 添加索引以支持定时清理任务（简化版，不使用谓词）
CREATE INDEX IF NOT EXISTS idx_consumption_details_cleanup 
ON consumption_details(consumed_at);

-- 8. 更新系统配置
INSERT INTO system_configs (config_key, config_value, description) VALUES
('consumption_cleanup_enabled', 'true', '是否启用消费记录定时清理'),
('consumption_cleanup_schedule', '0 2 * * *', '消费记录清理计划（每天凌晨2点）'),
('consumption_retention_days', '90', '消费记录保留天数')
ON CONFLICT (config_key) DO UPDATE SET 
    config_value = EXCLUDED.config_value,
    description = EXCLUDED.description,
    updated_at = CURRENT_TIMESTAMP;

-- 迁移记录由系统自动管理，无需手动插入
