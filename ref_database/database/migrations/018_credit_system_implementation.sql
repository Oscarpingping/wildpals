-- 018_credit_system_implementation.sql
-- 实现学习币系统的数据库变更

-- 1. 更新user_accounts表的membership_type枚举
ALTER TABLE user_accounts 
DROP CONSTRAINT IF EXISTS user_accounts_membership_type_check;

ALTER TABLE user_accounts 
ADD CONSTRAINT user_accounts_membership_type_check 
CHECK (membership_type IN ('creditPay', 'monthly', 'yearly'));

-- 2. 更新现有的free类型为creditPay
UPDATE user_accounts 
SET membership_type = 'creditPay' 
WHERE membership_type = 'free';

-- 3. 添加新的系统配置项（宽限期配置）
-- 注意：new_user_bonus_sessions 和 referral_bonus_sessions 已在之前的迁移中创建
INSERT INTO system_configs (config_key, config_value, description, updated_at) 
VALUES 
  ('monthly_grace_period_days', '30', '月度订阅宽限期天数', NOW()),
  ('yearly_grace_period_days', '60', '年度订阅宽限期天数', NOW())
ON CONFLICT (config_key) DO UPDATE SET
  config_value = EXCLUDED.config_value,
  description = EXCLUDED.description,
  updated_at = NOW();

-- 4. 创建学习币交易记录表
CREATE TABLE IF NOT EXISTS credit_transactions (
  id SERIAL PRIMARY KEY,
  user_id VARCHAR(50) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type VARCHAR(20) NOT NULL CHECK (type IN ('initial_bonus', 'referral_reward', 'admin_grant', 'recharge', 'refund')),
  credits_change INTEGER NOT NULL,
  balance_before INTEGER NOT NULL,
  balance_after INTEGER NOT NULL,
  referral_user_id VARCHAR(50) REFERENCES users(id) ON DELETE SET NULL,
  admin_user_id VARCHAR(50) REFERENCES users(id) ON DELETE SET NULL,
  payment_order_id VARCHAR(100),
  description TEXT,
  metadata JSONB,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_credit_transactions_user_id ON credit_transactions(user_id);
CREATE INDEX IF NOT EXISTS idx_credit_transactions_type ON credit_transactions(type);
CREATE INDEX IF NOT EXISTS idx_credit_transactions_created_at ON credit_transactions(created_at);

-- 5. 创建消费明细表（如果不存在）
CREATE TABLE IF NOT EXISTS consumption_details (
  id SERIAL PRIMARY KEY,
  user_id VARCHAR(50) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  topic_id VARCHAR(50) REFERENCES topics(id) ON DELETE SET NULL,
  credits_consumed INTEGER NOT NULL DEFAULT 1,
  balance_before INTEGER NOT NULL,
  balance_after INTEGER NOT NULL,
  consumed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_consumption_details_user_id ON consumption_details(user_id);
CREATE INDEX IF NOT EXISTS idx_consumption_details_topic_id ON consumption_details(topic_id);
CREATE INDEX IF NOT EXISTS idx_consumption_details_consumed_at ON consumption_details(consumed_at);

-- 6. 为现有用户初始化学习币余额（如果balance为0）
UPDATE user_accounts 
SET balance = (
  SELECT COALESCE(CAST(config_value AS INTEGER), 5) 
  FROM system_configs 
  WHERE config_key = 'new_user_bonus_sessions'
)
WHERE balance = 0 AND membership_type = 'creditPay';

-- 7. 为现有用户创建初始学习币交易记录
INSERT INTO credit_transactions (user_id, type, credits_change, balance_before, balance_after, description)
SELECT 
  ua.user_id,
  'initial_bonus',
  ua.balance,
  0,
  ua.balance,
  '系统初始化学习币'
FROM user_accounts ua
WHERE ua.membership_type = 'creditPay' 
  AND ua.balance > 0
  AND NOT EXISTS (
    SELECT 1 FROM credit_transactions ct 
    WHERE ct.user_id = ua.user_id AND ct.type = 'initial_bonus'
  );

-- 8. 添加触发器自动更新updated_at
CREATE OR REPLACE FUNCTION update_credit_transactions_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = CURRENT_TIMESTAMP;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_update_credit_transactions_updated_at ON credit_transactions;
CREATE TRIGGER trigger_update_credit_transactions_updated_at
  BEFORE UPDATE ON credit_transactions
  FOR EACH ROW
  EXECUTE FUNCTION update_credit_transactions_updated_at();
