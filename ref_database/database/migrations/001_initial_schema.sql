-- Migration: 001_initial_schema
-- Description: 创建初始数据库结构
-- Created: 2024-01-01

BEGIN;

-- 启用UUID扩展
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 用户基础信息表
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    phone VARCHAR(20) UNIQUE,
    email VARCHAR(255) UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    nickname VARCHAR(50),
    avatar_url VARCHAR(500),
    grade VARCHAR(20),
    bio TEXT,
    is_active BOOLEAN DEFAULT true,
    email_verified BOOLEAN DEFAULT false,
    phone_verified BOOLEAN DEFAULT false,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT check_contact CHECK (phone IS NOT NULL OR email IS NOT NULL)
);

-- 用户会话统计表
CREATE TABLE IF NOT EXISTS user_stats (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    total_sessions INTEGER DEFAULT 0,
    total_study_time INTEGER DEFAULT 0,
    total_messages INTEGER DEFAULT 0,
    math_sessions INTEGER DEFAULT 0,
    physics_sessions INTEGER DEFAULT 0,
    chemistry_sessions INTEGER DEFAULT 0,
    average_rating DECIMAL(2,1) DEFAULT 0.0,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id)
);

-- 验证码表
CREATE TABLE IF NOT EXISTS verification_codes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    contact VARCHAR(255) NOT NULL,
    code VARCHAR(10) NOT NULL,
    type VARCHAR(20) NOT NULL,
    expires_at TIMESTAMP NOT NULL,
    used_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 图片分析表
CREATE TABLE IF NOT EXISTS image_analyses (
    id UUID PRIMARY KEY,
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    file_path VARCHAR(500) NOT NULL,
    filename VARCHAR(255) NOT NULL,
    mime_type VARCHAR(100) NOT NULL,
    file_size INTEGER,
    title VARCHAR(100) NOT NULL,
    description TEXT NOT NULL,
    category VARCHAR(20) NOT NULL,
    reasoning TEXT,
    supported BOOLEAN NOT NULL DEFAULT false,
    difficulty JSONB,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 统一话题表
CREATE TABLE IF NOT EXISTS topics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    image_analysis_id UUID REFERENCES image_analyses(id) ON DELETE CASCADE,
    topic_type VARCHAR(20) NOT NULL,
    title VARCHAR(100) NOT NULL,
    initial_question TEXT,
    category VARCHAR(20) NOT NULL,
    model_type VARCHAR(20),
    status VARCHAR(20) DEFAULT 'pending',
    conversation_summary TEXT,
    last_ai_response TEXT,
    user_rating INTEGER CHECK (user_rating >= 1 AND user_rating <= 5),
    user_feedback TEXT,
    total_messages INTEGER DEFAULT 0,
    session_duration INTEGER DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP,
    last_activity TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT check_topic_data CHECK (
        (topic_type = 'image' AND image_analysis_id IS NOT NULL) OR
        (topic_type = 'text' AND (status = 'pending' OR initial_question IS NOT NULL))
    )
);

-- 话题消息表
CREATE TABLE IF NOT EXISTS topic_messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    topic_id UUID REFERENCES topics(id) ON DELETE CASCADE,
    role VARCHAR(20) NOT NULL,
    content TEXT NOT NULL,
    message_order INTEGER NOT NULL,
    token_count INTEGER,
    model_used VARCHAR(20),
    response_time_ms INTEGER,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMIT;