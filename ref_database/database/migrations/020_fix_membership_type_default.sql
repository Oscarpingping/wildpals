-- 020_fix_membership_type_default.sql
-- 修复 user_accounts 表的 membership_type 默认值问题
-- 
-- 问题说明：
-- 016_credit_system 迁移将 membership_type 的约束改为 ('creditPay', 'monthly', 'yearly')
-- 但是表的默认值仍然是 'free'，导致新用户注册时违反 CHECK 约束
--
-- 修复方案：
-- 将 membership_type 的默认值从 'free' 改为 'creditPay'

BEGIN;

-- 记录操作日志
DO $$
BEGIN
    RAISE NOTICE '开始修复 user_accounts.membership_type 默认值...';
END $$;

-- 1. 修改 membership_type 列的默认值
ALTER TABLE user_accounts 
ALTER COLUMN membership_type SET DEFAULT 'creditPay';

-- 2. 验证修改是否成功
DO $$
DECLARE
    default_value TEXT;
BEGIN
    -- 查询列的默认值
    SELECT column_default INTO default_value
    FROM information_schema.columns
    WHERE table_name = 'user_accounts'
    AND column_name = 'membership_type';
    
    RAISE NOTICE '========================================';
    RAISE NOTICE '修复完成统计：';
    RAISE NOTICE '  user_accounts.membership_type 默认值: %', default_value;
    RAISE NOTICE '========================================';
    
    -- 验证默认值是否正确
    IF default_value NOT LIKE '%creditPay%' THEN
        RAISE WARNING 'membership_type 默认值可能未正确设置: %', default_value;
    ELSE
        RAISE NOTICE '✓ membership_type 默认值已正确设置为 creditPay';
    END IF;
END $$;

-- 3. 验证 CHECK 约束
DO $$
DECLARE
    constraint_def TEXT;
BEGIN
    -- 查询 CHECK 约束定义
    SELECT pg_get_constraintdef(oid) INTO constraint_def
    FROM pg_constraint
    WHERE conname = 'user_accounts_membership_type_check'
    AND conrelid = 'user_accounts'::regclass;
    
    RAISE NOTICE 'CHECK 约束定义: %', constraint_def;
    
    -- 验证约束是否包含 creditPay
    IF constraint_def NOT LIKE '%creditPay%' THEN
        RAISE EXCEPTION 'CHECK 约束未包含 creditPay，请先运行 016_credit_system 迁移';
    END IF;
END $$;

COMMIT;

-- 迁移说明：
-- 此迁移脚本修复了 user_accounts 表的 membership_type 默认值问题
-- 确保新用户注册时使用正确的默认值 'creditPay'
-- 
-- 影响范围：
-- - user_accounts 表的 membership_type 列默认值
-- - 不影响现有数据
-- - 修复新用户注册失败的问题
--
-- 依赖：
-- - 需要先运行 016_credit_system 迁移
--
-- 回滚方案（如需要）：
-- ALTER TABLE user_accounts ALTER COLUMN membership_type SET DEFAULT 'free';
