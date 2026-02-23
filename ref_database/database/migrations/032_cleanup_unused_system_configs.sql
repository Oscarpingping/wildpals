-- Migration: 035_cleanup_unused_system_configs
-- Description: 清理未使用的系统配置参数
-- Created: 2025-12-29

BEGIN;

-- 删除未使用的文件上传配置
DELETE FROM system_configs WHERE config_key IN (
  'max_files_per_upload',
  'allowed_image_types'
);

-- 删除未使用的推荐奖励配置
DELETE FROM system_configs WHERE config_key IN (
  'referral_min_activity_days',
  'initial_bonus_credits',
  'referral_reward_amount'
);

-- 删除未使用的AI模型配置
DELETE FROM system_configs WHERE config_key IN (
  'ai_model_default',
  'max_messages_per_topic',
  'gemini_max_tokens',
  'gemini_temperature',
  'deepseek_max_tokens',
  'deepseek_temperature'
);

-- 删除未使用的其他配置（来自002_product_configs.sql）
DELETE FROM system_configs WHERE config_key IN (
  'free_user_daily_limit',
  'monthly_member_daily_limit',
  'yearly_member_daily_limit',
  'payment_order_expire_minutes',
  'default_ai_model',
  'enable_model_selection',
  'ai_response_timeout_seconds',
  'max_login_attempts',
  'account_lockout_minutes',
  'password_min_length',
  'session_timeout_hours',
  'image_compression_quality',
  'user_data_retention_days',
  'chat_history_retention_days'
);

-- 删除未使用的会话配置
DELETE FROM system_configs WHERE config_key IN (
  'free_daily_sessions',
  'session_timeout_minutes',
  'max_message_per_topic',
  'verification_code_expire_minutes',
  'verification_code_daily_limit'
);

COMMIT;