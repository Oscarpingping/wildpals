-- 022_update_user_accounts_balance_and_referral.sql
-- 更新 user_accounts 表的余额字段和推荐统计字段

-- 1. 移除 frozen_balance 字段（如果存在）
ALTER TABLE user_accounts 
DROP COLUMN IF EXISTS frozen_balance;

-- 2. 确保 balance 字段为 INTEGER 类型，默认值为 0
-- 如果字段已存在但类型不对，需要先转换
DO $$ 
BEGIN
    -- 检查 balance 字段的类型
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'user_accounts' 
        AND column_name = 'balance'
        AND data_type != 'integer'
    ) THEN
        -- 转换为 INTEGER 类型
        ALTER TABLE user_accounts 
        ALTER COLUMN balance TYPE INTEGER USING COALESCE(balance::INTEGER, 0);
    END IF;
    
    -- 确保有默认值
    ALTER TABLE user_accounts 
    ALTER COLUMN balance SET DEFAULT 0;
    
    -- 确保 NOT NULL
    ALTER TABLE user_accounts 
    ALTER COLUMN balance SET NOT NULL;
END $$;

-- 3. 确保 awarded_balance 字段存在且为 INTEGER 类型
DO $$ 
BEGIN
    -- 如果字段不存在，添加它
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'user_accounts' 
        AND column_name = 'awarded_balance'
    ) THEN
        ALTER TABLE user_accounts 
        ADD COLUMN awarded_balance INTEGER DEFAULT 0;
    END IF;
    
    -- 如果字段存在但类型不对，转换类型
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'user_accounts' 
        AND column_name = 'awarded_balance'
        AND data_type != 'integer'
    ) THEN
        ALTER TABLE user_accounts 
        ALTER COLUMN awarded_balance TYPE INTEGER USING COALESCE(awarded_balance::INTEGER, 0);
    END IF;
    
    -- 确保有默认值
    ALTER TABLE user_accounts 
    ALTER COLUMN awarded_balance SET DEFAULT 0;
END $$;

-- 4. 添加推荐统计字段（如果不存在）
ALTER TABLE user_accounts 
ADD COLUMN IF NOT EXISTS referral_count INTEGER DEFAULT 0;

ALTER TABLE user_accounts 
ADD COLUMN IF NOT EXISTS referral_credit_earned INTEGER DEFAULT 0;

-- 5. 添加字段注释
COMMENT ON COLUMN user_accounts.balance IS '账户余额（学习币），统一管理所有学习币';
COMMENT ON COLUMN user_accounts.awarded_balance IS '奖励余额，包含注册奖励、推荐奖励等各种奖励的累计';
COMMENT ON COLUMN user_accounts.referral_count IS '成功推荐的人数';
COMMENT ON COLUMN user_accounts.referral_credit_earned IS '通过推荐获得的总奖励学习币';

-- 6. 更新现有数据：将 awarded_balance 初始化为 0
UPDATE user_accounts 
SET awarded_balance = 0 
WHERE awarded_balance IS NULL;

-- 7. 更新现有数据：将 referral_count 和 referral_credit_earned 初始化为 0
UPDATE user_accounts 
SET referral_count = 0 
WHERE referral_count IS NULL;

UPDATE user_accounts 
SET referral_credit_earned = 0 
WHERE referral_credit_earned IS NULL;

-- 8. 从 credit_transactions 统计推荐数据并更新到 user_accounts
-- 更新 referral_count（推荐人数）
UPDATE user_accounts ua
SET referral_count = COALESCE(stats.referral_count, 0)
FROM (
    SELECT 
        user_id,
        COUNT(DISTINCT referral_user_id) as referral_count
    FROM credit_transactions 
    WHERE type = 'referral_reward' AND referral_user_id IS NOT NULL
    GROUP BY user_id
) stats
WHERE ua.user_id = stats.user_id;

-- 更新 referral_credit_earned（推荐获得的奖励）
UPDATE user_accounts ua
SET referral_credit_earned = COALESCE(stats.total_earned, 0)
FROM (
    SELECT 
        user_id,
        SUM(credits_change) as total_earned
    FROM credit_transactions 
    WHERE type = 'referral_reward'
    GROUP BY user_id
) stats
WHERE ua.user_id = stats.user_id;

-- 9. 添加索引以优化查询
CREATE INDEX IF NOT EXISTS idx_user_accounts_referral_count 
ON user_accounts(referral_count);

CREATE INDEX IF NOT EXISTS idx_user_accounts_referral_credit_earned 
ON user_accounts(referral_credit_earned);
