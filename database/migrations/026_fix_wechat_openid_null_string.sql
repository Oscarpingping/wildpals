-- Migration: Fix wechat_openid null string values
-- Description: Convert string 'null' and empty strings to actual NULL values in wechat_openid field
-- Date: 2025-11-13

-- Update wechat_openid field: convert 'null' string and empty strings to NULL
UPDATE users
SET wechat_openid = NULL
WHERE wechat_openid = 'null' OR wechat_openid = '';

-- Verify the fix
-- This should return 0 rows after the fix
SELECT COUNT(*) as invalid_count
FROM users
WHERE wechat_openid = 'null' OR wechat_openid = '';
