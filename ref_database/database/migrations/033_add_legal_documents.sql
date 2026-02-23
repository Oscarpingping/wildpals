-- 033_add_legal_documents.sql
-- 添加法律文档表和用户协议接受记录

-- 创建法律文档表
CREATE TABLE IF NOT EXISTS legal_documents (
  id SERIAL PRIMARY KEY,
  type VARCHAR(20) NOT NULL CHECK (type IN ('terms', 'privacy')),
  version VARCHAR(20) NOT NULL,
  content TEXT NOT NULL,
  effective_date TIMESTAMP NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT unique_type_version UNIQUE (type, version)
);

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_legal_type_effective ON legal_documents(type, effective_date);

-- 添加表注释
COMMENT ON TABLE legal_documents IS '法律文档表';
COMMENT ON COLUMN legal_documents.type IS '文档类型：terms=用户服务协议, privacy=隐私政策';
COMMENT ON COLUMN legal_documents.version IS '版本号，如 1.0.0';
COMMENT ON COLUMN legal_documents.content IS 'Markdown格式的文档内容';
COMMENT ON COLUMN legal_documents.effective_date IS '生效日期';

-- 在users表添加协议接受记录字段
DO $$ 
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='users' AND column_name='accepted_terms_version') THEN
    ALTER TABLE users ADD COLUMN accepted_terms_version VARCHAR(20) DEFAULT NULL;
  END IF;
  
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='users' AND column_name='accepted_terms_at') THEN
    ALTER TABLE users ADD COLUMN accepted_terms_at TIMESTAMP DEFAULT NULL;
  END IF;
  
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='users' AND column_name='accepted_privacy_version') THEN
    ALTER TABLE users ADD COLUMN accepted_privacy_version VARCHAR(20) DEFAULT NULL;
  END IF;
  
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='users' AND column_name='accepted_privacy_at') THEN
    ALTER TABLE users ADD COLUMN accepted_privacy_at TIMESTAMP DEFAULT NULL;
  END IF;
END $$;

-- 添加列注释
COMMENT ON COLUMN users.accepted_terms_version IS '已接受的服务协议版本';
COMMENT ON COLUMN users.accepted_terms_at IS '接受服务协议的时间';
COMMENT ON COLUMN users.accepted_privacy_version IS '已接受的隐私政策版本';
COMMENT ON COLUMN users.accepted_privacy_at IS '接受隐私政策的时间';

-- 添加索引以便快速查询未接受最新协议的用户
CREATE INDEX IF NOT EXISTS idx_users_accepted_terms ON users(accepted_terms_version);
CREATE INDEX IF NOT EXISTS idx_users_accepted_privacy ON users(accepted_privacy_version);
