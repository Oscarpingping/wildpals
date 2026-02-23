-- Migration: 008_add_user_verification_columns
-- Description: 添加用户验证状态列
-- Created: 2025-09-30

BEGIN;

-- 添加 email_verified 列（如果不存在）
DO $$ 
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' 
        AND column_name = 'email_verified'
    ) THEN
        ALTER TABLE users ADD COLUMN email_verified BOOLEAN DEFAULT false;
        RAISE NOTICE 'Added email_verified column to users table';
    ELSE
        RAISE NOTICE 'email_verified column already exists in users table';
    END IF;
END $$;

-- 添加 phone_verified 列（如果不存在）
DO $$ 
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' 
        AND column_name = 'phone_verified'
    ) THEN
        ALTER TABLE users ADD COLUMN phone_verified BOOLEAN DEFAULT false;
        RAISE NOTICE 'Added phone_verified column to users table';
    ELSE
        RAISE NOTICE 'phone_verified column already exists in users table';
    END IF;
END $$;

-- 验证表结构
SELECT column_name, data_type, is_nullable, column_default
FROM information_schema.columns 
WHERE table_name = 'users' 
AND column_name IN ('email_verified', 'phone_verified')
ORDER BY column_name;

COMMIT;