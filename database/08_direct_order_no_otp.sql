-- =============================================================================
-- Migration 08: Direct Customer Ordering (Bypass Customer SMS OTP)
-- Notes:
--   - Removes unused customer SMS OTP stored procedures.
--   - Keeps AdminOtpVerifications & sp_AdminOtp_* untouched (Admin Email Forgot Password).
--   - Adds IsDirectOrder column on Orders (idempotent).
--   - Updates RestaurantSettings (RequireCustomerOtp=false, LiveOrderPollIntervalSeconds=5).
--   - Keeps CustomerOtpVerifications table intact (0 rows, non-destructive history preservation).
-- =============================================================================

USE FirstTestDB;

-- 1. Add IsDirectOrder flag to Orders (idempotent)
SET @col_exists := (
    SELECT COUNT(*)
    FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = 'FirstTestDB'
      AND TABLE_NAME = 'Orders'
      AND COLUMN_NAME = 'IsDirectOrder'
);
SET @sql := IF(@col_exists = 0,
    'ALTER TABLE Orders ADD COLUMN IsDirectOrder TINYINT(1) NOT NULL DEFAULT 1 COMMENT ''1=Direct order placed without SMS OTP'' AFTER Status;',
    'SELECT ''Orders.IsDirectOrder already exists'' AS Info;'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. Update RestaurantSettings (sync poll interval to 5s and record direct order mode)
UPDATE RestaurantSettings
SET SettingValue = '5', UpdatedAt = UTC_TIMESTAMP(3)
WHERE RestaurantId = 1 AND SettingKey = 'LiveOrderPollIntervalSeconds';

INSERT INTO RestaurantSettings (RestaurantId, SettingKey, SettingValue, Description, UpdatedAt)
VALUES (1, 'RequireCustomerOtp', 'false', 'When false, customers place orders directly without SMS OTP', UTC_TIMESTAMP(3))
ON DUPLICATE KEY UPDATE
    SettingValue = 'false',
    Description = 'When false, customers place orders directly without SMS OTP',
    UpdatedAt = UTC_TIMESTAMP(3);

-- 3. Drop unused customer SMS OTP stored procedures (Admin Email OTP SPs remain intact)
DROP PROCEDURE IF EXISTS sp_Customer_SaveOtpVerification;
DROP PROCEDURE IF EXISTS sp_Customer_GetLatestOtp;
DROP PROCEDURE IF EXISTS sp_Customer_RecordOtpAttempt;
DROP PROCEDURE IF EXISTS sp_Customer_MarkOtpConsumed;

