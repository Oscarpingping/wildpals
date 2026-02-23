-- 修复session_id字段长度限制，UUID需要36个字符
ALTER TABLE wechat_login_sessions 
ALTER COLUMN session_id TYPE VARCHAR(64);