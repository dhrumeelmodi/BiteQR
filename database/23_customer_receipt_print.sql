-- Migration 23: Add admin-configurable customer receipt print option to Restaurants
-- Safe to run multiple times (idempotent column check + stored procedure recreation).

SET @col_exists := (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'Restaurants'
      AND COLUMN_NAME = 'EnableCustomerReceiptPrint'
);

SET @ddl := IF(
    @col_exists = 0,
    'ALTER TABLE `Restaurants` ADD COLUMN `EnableCustomerReceiptPrint` TINYINT(1) NOT NULL DEFAULT 1 AFTER `ShowPrepTime`',
    'SELECT ''EnableCustomerReceiptPrint already exists'' AS info'
);
PREPARE stmt FROM @ddl;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

DROP PROCEDURE IF EXISTS `sp_Restaurant_GetById`;
DELIMITER $$
CREATE PROCEDURE `sp_Restaurant_GetById`(IN p_RestaurantId INT)
BEGIN
    SELECT RestaurantId, Name, Tagline, LogoPath, Address, City, State, PostalCode,
           Phone, Email, GstNumber, TaxRatePercent, CurrencySymbol, CurrencyCode,
           DietaryMode, ShowPrepTime, EnableCustomerReceiptPrint, IsActive, CreatedAt, UpdatedAt
    FROM Restaurants
    WHERE RestaurantId = p_RestaurantId AND IsActive = 1
    LIMIT 1;
END$$
DELIMITER ;

DROP PROCEDURE IF EXISTS `sp_Restaurant_UpdateBranding`;
DELIMITER $$
CREATE PROCEDURE `sp_Restaurant_UpdateBranding`(
    IN p_RestaurantId INT,
    IN p_Name VARCHAR(150),
    IN p_Tagline VARCHAR(250),
    IN p_LogoPath VARCHAR(300),
    IN p_Address VARCHAR(300),
    IN p_City VARCHAR(100),
    IN p_State VARCHAR(100),
    IN p_PostalCode VARCHAR(20),
    IN p_Phone VARCHAR(25),
    IN p_Email VARCHAR(150),
    IN p_GstNumber VARCHAR(30),
    IN p_TaxRatePercent DECIMAL(5,2),
    IN p_CurrencySymbol VARCHAR(8),
    IN p_CurrencyCode VARCHAR(10),
    IN p_DietaryMode TINYINT UNSIGNED,
    IN p_ShowPrepTime TINYINT(1),
    IN p_EnableCustomerReceiptPrint TINYINT(1)
)
BEGIN
    UPDATE `Restaurants`
    SET `Name` = COALESCE(NULLIF(TRIM(p_Name), ''), `Name`),
        `Tagline` = NULLIF(p_Tagline, ''),
        `LogoPath` = COALESCE(NULLIF(p_LogoPath, ''), `LogoPath`),
        `Address` = NULLIF(p_Address, ''),
        `City` = NULLIF(p_City, ''),
        `State` = NULLIF(p_State, ''),
        `PostalCode` = NULLIF(p_PostalCode, ''),
        `Phone` = NULLIF(p_Phone, ''),
        `Email` = NULLIF(p_Email, ''),
        `GstNumber` = NULLIF(p_GstNumber, ''),
        `TaxRatePercent` = p_TaxRatePercent,
        `CurrencySymbol` = COALESCE(NULLIF(p_CurrencySymbol, ''), '₹'),
        `CurrencyCode` = COALESCE(NULLIF(p_CurrencyCode, ''), 'INR'),
        `DietaryMode` = CASE WHEN p_DietaryMode IN (1, 2, 3) THEN p_DietaryMode ELSE 1 END,
        `ShowPrepTime` = IF(p_ShowPrepTime = 1, 1, 0),
        `EnableCustomerReceiptPrint` = IF(p_EnableCustomerReceiptPrint = 1, 1, 0),
        `UpdatedAt` = UTC_TIMESTAMP(3)
    WHERE `RestaurantId` = p_RestaurantId AND `IsActive` = 1;
END$$
DELIMITER ;

