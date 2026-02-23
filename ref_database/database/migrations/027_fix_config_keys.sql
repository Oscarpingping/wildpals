-- 027_fix_config_keys.sql
-- 修正配置项键名，统一配置管理
-- 
-- 问题：
-- 1. migration 009 使用了 referral_reward_amount，但代码使用 referral_bonus_sessions
-- 2. 缺少 new_user_bonus_sessions 配置
-- 3. 缺少会员宽限期配置
--
-- 解决方案：
-- 1. 重命名冲突的配置键
-- 2. 添加缺失的配置项
-- 3. 确保所有配置值正确

BEGIN;

-- ============================================
-- 1. 处理冲突的配置项
-- ============================================

-- 检查是否存在 referral_reward_amount
DO $$
BEGIN
    -- 如果存在 referral_reward_amount，将其重命名为 referral_bonus_sessions
    IF EXISTS (SELECT 1 FROM system_configs WHERE config_key = 'referral_reward_amount') THEN
        -- 如果 referral_bonus_sessions 不存在，直接重命名
        IF NOT EXISTS (SELECT 1 FROM system_configs WHERE config_key = 'referral_bonus_sessions') THEN
            UPDATE system_configs 
            SET config_key = 'referral_bonus_sessions',
                config_value = '5',  -- 统一设置为 5
                description = '推荐好友奖励会话次数',
                updated_at = CURRENT_TIMESTAMP
            WHERE config_key = 'referral_reward_amount';
            
            RAISE NOTICE '✅ 已将 referral_reward_amount 重命名为 referral_bonus_sessions';
        ELSE
            -- 如果两者都存在，删除 referral_reward_amount，保留 referral_bonus_sessions
            DELETE FROM system_configs WHERE config_key = 'referral_reward_amount';
            
            -- 确保 referral_bonus_sessions 的值为 5
            UPDATE system_configs 
            SET config_value = '5',
                description = '推荐好友奖励会话次数',
                updated_at = CURRENT_TIMESTAMP
            WHERE config_key = 'referral_bonus_sessions';
            
            RAISE NOTICE '✅ 已删除重复的 referral_reward_amount，保留 referral_bonus_sessions = 5';
        END IF;
    END IF;
END $$;

-- ============================================
-- 2. 添加缺失的必需配置项
-- ============================================

-- 推荐好友奖励（如果不存在）
INSERT INTO system_configs (config_key, config_value, description) VALUES
('referral_bonus_sessions', '5', '推荐好友奖励会话次数')
ON CONFLICT (config_key) DO UPDATE SET
    config_value = '5',  -- 确保值为 5
    description = '推荐好友奖励会话次数',
    updated_at = CURRENT_TIMESTAMP;

-- 新用户注册奖励
INSERT INTO system_configs (config_key, config_value, description) VALUES
('new_user_bonus_sessions', '5', '新用户注册奖励会话次数')
ON CONFLICT (config_key) DO UPDATE SET
    description = '新用户注册奖励会话次数',
    updated_at = CURRENT_TIMESTAMP;

-- 月度会员宽限期
INSERT INTO system_configs (config_key, config_value, description) VALUES
('monthly_grace_period_days', '30', '月度会员过期后宽限期（天）')
ON CONFLICT (config_key) DO UPDATE SET
    description = '月度会员过期后宽限期（天）',
    updated_at = CURRENT_TIMESTAMP;

-- 年度会员宽限期
INSERT INTO system_configs (config_key, config_value, description) VALUES
('yearly_grace_period_days', '60', '年度会员过期后宽限期（天）')
ON CONFLICT (config_key) DO UPDATE SET
    description = '年度会员过期后宽限期（天）',
    updated_at = CURRENT_TIMESTAMP;

-- ============================================
-- 3. 确保基础配置项存在且描述正确
-- ============================================

-- 验证码过期时间
INSERT INTO system_configs (config_key, config_value, description) VALUES
('verification_code_expire_minutes', '5', '验证码有效期（分钟）')
ON CONFLICT (config_key) DO UPDATE SET
    description = '验证码有效期（分钟）',
    updated_at = CURRENT_TIMESTAMP;

-- 验证码每日限制
INSERT INTO system_configs (config_key, config_value, description) VALUES
('verification_code_daily_limit', '10', '每日验证码发送限制')
ON CONFLICT (config_key) DO UPDATE SET
    description = '每日验证码发送限制',
    updated_at = CURRENT_TIMESTAMP;

-- 图片最大大小
INSERT INTO system_configs (config_key, config_value, description) VALUES
('image_max_size_mb', '10', '图片最大大小（MB）')
ON CONFLICT (config_key) DO UPDATE SET
    description = '图片最大大小（MB）',
    updated_at = CURRENT_TIMESTAMP;

-- 图片文件保留天数
INSERT INTO system_configs (config_key, config_value, description) VALUES
('image_file_retention_days', '90', '图片文件保留天数')
ON CONFLICT (config_key) DO UPDATE SET
    description = '图片文件保留天数',
    updated_at = CURRENT_TIMESTAMP;

-- ============================================
-- 4. 验证结果
-- ============================================

DO $$
DECLARE
    config_count INTEGER;
BEGIN
    -- 统计必需配置项
    SELECT COUNT(*) INTO config_count
    FROM system_configs
    WHERE config_key IN (
        'referral_bonus_sessions',
        'new_user_bonus_sessions',
        'monthly_grace_period_days',
        'yearly_grace_period_days',
        'verification_code_expire_minutes',
        'verification_code_daily_limit',
        'image_max_size_mb',
        'image_file_retention_days'
    );
    
    RAISE NOTICE '✅ 配置修复完成！必需配置项数量: %', config_count;
    
    IF config_count < 8 THEN
        RAISE WARNING '⚠️  警告: 必需配置项数量不足 8 个，当前: %', config_count;
    END IF;
END $$;

COMMIT;

-- 显示修复后的配置
SELECT 
    config_key,
    config_value,
    description,
    updated_at
FROM system_configs
WHERE config_key IN (
    'referral_bonus_sessions',
    'new_user_bonus_sessions',
    'monthly_grace_period_days',
    'yearly_grace_period_days',
    'verification_code_expire_minutes',
    'verification_code_daily_limit',
    'image_max_size_mb',
    'image_file_retention_days'
)
ORDER BY config_key;
