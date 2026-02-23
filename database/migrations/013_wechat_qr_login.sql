-- 微信扫码登录功能数据表
-- Migration: 013_wechat_qr_login.sql
-- Description: 添加微信扫码登录会话管理表

-- 创建微信登录会话表
CREATE TABLE IF NOT EXISTS wechat_login_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id VARCHAR(32) UNIQUE NOT NULL,
    status VARCHAR(20) DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'expired')),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    access_token TEXT,
    refresh_token TEXT,
    expires_at TIMESTAMP DEFAULT (NOW() + INTERVAL '5 minutes'),
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- 创建索引优化查询性能
CREATE INDEX IF NOT EXISTS idx_wechat_login_sessions_session_id ON wechat_login_sessions(session_id);
CREATE INDEX IF NOT EXISTS idx_wechat_login_sessions_status ON wechat_login_sessions(status);
CREATE INDEX IF NOT EXISTS idx_wechat_login_sessions_expires_at ON wechat_login_sessions(expires_at);
CREATE INDEX IF NOT EXISTS idx_wechat_login_sessions_user_id ON wechat_login_sessions(user_id);

-- 添加更新时间触发器
CREATE OR REPLACE FUNCTION update_wechat_login_sessions_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_wechat_login_sessions_updated_at
    BEFORE UPDATE ON wechat_login_sessions
    FOR EACH ROW
    EXECUTE FUNCTION update_wechat_login_sessions_updated_at();

-- 添加注释
COMMENT ON TABLE wechat_login_sessions IS '微信扫码登录会话表';
COMMENT ON COLUMN wechat_login_sessions.id IS '主键ID';
COMMENT ON COLUMN wechat_login_sessions.session_id IS '会话ID，用于二维码和轮询';
COMMENT ON COLUMN wechat_login_sessions.status IS '会话状态：pending-等待确认，confirmed-已确认，expired-已过期';
COMMENT ON COLUMN wechat_login_sessions.user_id IS '关联的用户ID';
COMMENT ON COLUMN wechat_login_sessions.access_token IS '访问令牌';
COMMENT ON COLUMN wechat_login_sessions.refresh_token IS '刷新令牌';
COMMENT ON COLUMN wechat_login_sessions.expires_at IS '会话过期时间';
COMMENT ON COLUMN wechat_login_sessions.created_at IS '创建时间';
COMMENT ON COLUMN wechat_login_sessions.updated_at IS '更新时间';

-- 创建清理过期会话的函数
CREATE OR REPLACE FUNCTION cleanup_expired_wechat_login_sessions()
RETURNS INTEGER AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    DELETE FROM wechat_login_sessions 
    WHERE expires_at < NOW() - INTERVAL '1 hour';
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    
    RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION cleanup_expired_wechat_login_sessions() IS '清理过期的微信登录会话';

-- 插入系统配置
INSERT INTO system_configs (config_key, config_value, description)
VALUES 
    ('wechat_qr_login_enabled', 'true', '是否启用微信扫码登录功能'),
    ('wechat_qr_login_expire_minutes', '5', '微信扫码登录会话过期时间（分钟）'),
    ('wechat_qr_login_cleanup_interval', '60', '清理过期会话的间隔时间（分钟）')
ON CONFLICT (config_key) DO NOTHING;

-- 迁移记录由系统自动管理，无需手动插入