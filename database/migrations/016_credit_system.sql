-- Migration: 016_credit_system
-- Description: 实现学习币系统，修改会员类型，添加消费记录表
-- Created: 2025-11-07

BEGIN;

-- 1. 修改user_accounts表的membership_type枚举值
-- 将'free'改为'creditPay'
ALTER TABLE user_accounts 
  DROP CONSTRAINT IF EXISTS user_accounts_membership_type_check;

ALTER TABLE user_accounts
  ADD CONSTRAINT user_accounts_membership_type_check 
  CHECK (membership_type IN ('creditPay', 'monthly', 'yearly'));

-- 更新现有的'free'用户为'creditPay'
UPDATE user_accounts 
SET membership_type = 'creditPay' 
WHERE membership_type = 'free';

-- 2. 修改balance字段注释，明确为学习币数量
COMMENT ON COLUMN user_accounts.balance IS '学习币余额（整数，每个学习币可创建一个话题）';

-- 3. 创建credit_transactions表（学习币授予记录）
CREATE TABLE IF NOT EXISTS credit_transactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- 交易类型
    type VARCHAR(20) NOT NULL CHECK (type IN ('initial_bonus', 'referral_reward', 'admin_grant', 'recharge', 'refund')),
    
    -- 学习币变化
    credits_change INTEGER NOT NULL, -- 正数表示增加，负数表示扣除
    balance_before INTEGER NOT NULL, -- 变动前余额
    balance_after INTEGER NOT NULL,  -- 变动后余额
    
    -- 关联信息
    payment_order_id UUID REFERENCES payment_orders(id),
    referral_user_id UUID REFERENCES users(id), -- 推荐关系中的另一方用户
    admin_user_id UUID REFERENCES users(id),    -- 管理员授予时的管理员ID
    
    -- 描述信息
    description TEXT,
    metadata JSONB, -- 额外的元数据
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 索引
CREATE INDEX idx_credit_transactions_user_id ON credit_transactions(user_id);
CREATE INDEX idx_credit_transactions_type ON credit_transactions(type);
CREATE INDEX idx_credit_transactions_created_at ON credit_transactions(created_at);
CREATE INDEX idx_credit_transactions_referral_user ON credit_transactions(referral_user_id);

-- 4. 创建consumption_details表（消费明细记录）
CREATE TABLE IF NOT EXISTS consumption_details (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    topic_id UUID REFERENCES topics(id) ON DELETE SET NULL,
    
    -- 消费信息
    credits_consumed INTEGER DEFAULT 1,
    balance_before INTEGER NOT NULL,
    balance_after INTEGER NOT NULL,
    
    -- 消费时间
    consumed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- 只保留最近3个月的记录
    CONSTRAINT recent_consumption CHECK (consumed_at > CURRENT_TIMESTAMP - INTERVAL '3 months')
);

-- 索引
CREATE INDEX idx_consumption_details_user_id ON consumption_details(user_id);
CREATE INDEX idx_consumption_details_consumed_at ON consumption_details(consumed_at);
CREATE INDEX idx_consumption_details_topic_id ON consumption_details(topic_id);

-- 5. 添加宽限期配置到system_configs
INSERT INTO system_configs (config_key, config_value, description) VALUES
('monthly_grace_period_days', '30', '月度订阅到期后的宽限期（天）'),
('yearly_grace_period_days', '60', '年度订阅到期后的宽限期（天）'),
('credit_cost_per_topic', '1', '创建一个话题消耗的学习币数量')
ON CONFLICT (config_key) DO UPDATE SET
    config_value = EXCLUDED.config_value,
    description = EXCLUDED.description,
    updated_at = CURRENT_TIMESTAMP;

-- 6. 为现有用户初始化学习币余额
-- 给所有creditPay类型且balance为0的用户赠送初始学习币
UPDATE user_accounts 
SET balance = (
    SELECT CAST(config_value AS INTEGER) 
    FROM system_configs 
    WHERE config_key = 'new_user_bonus_sessions'
)
WHERE membership_type = 'creditPay' 
  AND balance = 0;

COMMIT;
