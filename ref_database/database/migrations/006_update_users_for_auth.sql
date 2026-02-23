-- 006_update_users_for_auth.sql
-- 用户认证系统第一步：更新用户表结构支持手机号/邮箱注册

-- 检查并添加缺失的字段（如果不存在）
DO $$
BEGIN
    -- 检查password_hash字段是否允许NULL（第三方登录用户可为空）
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' 
        AND column_name = 'password_hash' 
        AND is_nullable = 'NO'
    ) THEN
        ALTER TABLE users ALTER COLUMN password_hash DROP NOT NULL;
    END IF;

    -- 添加验证状态字段（如果不存在）
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' AND column_name = 'phone_verified'
    ) THEN
        ALTER TABLE users ADD COLUMN phone_verified BOOLEAN DEFAULT false;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' AND column_name = 'email_verified'
    ) THEN
        ALTER TABLE users ADD COLUMN email_verified BOOLEAN DEFAULT false;
    END IF;

    -- 添加用户状态字段（如果不存在）
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' AND column_name = 'is_active'
    ) THEN
        ALTER TABLE users ADD COLUMN is_active BOOLEAN DEFAULT true;
    END IF;

    -- 添加时间戳字段（如果不存在）
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' AND column_name = 'created_at'
    ) THEN
        ALTER TABLE users ADD COLUMN created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' AND column_name = 'updated_at'
    ) THEN
        ALTER TABLE users ADD COLUMN updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP;
    END IF;
END $$;

-- 确保约束条件正确
DO $$
BEGIN
    -- 删除旧的约束（如果存在）
    IF EXISTS (
        SELECT 1 FROM information_schema.table_constraints 
        WHERE table_name = 'users' AND constraint_name = 'check_contact'
    ) THEN
        ALTER TABLE users DROP CONSTRAINT check_contact;
    END IF;

    -- 删除可能存在的新约束名
    IF EXISTS (
        SELECT 1 FROM information_schema.table_constraints 
        WHERE table_name = 'users' AND constraint_name = 'chk_required_contact'
    ) THEN
        ALTER TABLE users DROP CONSTRAINT chk_required_contact;
    END IF;

    -- 添加新的约束：必须至少有一个联系方式
    ALTER TABLE users ADD CONSTRAINT chk_required_contact CHECK (
        phone IS NOT NULL OR email IS NOT NULL
    );
END $$;

-- 创建或更新索引
CREATE INDEX IF NOT EXISTS idx_users_phone ON users(phone) WHERE phone IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email) WHERE email IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_users_created_at ON users(created_at);
CREATE INDEX IF NOT EXISTS idx_users_is_active ON users(is_active);

-- 确保verification_codes表存在
CREATE TABLE IF NOT EXISTS verification_codes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    contact VARCHAR(255) NOT NULL,              -- 手机号或邮箱
    code VARCHAR(10) NOT NULL,                  -- 验证码
    type VARCHAR(20) NOT NULL,                  -- register/login/reset
    expires_at TIMESTAMP NOT NULL,              -- 过期时间
    used_at TIMESTAMP,                          -- 使用时间
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 为verification_codes表创建索引
CREATE INDEX IF NOT EXISTS idx_verification_codes_contact_type ON verification_codes(contact, type);
CREATE INDEX IF NOT EXISTS idx_verification_codes_expires_at ON verification_codes(expires_at);

-- 确保user_accounts表存在（用于后续的账户管理）
CREATE TABLE IF NOT EXISTS user_accounts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    session_count INTEGER DEFAULT 0,            -- 剩余会话次数
    membership_type VARCHAR(20) DEFAULT 'free', -- free/monthly/yearly
    membership_expires_at TIMESTAMP,            -- 会员到期时间
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id)
);

-- 插入或更新系统配置
INSERT INTO system_configs (config_key, config_value, description) VALUES
('verification_code_expire_minutes', '5', '验证码有效期（分钟）'),
('verification_code_daily_limit', '5', '每日验证码发送限制'),
('password_min_length', '6', '密码最小长度'),
('jwt_access_token_expire', '1h', 'JWT访问令牌过期时间'),
('jwt_refresh_token_expire', '7d', 'JWT刷新令牌过期时间')
ON CONFLICT (config_key) DO UPDATE SET 
    config_value = EXCLUDED.config_value,
    description = EXCLUDED.description,
    updated_at = CURRENT_TIMESTAMP;

-- 创建触发器自动更新updated_at字段
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- 为users表添加更新触发器
DROP TRIGGER IF EXISTS update_users_updated_at ON users;
CREATE TRIGGER update_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- 为user_accounts表添加更新触发器
DROP TRIGGER IF EXISTS update_user_accounts_updated_at ON user_accounts;
CREATE TRIGGER update_user_accounts_updated_at
    BEFORE UPDATE ON user_accounts
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();