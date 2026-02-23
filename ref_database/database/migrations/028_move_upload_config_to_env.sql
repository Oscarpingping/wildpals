-- 028_move_upload_config_to_env.sql
-- 配置管理优化：将技术配置移到环境变量，清理未使用配置

-- ============================================
-- 1. 删除技术配置项（移到环境变量）
-- ============================================
-- 理由：技术限制和安全策略应该在环境变量中配置，不应该通过数据库动态修改

DELETE FROM system_configs WHERE config_key IN (
  'image_max_size_mb',        -- 移到 ENV.UPLOAD_MAX_SIZE_MB
  'max_files_per_upload',     -- 移到 ENV.MAX_FILES_PER_UPLOAD
  'allowed_image_types'       -- 移到 ENV.ALLOWED_IMAGE_TYPES
);

-- ============================================
-- 2. 清理完全未使用的配置项
-- ============================================
-- 这些配置项在代码中完全没有使用，且不太可能在未来使用

DELETE FROM system_configs WHERE config_key IN (
  'free_daily_sessions',              -- 与 free_user_daily_limit 重复
  'session_timeout_minutes',          -- 与 session_timeout_hours 重复
  'max_message_per_topic',            -- 未实现此功能
  'daily_checkin_bonus_sessions',     -- 未实现签到功能
  'max_concurrent_sessions',          -- 未实现并发限制
  'session_auto_end_minutes',         -- 未实现自动结束
  'message_rate_limit_per_minute',    -- 未实现消息限流
  'image_upload_daily_limit',         -- 未实现上传限制
  'enable_content_moderation',        -- 未实现内容审核
  'auto_block_inappropriate_content', -- 未实现内容审核
  'content_moderation_threshold',     -- 未实现内容审核
  'database_connection_pool_size',    -- 连接池在代码中配置
  'redis_cache_ttl_seconds',          -- 未使用 Redis
  'enable_response_caching',          -- 未实现响应缓存
  'enable_performance_monitoring',    -- 未实现性能监控
  'log_level',                        -- 在环境变量中配置
  'enable_user_behavior_tracking',    -- 未实现行为跟踪
  'metrics_retention_days'            -- 未实现指标收集
);

-- ============================================
-- 3. 确保 referral_bonus_sessions 的值正确
-- ============================================
-- 统一设置为 10（标准奖励值）

UPDATE system_configs 
SET config_value = '10', 
    description = '推荐好友奖励会话次数',
    updated_at = CURRENT_TIMESTAMP
WHERE config_key = 'referral_bonus_sessions';

-- ============================================
-- 说明
-- ============================================
-- 
-- 配置分类策略：
-- 
-- 环境变量（ENV）- 技术配置：
--   - 文件大小限制、允许的文件类型、最大文件数
--   - 验证码间隔时间、过期时间
--   - 数据库连接、API密钥等
-- 
-- 数据库配置（DB）- 业务配置：
--   - 文件保留天数（运营策略，可能根据存储成本调整）
--   - 会员权益（每日限额）
--   - 奖励规则（推荐奖励、新用户奖励）
--   - 定价策略
-- 
-- 详见：packages/server/src/config/CONFIG_STRATEGY.md
