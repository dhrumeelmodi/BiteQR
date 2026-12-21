-- =============================================================================
-- Migration 09: Show/Hide Prep Time Toggle on Customer Menu
-- Notes:
--   - Adds ShowPrepTime TINYINT(1) NOT NULL DEFAULT 1 to Restaurants (idempotent).
--   - Updates sp_Restaurant_GetById and sp_Restaurant_UpdateBranding.
-- =============================================================================

USE FirstTestDB;

SET @col_exists := (
    SELECT COUNT(*)
    FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = 'FirstTestDB'
      AND TABLE_NAME = 'Restaurants'
      AND COLUMN_NAME = 'ShowPrepTime'
);
SET @sql := IF(@col_exists = 0,
    'ALTER TABLE Restaurants ADD COLUMN ShowPrepTime TINYINT(1) NOT NULL DEFAULT 1 COMMENT ''1=Show dish prep time to customers, 0=Hide'' AFTER DietaryMode;',
    'SELECT ''Restaurants.ShowPrepTime already exists'' AS Info;'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

DROP PROCEDURE IF EXISTS sp_Restaurant_GetById;
DROP PROCEDURE IF EXISTS sp_Restaurant_UpdateBranding;

DELIMITER $$

CREATE PROCEDURE sp_Restaurant_GetById(IN p_RestaurantId INT)
BEGIN
    SELECT RestaurantId, Name, Tagline, LogoPath, Address, City, State, PostalCode,
           Phone, Email, GstNumber, TaxRatePercent, CurrencySymbol, CurrencyCode,
           DietaryMode, ShowPrepTime, IsActive, CreatedAt, UpdatedAt
    FROM Restaurants
    WHERE RestaurantId = p_RestaurantId AND IsActive = 1
    LIMIT 1;
END$$

CREATE PROCEDURE sp_Restaurant_UpdateBranding(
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
    IN p_ShowPrepTime TINYINT(1)
)
BEGIN
    UPDATE Restaurants
    SET Name = p_Name,
        Tagline = NULLIF(p_Tagline, ''),
        LogoPath = COALESCE(NULLIF(p_LogoPath, ''), LogoPath),
        Address = NULLIF(p_Address, ''),
        City = NULLIF(p_City, ''),
        State = NULLIF(p_State, ''),
        PostalCode = NULLIF(p_PostalCode, ''),
        Phone = NULLIF(p_Phone, ''),
        Email = NULLIF(p_Email, ''),
        GstNumber = NULLIF(p_GstNumber, ''),
        TaxRatePercent = p_TaxRatePercent,
        CurrencySymbol = COALESCE(NULLIF(p_CurrencySymbol, ''), '₹'),
        CurrencyCode = COALESCE(NULLIF(p_CurrencyCode, ''), 'INR'),
        DietaryMode = CASE WHEN p_DietaryMode IN (1, 2, 3) THEN p_DietaryMode ELSE 1 END,
        ShowPrepTime = IF(p_ShowPrepTime = 1, 1, 0),
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId AND IsActive = 1;
END$$

DELIMITER ;

