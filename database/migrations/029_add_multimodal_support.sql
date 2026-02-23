-- 029_add_multimodal_support.sql
-- 添加多模态对话支持

-- 扩展topic_messages表，添加多模态支持字段
ALTER TABLE topic_messages 
ADD COLUMN IF NOT EXISTS message_type VARCHAR(20) DEFAULT 'text',
ADD COLUMN IF NOT EXISTS attachments JSONB,
ADD COLUMN IF NOT EXISTS attachment_count INTEGER DEFAULT 0;

-- 创建chat_images表存储对话中的图片
CREATE TABLE IF NOT EXISTS chat_images (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  message_id UUID REFERENCES topic_messages(id) ON DELETE CASCADE,
  topic_id UUID REFERENCES topics(id) ON DELETE CASCADE,
  filename VARCHAR(255) NOT NULL,
  original_filename VARCHAR(255),
  file_path TEXT NOT NULL,
  file_size INTEGER NOT NULL,
  mime_type VARCHAR(100) NOT NULL,
  width INTEGER,
  height INTEGER,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 创建索引优化查询性能
CREATE INDEX IF NOT EXISTS idx_chat_images_user_id ON chat_images(user_id);
CREATE INDEX IF NOT EXISTS idx_chat_images_message_id ON chat_images(message_id);
CREATE INDEX IF NOT EXISTS idx_chat_images_topic_id ON chat_images(topic_id);
CREATE INDEX IF NOT EXISTS idx_chat_images_created_at ON chat_images(created_at);

-- 为attachments字段创建GIN索引，优化JSONB查询
CREATE INDEX IF NOT EXISTS idx_topic_messages_attachments ON topic_messages USING GIN (attachments);

-- 添加注释
COMMENT ON COLUMN topic_messages.message_type IS '消息类型: text, image, multimodal';
COMMENT ON COLUMN topic_messages.attachments IS '附件信息JSON: {images: [{id, url, filename, size, mimeType}]}';
COMMENT ON COLUMN topic_messages.attachment_count IS '附件数量';
COMMENT ON TABLE chat_images IS '对话中的图片文件记录';
