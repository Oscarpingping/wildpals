-- 修复payment_orders表字段长度和类型，并补充缺失字段
-- 创建时间: 2024-12-26
-- 更新时间: 2024-12-28 - 添加缺失字段检查和补充

DO $$
BEGIN
    -- ==================== 修复现有字段 ====================
    
    -- 扩展out_trade_no字段长度（如果字段存在且长度不足）
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'out_trade_no'
    ) THEN
        -- 检查当前长度是否小于64
        IF EXISTS (
            SELECT 1 FROM information_schema.columns 
            WHERE table_name = 'payment_orders' AND column_name = 'out_trade_no'
            AND (character_maximum_length IS NULL OR character_maximum_length < 64)
        ) THEN
            ALTER TABLE payment_orders ALTER COLUMN out_trade_no TYPE VARCHAR(64);
            RAISE NOTICE 'Extended out_trade_no column length to 64';
        END IF;
    END IF;

    -- 确保openid字段足够长（如果字段存在）
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'openid'
    ) THEN
        -- 检查当前长度是否小于128
        IF EXISTS (
            SELECT 1 FROM information_schema.columns 
            WHERE table_name = 'payment_orders' AND column_name = 'openid'
            AND (character_maximum_length IS NULL OR character_maximum_length < 128)
        ) THEN
            ALTER TABLE payment_orders ALTER COLUMN openid TYPE VARCHAR(128);
            RAISE NOTICE 'Extended openid column length to 128';
        END IF;
    END IF;

    -- ==================== 添加缺失的微信支付字段 ====================
    
    -- 添加 openid 字段（如果不存在）
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'openid'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN openid VARCHAR(128);
        RAISE NOTICE 'Added openid column to payment_orders';
    END IF;

    -- 添加微信支付官方字段
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'appid'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN appid VARCHAR(32);
        RAISE NOTICE 'Added appid column to payment_orders';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'mch_id'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN mch_id VARCHAR(32);
        RAISE NOTICE 'Added mch_id column to payment_orders';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'transaction_id'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN transaction_id VARCHAR(32);
        RAISE NOTICE 'Added transaction_id column to payment_orders';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'prepay_id'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN prepay_id VARCHAR(64);
        RAISE NOTICE 'Added prepay_id column to payment_orders';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'trade_type'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN trade_type VARCHAR(16) DEFAULT 'JSAPI';
        RAISE NOTICE 'Added trade_type column to payment_orders';
    END IF;

    -- 添加订单描述字段
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'body'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN body VARCHAR(128);
        RAISE NOTICE 'Added body column to payment_orders';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'detail'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN detail TEXT;
        RAISE NOTICE 'Added detail column to payment_orders';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'attach'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN attach VARCHAR(127);
        RAISE NOTICE 'Added attach column to payment_orders';
    END IF;

    -- 添加微信支付时间字段
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'time_start'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN time_start VARCHAR(14);
        RAISE NOTICE 'Added time_start column to payment_orders';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'time_expire'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN time_expire VARCHAR(14);
        RAISE NOTICE 'Added time_expire column to payment_orders';
    END IF;

    -- 添加订单类型和业务字段
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'order_type'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN order_type VARCHAR(20);
        RAISE NOTICE 'Added order_type column to payment_orders';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'credits_amount'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN credits_amount INTEGER;
        RAISE NOTICE 'Added credits_amount column to payment_orders';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'subscription_type'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN subscription_type VARCHAR(20);
        RAISE NOTICE 'Added subscription_type column to payment_orders';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'subscription_starts_at'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN subscription_starts_at TIMESTAMP;
        RAISE NOTICE 'Added subscription_starts_at column to payment_orders';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'subscription_expires_at'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN subscription_expires_at TIMESTAMP;
        RAISE NOTICE 'Added subscription_expires_at column to payment_orders';
    END IF;

    -- 添加支付完成时间字段（如果不存在）
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'paid_at'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN paid_at TIMESTAMP;
        RAISE NOTICE 'Added paid_at column to payment_orders';
    END IF;

    -- 添加更新时间字段（如果不存在）
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'updated_at'
    ) THEN
        ALTER TABLE payment_orders ADD COLUMN updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP;
        RAISE NOTICE 'Added updated_at column to payment_orders';
    END IF;

    -- ==================== 数据类型转换 ====================
    
    -- 检查并处理 amount 字段转换为 total_fee（微信支付使用分为单位）
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'amount'
        AND data_type = 'numeric'
    ) THEN
        -- 创建新字段 total_fee
        IF NOT EXISTS (
            SELECT 1 FROM information_schema.columns 
            WHERE table_name = 'payment_orders' AND column_name = 'total_fee'
        ) THEN
            ALTER TABLE payment_orders ADD COLUMN total_fee INTEGER;
            -- 将 amount 的值转换为分（乘以100）并复制到 total_fee
            UPDATE payment_orders SET total_fee = ROUND(amount * 100)::INTEGER WHERE amount IS NOT NULL;
            RAISE NOTICE 'Added total_fee column and migrated data from amount';
        END IF;
    END IF;

END $$;

-- ==================== 添加索引 ====================

-- 添加缺失的索引以提高查询性能
CREATE INDEX IF NOT EXISTS idx_payment_orders_out_trade_no ON payment_orders(out_trade_no);
CREATE INDEX IF NOT EXISTS idx_payment_orders_user_id_status ON payment_orders(user_id, status);

-- 只有当transaction_id字段存在时才创建索引
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'transaction_id'
    ) THEN
        CREATE INDEX IF NOT EXISTS idx_payment_orders_transaction_id ON payment_orders(transaction_id);
    END IF;
END $$;

-- 添加新字段的索引
CREATE INDEX IF NOT EXISTS idx_payment_orders_openid ON payment_orders(openid);
CREATE INDEX IF NOT EXISTS idx_payment_orders_appid ON payment_orders(appid);
CREATE INDEX IF NOT EXISTS idx_payment_orders_mch_id ON payment_orders(mch_id);
CREATE INDEX IF NOT EXISTS idx_payment_orders_order_type ON payment_orders(order_type);
CREATE INDEX IF NOT EXISTS idx_payment_orders_subscription_type ON payment_orders(subscription_type);

-- ==================== 添加约束 ====================

-- 确保 out_trade_no 字段有唯一约束（如果还没有）
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints 
        WHERE table_name = 'payment_orders' 
        AND constraint_name = 'payment_orders_out_trade_no_key'
        AND constraint_type = 'UNIQUE'
    ) THEN
        ALTER TABLE payment_orders ADD CONSTRAINT payment_orders_out_trade_no_key UNIQUE (out_trade_no);
        RAISE NOTICE 'Added unique constraint on out_trade_no';
    END IF;
END $$;

-- ==================== 添加字段注释 ====================

-- 添加注释（只对存在的字段添加注释）
DO $$
BEGIN
    -- out_trade_no字段注释
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'out_trade_no'
    ) THEN
        COMMENT ON COLUMN payment_orders.out_trade_no IS '商户订单号，微信支付要求唯一';
    END IF;

    -- transaction_id字段注释
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'transaction_id'
    ) THEN
        COMMENT ON COLUMN payment_orders.transaction_id IS '微信支付交易号';
    END IF;

    -- appid字段注释
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'appid'
    ) THEN
        COMMENT ON COLUMN payment_orders.appid IS '微信小程序AppID';
    END IF;

    -- mch_id字段注释
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'mch_id'
    ) THEN
        COMMENT ON COLUMN payment_orders.mch_id IS '微信支付商户号';
    END IF;

    -- openid字段注释
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'openid'
    ) THEN
        COMMENT ON COLUMN payment_orders.openid IS '用户微信OpenID';
    END IF;

    -- prepay_id字段注释
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'prepay_id'
    ) THEN
        COMMENT ON COLUMN payment_orders.prepay_id IS '预支付交易会话标识';
    END IF;

    -- trade_type字段注释
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'trade_type'
    ) THEN
        COMMENT ON COLUMN payment_orders.trade_type IS '交易类型，默认JSAPI';
    END IF;

    -- 业务字段注释
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'order_type'
    ) THEN
        COMMENT ON COLUMN payment_orders.order_type IS '订单类型：recharge充值, subscription订阅';
    END IF;

    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'credits_amount'
    ) THEN
        COMMENT ON COLUMN payment_orders.credits_amount IS '购买的会话次数';
    END IF;

    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'subscription_type'
    ) THEN
        COMMENT ON COLUMN payment_orders.subscription_type IS '订阅类型：monthly月度, yearly年度';
    END IF;

    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'payment_orders' AND column_name = 'total_fee'
    ) THEN
        COMMENT ON COLUMN payment_orders.total_fee IS '订单金额，单位：分';
    END IF;

END $$;