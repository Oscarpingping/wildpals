-- Migration: 029_add_payment_product_configs
-- Description: 添加支付产品配置到system_configs表
-- Created: 2024-12-26

BEGIN;

-- 添加支付产品配置（使用ON CONFLICT DO UPDATE确保可以重复执行）
INSERT INTO system_configs (config_key, config_value, description) VALUES
-- 支付产品配置
('payment_credit_package_small', '{"credits": 10, "price": 5, "bonus": 0, "name": "基础套餐", "description": "10学习币"}', '学习币充值套餐 - 基础'),
('payment_credit_package_medium', '{"credits": 30, "price": 10, "bonus": 0, "name": "超值套餐", "description": "30学习币"}', '学习币充值套餐 - 超值'),
('payment_credit_package_large', '{"credits": 100, "price": 30, "bonus": 0, "name": "豪华套餐", "description": "100学习币"}', '学习币充值套餐 - 豪华'),
('payment_membership_monthly', '{"price": 50, "duration": 1, "type": "monthly", "name": "月度会员", "description": "无限制使用1个月"}', '月度会员套餐'),
('payment_membership_yearly', '{"price": 500, "duration": 12, "type": "yearly", "name": "年度会员", "description": "无限制使用12个月，相当于8.3折"}', '年度会员套餐'),

-- 推荐奖励配置
('referral_reward_amount', '10', '推荐奖励学习币数量'),
('referral_min_activity_days', '3', '推荐奖励最小活跃天数'),
('initial_bonus_credits', '5', '新用户注册奖励学习币'),

-- AI模型配置
('ai_model_default', 'gemini', '默认AI模型'),
('max_messages_per_topic', '100', '每个话题最大消息数'),
('session_timeout_minutes', '30', '会话超时时间（分钟）'),
('gemini_max_tokens', '2000', 'Gemini模型最大输出token数'),
('gemini_temperature', '0.3', 'Gemini模型温度参数'),
('deepseek_max_tokens', '2000', 'DeepSeek模型最大输出token数'),
('deepseek_temperature', '0.7', 'DeepSeek模型温度参数')

ON CONFLICT (config_key) DO UPDATE SET
  config_value = EXCLUDED.config_value,
  description = EXCLUDED.description;

COMMIT;