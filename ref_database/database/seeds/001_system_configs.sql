-- Seed: 001_system_configs
-- Description: 插入系统配置数据（仅保留实际使用的配置）
-- Created: 2024-01-01

BEGIN;

-- 插入实际使用的系统配置
INSERT INTO system_configs (config_key, config_value, description) VALUES
-- 文件上传配置（实际使用的）
('image_max_size_mb', '10', '图片最大大小（MB）'),
('image_file_retention_days', '90', '图片文件保留天数'),

-- 会员配置（实际使用的）
('monthly_grace_period_days', '3', '月度会员过期后宽限期（天）'),
('yearly_grace_period_days', '15', '年度会员过期后宽限期（天）')

ON CONFLICT (config_key) DO NOTHING;

COMMIT;