-- Migration 024: Add AI Avatar Fields
-- 添加用户个性化 AI 头像字段

-- 添加 AI 头像字段
ALTER TABLE users 
ADD COLUMN ai_avatar_gemini VARCHAR(500) DEFAULT 'uploads/xid_teacher1.jpg',
ADD COLUMN ai_avatar_deepseek VARCHAR(500) DEFAULT 'uploads/xid_teacher2.jpg';

-- 添加注释
COMMENT ON COLUMN users.ai_avatar_gemini IS 'Gemini AI 头像路径，默认 uploads/xid_teacher1.jpg';
COMMENT ON COLUMN users.ai_avatar_deepseek IS 'DeepSeek AI 头像路径，默认 uploads/xid_teacher2.jpg';
