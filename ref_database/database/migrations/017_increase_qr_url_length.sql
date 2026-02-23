-- 增加推荐二维码URL字段长度
-- Migration: 017_increase_qr_url_length.sql
-- Description: 将referral_qr_url字段长度从VARCHAR(500)增加到TEXT，以支持base64编码的二维码数据

-- 修改字段类型为TEXT，可以存储更长的base64数据
ALTER TABLE user_accounts ALTER COLUMN referral_qr_url TYPE TEXT;

-- 更新注释
COMMENT ON COLUMN user_accounts.referral_qr_url IS '推荐二维码URL（支持base64编码的图片数据）';