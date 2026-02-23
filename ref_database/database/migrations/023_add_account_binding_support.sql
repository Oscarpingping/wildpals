-- 023_add_account_binding_support.sql
-- 添加账号关联功能支持

-- 添加 session_type 字段区分扫码登录和账号关联
ALTER TABLE wechat_login_sessions 
ADD COLUMN IF NOT EXISTS session_type VARCHAR(20) DEFAULT 'qr_login' 
CHECK (session_type IN ('qr_login', 'account_binding'));

-- 添加索引提升查询性能
CREATE INDEX IF NOT EXISTS idx_wechat_login_sessions_type 
ON wechat_login_sessions(session_type);

CREATE INDEX IF NOT EXISTS idx_wechat_login_sessions_user_id 
ON wechat_login_sessions(user_id) WHERE user_id IS NOT NULL;

-- 添加注释
COMMENT ON COLUMN wechat_login_sessions.session_type IS '会话类型：qr_login=扫码登录，account_binding=账号关联';
