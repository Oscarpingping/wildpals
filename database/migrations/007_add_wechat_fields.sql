-- 007_add_wechat_fields.sql
-- 添加微信小程序支持相关字段

-- 添加微信相关字段到users表（使用简单的ALTER TABLE语句）
-- 注意：如果字段已存在，这些语句会失败，但这是预期的行为

-- 添加微信OpenID字段
ALTER TABLE users ADD COLUMN IF NOT EXISTS wechat_openid VARCHAR(100) UNIQUE;

-- 添加微信UnionID字段
ALTER TABLE users ADD COLUMN IF NOT EXISTS wechat_unionid VARCHAR(100);

-- 添加微信会话密钥字段
ALTER TABLE users ADD COLUMN IF NOT EXISTS wechat_session_key VARCHAR(255);

-- 添加性别字段（0=未知, 1=男, 2=女）
ALTER TABLE users ADD COLUMN IF NOT EXISTS gender INTEGER;

-- 添加国家字段
ALTER TABLE users ADD COLUMN IF NOT EXISTS country VARCHAR(50);

-- 添加省份字段
ALTER TABLE users ADD COLUMN IF NOT EXISTS province VARCHAR(50);

-- 添加城市字段
ALTER TABLE users ADD COLUMN IF NOT EXISTS city VARCHAR(50);

-- 添加语言字段
ALTER TABLE users ADD COLUMN IF NOT EXISTS language VARCHAR(10) DEFAULT 'zh_CN';

-- 添加推荐码字段
ALTER TABLE users ADD COLUMN IF NOT EXISTS referral_code VARCHAR(20) UNIQUE;

-- 添加推荐人字段
ALTER TABLE users ADD COLUMN IF NOT EXISTS referred_by UUID REFERENCES users(id);

-- 添加最后登录时间字段
ALTER TABLE users ADD COLUMN IF NOT EXISTS last_login_at TIMESTAMP;

-- 更新约束条件，支持微信登录
-- 删除旧的联系方式约束（如果存在）
ALTER TABLE users DROP CONSTRAINT IF EXISTS chk_required_contact;

-- 添加新的约束：必须至少有一个联系方式或微信OpenID
ALTER TABLE users ADD CONSTRAINT chk_required_contact_or_wechat CHECK (
    phone IS NOT NULL OR email IS NOT NULL OR wechat_openid IS NOT NULL
);

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_users_wechat_openid ON users(wechat_openid) WHERE wechat_openid IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_users_wechat_unionid ON users(wechat_unionid) WHERE wechat_unionid IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_users_referral_code ON users(referral_code) WHERE referral_code IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_users_referred_by ON users(referred_by) WHERE referred_by IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_users_last_login_at ON users(last_login_at);

-- 更新user_accounts表，修改balance字段类型和添加awarded_balance
-- 修改balance字段类型为整数（如果需要）
ALTER TABLE user_accounts ALTER COLUMN balance TYPE INTEGER USING balance::integer;

-- 添加awarded_balance字段（如果不存在）
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS awarded_balance INTEGER DEFAULT 0;

-- 创建推荐记录表（如果不存在）
CREATE TABLE IF NOT EXISTS referral_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    referrer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    referred_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    referral_code VARCHAR(20) NOT NULL,
    reward_amount INTEGER NOT NULL DEFAULT 0, -- 奖励的credit数量
    status VARCHAR(20) DEFAULT 'pending', -- pending/completed/cancelled
    completed_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(referred_id) -- 每个用户只能被推荐一次
);

-- 为推荐记录表创建索引
CREATE INDEX IF NOT EXISTS idx_referral_records_referrer_id ON referral_records(referrer_id);
CREATE INDEX IF NOT EXISTS idx_referral_records_referred_id ON referral_records(referred_id);
CREATE INDEX IF NOT EXISTS idx_referral_records_status ON referral_records(status);
CREATE INDEX IF NOT EXISTS idx_referral_records_created_at ON referral_records(created_at);

-- 插入或更新系统配置
INSERT INTO system_configs (config_key, config_value, description) VALUES
('wechat_app_id', '', '微信小程序AppID'),
('wechat_app_secret', '', '微信小程序AppSecret'),
('referral_reward_amount', '10', '推荐奖励credit数量'),
('referral_code_length', '8', '推荐码长度')
ON CONFLICT (config_key) DO UPDATE SET 
    config_value = EXCLUDED.config_value,
    description = EXCLUDED.description,
    updated_at = CURRENT_TIMESTAMP;