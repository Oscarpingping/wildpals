-- Seed: 002_product_configs
-- Description: 插入产品配置和定价数据（仅保留实际使用的配置）
-- Created: 2024-01-01

BEGIN;

-- 删除旧的产品配置
DELETE FROM system_configs WHERE config_key LIKE 'payment_%';

-- 插入实际使用的产品套餐配置（JSON格式）
INSERT INTO system_configs (config_key, config_value, description) VALUES
-- 学习币充值套餐
('payment_credit_package_10', '{"name":"套餐1","price":5,"credits":10,"description":"10学习币","type":"credit"}', '10学习币充值套餐'),
('payment_credit_package_30', '{"name":"套餐2","price":10,"credits":30,"description":"30学习币","type":"credit"}', '30学习币充值套餐'),
('payment_credit_package_100', '{"name":"套餐3","price":30,"credits":100,"description":"100学习币","type":"credit"}', '100学习币充值套餐'),

-- 会员订阅套餐
('payment_membership_monthly', '{"name":"月度会员","price":50,"description":"无限制学习","type":"monthly","duration":1}', '月度会员订阅'),
('payment_membership_yearly', '{"name":"年度会员","price":500,"description":"无限制学习","type":"yearly","duration":1}', '年度会员订阅'),

-- 实际使用的奖励配置
('new_user_bonus_sessions', '5', '新用户注册赠送会话次数'),
('referral_bonus_sessions', '10', '推荐好友奖励会话次数')

ON CONFLICT (config_key) DO UPDATE SET
    config_value = EXCLUDED.config_value,
    description = EXCLUDED.description,
    updated_at = CURRENT_TIMESTAMP;

COMMIT;
