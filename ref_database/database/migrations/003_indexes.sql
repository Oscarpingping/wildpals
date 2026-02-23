-- Migration: 003_indexes
-- Description: 创建数据库索引以提高查询性能
-- Created: 2024-01-01

BEGIN;

-- 用户表索引
CREATE INDEX IF NOT EXISTS idx_users_phone ON users(phone);
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_created_at ON users(created_at);

-- 图片分析表索引
CREATE INDEX IF NOT EXISTS idx_image_analyses_user_id ON image_analyses(user_id);
CREATE INDEX IF NOT EXISTS idx_image_analyses_category ON image_analyses(category);
CREATE INDEX IF NOT EXISTS idx_image_analyses_created_at ON image_analyses(created_at);

-- 话题表索引
CREATE INDEX IF NOT EXISTS idx_topics_user_id ON topics(user_id);
CREATE INDEX IF NOT EXISTS idx_topics_type_status ON topics(topic_type, status);
CREATE INDEX IF NOT EXISTS idx_topics_category ON topics(category);
CREATE INDEX IF NOT EXISTS idx_topics_created_at ON topics(created_at);
CREATE INDEX IF NOT EXISTS idx_topics_last_activity ON topics(last_activity);

-- 消息表索引
CREATE INDEX IF NOT EXISTS idx_topic_messages_topic_id ON topic_messages(topic_id);
CREATE INDEX IF NOT EXISTS idx_topic_messages_order ON topic_messages(topic_id, message_order);
CREATE INDEX IF NOT EXISTS idx_topic_messages_created_at ON topic_messages(created_at);

-- 能力评估表索引
CREATE INDEX IF NOT EXISTS idx_user_abilities_user_subject ON user_abilities(user_id, subject);
CREATE INDEX IF NOT EXISTS idx_knowledge_points_subject ON knowledge_points(subject);

-- 支付相关表索引
CREATE INDEX IF NOT EXISTS idx_payment_orders_user_id ON payment_orders(user_id);
CREATE INDEX IF NOT EXISTS idx_payment_orders_status ON payment_orders(status);
CREATE INDEX IF NOT EXISTS idx_payment_orders_created_at ON payment_orders(created_at);

CREATE INDEX IF NOT EXISTS idx_transaction_logs_user_id ON transaction_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_transaction_logs_created_at ON transaction_logs(created_at);

COMMIT;