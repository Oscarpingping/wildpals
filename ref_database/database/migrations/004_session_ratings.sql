-- Migration: 004_session_ratings
-- Description: 创建会话评价和反馈表
-- Created: 2024-01-01

BEGIN;

-- 会话评价表
CREATE TABLE IF NOT EXISTS session_ratings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    topic_id UUID NOT NULL,
    user_id UUID,
    
    -- 评价内容
    overall_rating INTEGER NOT NULL CHECK (overall_rating >= 1 AND overall_rating <= 5),
    ai_helpfulness INTEGER CHECK (ai_helpfulness >= 1 AND ai_helpfulness <= 5),
    explanation_clarity INTEGER CHECK (explanation_clarity >= 1 AND explanation_clarity <= 5),
    response_speed INTEGER CHECK (response_speed >= 1 AND response_speed <= 5),
    problem_solving INTEGER CHECK (problem_solving >= 1 AND problem_solving <= 5),
    
    -- 文字反馈
    feedback_text TEXT,
    suggestions TEXT,
    
    -- 标签评价
    helpful_tags TEXT[],
    improvement_tags TEXT[],
    
    -- 元数据
    rating_source VARCHAR(20) DEFAULT 'manual', -- manual/auto/system
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (topic_id) REFERENCES topics(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
);

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_session_ratings_topic_id ON session_ratings(topic_id);
CREATE INDEX IF NOT EXISTS idx_session_ratings_user_id ON session_ratings(user_id);
CREATE INDEX IF NOT EXISTS idx_session_ratings_overall_rating ON session_ratings(overall_rating);
CREATE INDEX IF NOT EXISTS idx_session_ratings_created_at ON session_ratings(created_at);

COMMIT;