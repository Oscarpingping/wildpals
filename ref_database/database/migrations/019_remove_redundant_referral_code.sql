-- 019_remove_redundant_referral_code.sql
-- 移除 user_accounts 表中冗余的 referral_code 字段
-- 
-- 问题说明：
-- referral_code 字段被错误地同时添加到了 users 和 user_accounts 两个表
-- 只有 users 表的字段被正确维护和使用
-- user_accounts 表的 referral_code 字段是冗余的，从未被使用
--
-- 修复方案：
-- 1. 删除 user_accounts 表中的 referral_code 字段
-- 2. 删除相关的 UNIQUE 约束和索引
-- 3. 保留 users 表的 referral_code 字段（这是正确的位置）

BEGIN;

-- 1. 删除触发器（如果存在）
DROP TRIGGER IF EXISTS trigger_auto_generate_referral_code ON user_accounts;

-- 2. 删除触发器函数（如果存在）
DROP FUNCTION IF EXISTS auto_generate_referral_code() CASCADE;

-- 3. 删除推荐码生成函数（如果存在）
DROP FUNCTION IF EXISTS generate_referral_code() CASCADE;

-- 4. 删除 user_accounts 表中 referral_code 字段的索引
DROP INDEX IF EXISTS idx_user_accounts_referral_code;

-- 5. 删除 user_accounts 表中 referral_code 字段的 UNIQUE 约束（如果存在）
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.table_constraints 
        WHERE constraint_name LIKE '%user_accounts_referral_code%' 
        AND table_name = 'user_accounts'
    ) THEN
        EXECUTE 'ALTER TABLE user_accounts DROP CONSTRAINT IF EXISTS user_accounts_referral_code_key CASCADE';
    END IF;
END $$;

-- 6. 删除 user_accounts 表中的 referral_code 字段
ALTER TABLE user_accounts DROP COLUMN IF EXISTS referral_code CASCADE;

-- 7. 验证 users 表的 referral_code 字段仍然存在
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' 
        AND column_name = 'referral_code'
    ) THEN
        RAISE EXCEPTION 'users 表中的 referral_code 字段不存在！这是一个严重错误。';
    END IF;
END $$;

-- 8. 确保 users 表的 referral_code 有正确的索引
CREATE INDEX IF NOT EXISTS idx_users_referral_code 
ON users(referral_code) 
WHERE referral_code IS NOT NULL;

COMMIT;

-- 迁移说明：
-- 此迁移脚本安全地移除了 user_accounts 表中冗余的 referral_code 字段
-- 所有推荐相关的业务逻辑应该继续使用 users.referral_code
-- 
-- 影响范围：
-- - user_accounts 表结构变更（删除 referral_code 列）
-- - 不影响任何现有数据
-- - 不影响任何业务逻辑（因为该字段从未被使用）
--
-- 回滚方案（如需要）：
-- ALTER TABLE user_accounts ADD COLUMN referral_code VARCHAR(20) UNIQUE;
