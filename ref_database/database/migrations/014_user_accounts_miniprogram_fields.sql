-- 011_user_accounts_miniprogram_fields.sql
-- 为user_accounts表添加微信小程序推荐系统相关字段

-- 添加推荐系统相关字段
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referral_code VARCHAR(20) UNIQUE;
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referred_by UUID REFERENCES users(id);
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referral_code_used VARCHAR(20);
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referral_count INTEGER DEFAULT 0;
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referral_credit_earned INTEGER DEFAULT 0;
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referral_qr_url VARCHAR(500);
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referral_scan_count INTEGER DEFAULT 0;
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS referred_at TIMESTAMP;

-- 添加会话管理字段（与设计文档保持一致）
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS credit_balance INTEGER DEFAULT 0;
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS credit_used INTEGER DEFAULT 0;

-- 数据迁移：将现有的session_count迁移到credit_balance
UPDATE user_accounts 
SET credit_balance = COALESCE(session_count, 0) 
WHERE credit_balance = 0 AND session_count IS NOT NULL;

-- 更新membership_type枚举值（添加recharge类型）
-- 注意：PostgreSQL需要先添加新值到枚举类型，但这里我们使用VARCHAR，所以直接更新约束
ALTER TABLE user_accounts DROP CONSTRAINT IF EXISTS user_accounts_membership_type_check;
ALTER TABLE user_accounts ADD CONSTRAINT user_accounts_membership_type_check 
    CHECK (membership_type IN ('free', 'recharge', 'monthly', 'yearly'));

-- 创建推荐系统相关索引
CREATE INDEX IF NOT EXISTS idx_user_accounts_referral_code ON user_accounts(referral_code);
CREATE INDEX IF NOT EXISTS idx_user_accounts_referred_by ON user_accounts(referred_by);
CREATE INDEX IF NOT EXISTS idx_user_accounts_referral_count ON user_accounts(referral_count);
CREATE INDEX IF NOT EXISTS idx_user_accounts_credit_balance ON user_accounts(credit_balance);

-- 添加注释
COMMENT ON COLUMN user_accounts.referral_code IS '用户的推荐码';
COMMENT ON COLUMN user_accounts.referred_by IS '推荐人的用户ID';
COMMENT ON COLUMN user_accounts.referral_code_used IS '注册时使用的推荐码';
COMMENT ON COLUMN user_accounts.referral_count IS '成功推荐的人数';
COMMENT ON COLUMN user_accounts.referral_credit_earned IS '通过推荐获得的总奖励会话次数';
COMMENT ON COLUMN user_accounts.referral_qr_url IS '推荐二维码URL';
COMMENT ON COLUMN user_accounts.referral_scan_count IS '二维码被扫描次数';
COMMENT ON COLUMN user_accounts.referred_at IS '被推荐的时间';
COMMENT ON COLUMN user_accounts.credit_balance IS '剩余会话次数';
COMMENT ON COLUMN user_accounts.credit_used IS '已使用会话次数';

-- 创建推荐码生成函数
CREATE OR REPLACE FUNCTION generate_referral_code()
RETURNS VARCHAR(20) AS $$
DECLARE
    code VARCHAR(20);
    exists_count INTEGER;
BEGIN
    LOOP
        -- 生成8位随机推荐码（大写字母和数字）
        code := UPPER(
            SUBSTRING(MD5(RANDOM()::TEXT || CLOCK_TIMESTAMP()::TEXT) FROM 1 FOR 8)
        );
        
        -- 检查是否已存在
        SELECT COUNT(*) INTO exists_count 
        FROM user_accounts 
        WHERE referral_code = code;
        
        -- 如果不存在，返回这个码
        IF exists_count = 0 THEN
            RETURN code;
        END IF;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION generate_referral_code() IS '生成唯一的推荐码';

-- 为现有用户生成推荐码（如果还没有的话）
UPDATE user_accounts 
SET referral_code = generate_referral_code()
WHERE referral_code IS NULL;

-- 添加触发器：为新用户自动生成推荐码
CREATE OR REPLACE FUNCTION auto_generate_referral_code()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.referral_code IS NULL THEN
        NEW.referral_code := generate_referral_code();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_auto_generate_referral_code
    BEFORE INSERT ON user_accounts
    FOR EACH ROW
    EXECUTE FUNCTION auto_generate_referral_code();

-- 更新系统配置（如果还没有的话）
INSERT INTO system_configs (config_key, config_value, description) VALUES
('referral_reward_credits', '10', '推荐奖励会话次数'),
('referral_code_length', '8', '推荐码长度'),
('max_referral_qr_scans', '1000', '推荐二维码最大扫描次数')
ON CONFLICT (config_key) DO NOTHING;