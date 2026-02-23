-- 009_wechat_miniprogram_support.sql
-- 微信小程序支持相关数据表

-- 创建支付订单表
CREATE TABLE IF NOT EXISTS payment_orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    
    order_type VARCHAR(20) NOT NULL,       -- 'recharge', 'subscription'
    status VARCHAR(20) DEFAULT 'pending',  -- 'pending', 'completed', 'failed', 'cancelled', 'refunded'
    total_fee INTEGER NOT NULL,            -- 订单金额，单位：分
    
    -- 充值类型
    credits_amount INTEGER,                -- 购买的会话次数
    
    -- 订阅类型  
    subscription_type VARCHAR(20),         -- 'monthly', 'yearly'
    subscription_starts_at TIMESTAMP,
    subscription_expires_at TIMESTAMP,
    
    -- 微信支付官方字段
    appid VARCHAR(32),                     -- 小程序ID
    mch_id VARCHAR(32),                    -- 商户号
    out_trade_no VARCHAR(32) UNIQUE,       -- 商户订单号
    transaction_id VARCHAR(32),            -- 微信支付订单号
    prepay_id VARCHAR(64),                 -- 预支付交易会话标识
    trade_type VARCHAR(16) DEFAULT 'JSAPI', -- 交易类型
    openid VARCHAR(128),                   -- 用户openid
    
    -- 订单描述信息
    body VARCHAR(128),                     -- 商品描述
    detail TEXT,                          -- 商品详情
    attach VARCHAR(127),                  -- 附加数据
    
    -- 时间字段
    time_start VARCHAR(14),               -- 交易起始时间 yyyyMMddHHmmss
    time_expire VARCHAR(14),              -- 交易结束时间 yyyyMMddHHmmss
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    paid_at TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_payment_orders_user_id ON payment_orders(user_id);
CREATE INDEX IF NOT EXISTS idx_payment_orders_out_trade_no ON payment_orders(out_trade_no);
CREATE INDEX IF NOT EXISTS idx_payment_orders_status ON payment_orders(status);
CREATE INDEX IF NOT EXISTS idx_payment_orders_created_at ON payment_orders(created_at);
CREATE INDEX IF NOT EXISTS idx_payment_orders_transaction_id ON payment_orders(transaction_id);

-- 确保推荐记录表存在（如果之前的迁移没有创建）
CREATE TABLE IF NOT EXISTS referral_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    referrer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    referred_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    referral_code VARCHAR(20) NOT NULL,
    reward_amount INTEGER NOT NULL DEFAULT 0,
    status VARCHAR(20) DEFAULT 'pending' CHECK (status IN ('pending', 'completed', 'cancelled')),
    completed_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(referred_id) -- 每个用户只能被推荐一次
);

-- 创建推荐记录表索引
CREATE INDEX IF NOT EXISTS idx_referral_records_referrer_id ON referral_records(referrer_id);
CREATE INDEX IF NOT EXISTS idx_referral_records_referred_id ON referral_records(referred_id);
CREATE INDEX IF NOT EXISTS idx_referral_records_status ON referral_records(status);
CREATE INDEX IF NOT EXISTS idx_referral_records_created_at ON referral_records(created_at);

-- 创建Credit变动记录表
CREATE TABLE IF NOT EXISTS credit_transactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    
    type VARCHAR(20) NOT NULL,           -- 'recharge', 'referral_reward'
    credits_change INTEGER NOT NULL,     -- Credit变化量（只记录增加）
    credits_balance_after INTEGER,       -- 变动后余额
    
    payment_order_id UUID REFERENCES payment_orders(id),
    referral_user_id UUID REFERENCES users(id),
    
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 创建消费明细表
CREATE TABLE IF NOT EXISTS consumption_details (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    topic_id UUID REFERENCES topics(id),
    
    credits_consumed INTEGER DEFAULT 1,
    consumed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- 只保留最近3个月的记录
    CONSTRAINT recent_consumption CHECK (consumed_at > CURRENT_TIMESTAMP - INTERVAL '3 months')
);

-- 创建credit_transactions表索引
CREATE INDEX IF NOT EXISTS idx_credit_transactions_user_id ON credit_transactions(user_id);
CREATE INDEX IF NOT EXISTS idx_credit_transactions_type ON credit_transactions(type);
CREATE INDEX IF NOT EXISTS idx_credit_transactions_created_at ON credit_transactions(created_at);
CREATE INDEX IF NOT EXISTS idx_credit_transactions_payment_order_id ON credit_transactions(payment_order_id);

-- 创建consumption_details表索引
CREATE INDEX IF NOT EXISTS idx_consumption_details_user_id ON consumption_details(user_id);
CREATE INDEX IF NOT EXISTS idx_consumption_details_consumed_at ON consumption_details(consumed_at);
CREATE INDEX IF NOT EXISTS idx_consumption_details_topic_id ON consumption_details(topic_id);

-- 确保user_accounts表有所有必要字段
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS credit_balance INTEGER DEFAULT 0;
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS credit_used INTEGER DEFAULT 0;
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS membership_type VARCHAR(20) DEFAULT 'free';
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS membership_expires_at TIMESTAMP;
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referral_code VARCHAR(20) UNIQUE;
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referred_by UUID REFERENCES users(id);
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referral_code_used VARCHAR(20);
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referral_count INTEGER DEFAULT 0;
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referral_credit_earned INTEGER DEFAULT 0;
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referral_qr_url VARCHAR(500);
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referral_scan_count INTEGER DEFAULT 0;
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referred_at TIMESTAMP;

-- 更新系统配置
INSERT INTO system_configs (config_key, config_value, description) VALUES
('referral_bonus_sessions', '5', '推荐好友奖励会话次数'),
('new_user_bonus_sessions', '5', '新用户注册奖励会话次数'),
('wechat_pay_enabled', 'true', '是否启用微信支付'),
('credit_prices', '{"10": 100, "50": 500, "100": 900, "500": 4500}', '会话次数价格配置（会话次数: 价格分）'),
('membership_prices', '{"monthly": 1990, "yearly": 19900}', '会员价格配置（单位：分）'),
('wechat_miniprogram_appid', '', '微信小程序AppID'),
('wechat_mch_id', '', '微信支付商户号'),
('consumption_retention_months', '3', '消费记录保留月数')
ON CONFLICT (config_key) DO UPDATE SET 
    config_value = EXCLUDED.config_value,
    description = EXCLUDED.description,
    updated_at = CURRENT_TIMESTAMP;

-- 迁移记录由系统自动管理，无需手动插入