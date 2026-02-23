-- 为微信扫码登录添加缺失的字段
ALTER TABLE wechat_login_sessions 
ADD COLUMN IF NOT EXISTS qr_code_url TEXT,
ADD COLUMN IF NOT EXISTS confirmed_at TIMESTAMP;

-- 更新状态字段的约束，添加新的状态值
ALTER TABLE wechat_login_sessions 
DROP CONSTRAINT IF EXISTS wechat_login_sessions_status_check;

ALTER TABLE wechat_login_sessions 
ADD CONSTRAINT wechat_login_sessions_status_check 
CHECK (status IN ('pending', 'confirmed', 'expired', 'cancelled'));