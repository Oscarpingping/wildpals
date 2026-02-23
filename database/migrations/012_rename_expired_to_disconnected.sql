-- Migration: 009_rename_expired_to_disconnected
-- Description: 将话题状态从 expired 重命名为 disconnected，更符合用户理解
-- Created: 2025-10-22

BEGIN;

-- 将所有 expired 状态的话题改为 disconnected
UPDATE topics SET status = 'disconnected' WHERE status = 'expired';

-- 注意：我们不需要修改数据库约束，因为当前没有显式的 CHECK 约束
-- 应用层会处理新的状态值

COMMIT;