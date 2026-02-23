-- 管理员系统相关表结构
-- 添加用户角色和管理员功能支持

-- 为用户表添加角色字段
ALTER TABLE users ADD COLUMN IF NOT EXISTS role VARCHAR(20) DEFAULT 'user';
ALTER TABLE users ADD COLUMN IF NOT EXISTS permissions TEXT[];
ALTER TABLE users ADD COLUMN IF NOT EXISTS last_admin_login_at TIMESTAMP;

-- 创建角色索引
CREATE INDEX IF NOT EXISTS idx_users_role ON users(role);

-- 创建管理员操作日志表
CREATE TABLE IF NOT EXISTS admin_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    admin_id UUID REFERENCES users(id) ON DELETE SET NULL,
    action VARCHAR(100) NOT NULL,
    target_type VARCHAR(50), -- user/topic/message/system/config等
    target_id UUID,
    details JSONB,
    ip_address INET,
    user_agent TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 创建日志索引
CREATE INDEX IF NOT EXISTS idx_admin_logs_admin_id ON admin_logs(admin_id);
CREATE INDEX IF NOT EXISTS idx_admin_logs_created_at ON admin_logs(created_at);
CREATE INDEX IF NOT EXISTS idx_admin_logs_action ON admin_logs(action);
CREATE INDEX IF NOT EXISTS idx_admin_logs_target_type ON admin_logs(target_type);

-- 创建系统配置表
CREATE TABLE IF NOT EXISTS system_settings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    category VARCHAR(50) NOT NULL,
    key VARCHAR(100) NOT NULL,
    value JSONB NOT NULL,
    description TEXT,
    type VARCHAR(20) DEFAULT 'string', -- string/number/boolean/json/array
    updated_by UUID REFERENCES users(id) ON DELETE SET NULL,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(category, key)
);

-- 创建配置索引
CREATE INDEX IF NOT EXISTS idx_system_settings_category ON system_settings(category);
CREATE INDEX IF NOT EXISTS idx_system_settings_key ON system_settings(key);

-- 创建内容审核表
CREATE TABLE IF NOT EXISTS content_moderation (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    type VARCHAR(20) NOT NULL, -- message/image/topic
    content TEXT NOT NULL,
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    topic_id UUID REFERENCES topics(id) ON DELETE CASCADE,
    status VARCHAR(20) DEFAULT 'pending', -- pending/approved/rejected
    flag_reason TEXT,
    moderated_by UUID REFERENCES users(id) ON DELETE SET NULL,
    moderated_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 创建审核索引
CREATE INDEX IF NOT EXISTS idx_content_moderation_status ON content_moderation(status);
CREATE INDEX IF NOT EXISTS idx_content_moderation_type ON content_moderation(type);
CREATE INDEX IF NOT EXISTS idx_content_moderation_user_id ON content_moderation(user_id);
CREATE INDEX IF NOT EXISTS idx_content_moderation_created_at ON content_moderation(created_at);

-- 插入默认系统配置
INSERT INTO system_settings (category, key, value, description, type) VALUES
    ('ai', 'default_model', '"gemini"', '默认AI模型', 'string'),
    ('ai', 'max_tokens', '4000', '最大token数量', 'number'),
    ('ai', 'temperature', '0.7', 'AI温度参数', 'number'),
    ('system', 'max_upload_size', '10485760', '最大上传文件大小(字节)', 'number'),
    ('system', 'session_timeout', '3600', '会话超时时间(秒)', 'number'),
    ('notification', 'email_enabled', 'true', '是否启用邮件通知', 'boolean'),
    ('notification', 'sms_enabled', 'true', '是否启用短信通知', 'boolean'),
    ('rate_limit', 'requests_per_minute', '60', '每分钟请求限制', 'number'),
    ('rate_limit', 'requests_per_hour', '1000', '每小时请求限制', 'number')
ON CONFLICT (category, key) DO NOTHING;

-- 创建默认超级管理员账户（仅在没有管理员时创建）
DO $$
DECLARE
    temp_password TEXT;
    password_hash TEXT;
BEGIN
    -- 检查是否已有管理员账户
    IF NOT EXISTS (SELECT 1 FROM users WHERE role IN ('admin', 'super_admin')) THEN
        -- 生成随机临时密码
        temp_password := 'SuperAdmin' || floor(random() * 10000)::text || '!';
        
        -- 生成密码哈希 (对应密码 "SuperAdmin2024!")
        password_hash := '$2b$10$atTpmIT8YHDqzSq9x.VnXOCMt9GDU27knSD5miyWROJTAahgOYuAu';
        
        -- 创建超级管理员账户
        INSERT INTO users (
            email, 
            password_hash, 
            nickname, 
            role, 
            is_active, 
            email_verified,
            created_at
        ) VALUES (
            'l.tao0866@gmail.com',
            password_hash,
            '超级管理员',
            'super_admin',
            true,
            true,
            CURRENT_TIMESTAMP
        );
        
        RAISE NOTICE '========================================';
        RAISE NOTICE '已创建超级管理员账户';
        RAISE NOTICE '邮箱: l.tao0866@gmail.com';
        RAISE NOTICE '临时密码: SuperAdmin2024!';
        RAISE NOTICE '请立即登录并修改密码！';
        RAISE NOTICE '========================================';
    END IF;
END $$;

-- 添加约束检查
ALTER TABLE users ADD CONSTRAINT check_role 
    CHECK (role IN ('user', 'admin', 'super_admin'));

-- 更新现有用户的角色（如果为空）
UPDATE users SET role = 'user' WHERE role IS NULL;

-- 添加注释
COMMENT ON TABLE admin_logs IS '管理员操作日志表';
COMMENT ON TABLE system_settings IS '系统配置表';
COMMENT ON TABLE content_moderation IS '内容审核表';
COMMENT ON COLUMN users.role IS '用户角色: user/admin/super_admin';
COMMENT ON COLUMN users.permissions IS '额外权限列表';
COMMENT ON COLUMN users.last_admin_login_at IS '最后管理员登录时间';