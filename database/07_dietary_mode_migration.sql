-- =============================================================================
-- QR-Based Restaurant Food Ordering & Management System
-- Script 07: Admin-Configurable Dietary Mode (Pure Veg / Veg & Vegan / All)
-- Database: FirstTestDB (MySQL 8.0+)
-- DietaryMode values:
--   1 = All (Veg, Non-Veg, Egg & Vegan)
--   2 = PureVeg (Strictly Vegetarian — hides Non-Veg & Egg everywhere)
--   3 = VegAndVegan (Veg & Vegan only — hides Non-Veg & Egg everywhere)
-- =============================================================================

USE `FirstTestDB`;
SET NAMES utf8mb4;
SET time_zone = '+00:00';

DELIMITER $$

DROP PROCEDURE IF EXISTS `sp_Mig07_AddDietaryModeCol`$$
CREATE PROCEDURE `sp_Mig07_AddDietaryModeCol`()
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'Restaurants' AND COLUMN_NAME = 'DietaryMode'
    ) THEN
        ALTER TABLE `Restaurants`
            ADD COLUMN `DietaryMode` TINYINT UNSIGNED NOT NULL DEFAULT 1
            COMMENT '1=All, 2=PureVeg, 3=VegAndVegan'
            AFTER `CurrencyCode`;
    END IF;
END$$

CALL `sp_Mig07_AddDietaryModeCol`()$$
DROP PROCEDURE IF EXISTS `sp_Mig07_AddDietaryModeCol`$$

DROP PROCEDURE IF EXISTS `sp_Restaurant_GetById`$$
CREATE PROCEDURE `sp_Restaurant_GetById`(IN p_RestaurantId INT)
BEGIN
    SELECT RestaurantId, Name, Tagline, LogoPath, Address, City, State, PostalCode,
           Phone, Email, GstNumber, TaxRatePercent, CurrencySymbol, CurrencyCode,
           DietaryMode, IsActive, CreatedAt, UpdatedAt
    FROM Restaurants
    WHERE RestaurantId = p_RestaurantId AND IsActive = 1
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_Restaurant_UpdateBranding`$$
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
    IN p_DietaryMode TINYINT UNSIGNED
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
        CurrencySymbol = p_CurrencySymbol,
        CurrencyCode = p_CurrencyCode,
        DietaryMode = CASE WHEN p_DietaryMode IN (1, 2, 3) THEN p_DietaryMode ELSE 1 END,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId AND IsActive = 1;
END$$

-- Server-side enforcement: excludes Non-Veg (2) & Egg (3) when cafe is PureVeg (2) or VegAndVegan (3)
DROP PROCEDURE IF EXISTS `sp_FoodItem_GetPublicMenu`$$
CREATE PROCEDURE `sp_FoodItem_GetPublicMenu`(IN p_RestaurantId INT)
BEGIN
    DECLARE v_DietaryMode TINYINT UNSIGNED DEFAULT 1;
    SELECT COALESCE(DietaryMode, 1) INTO v_DietaryMode
    FROM Restaurants WHERE RestaurantId = p_RestaurantId LIMIT 1;

    -- Result set 1: Active Categories that have visible items (or all active categories)
    SELECT c.CategoryId, c.RestaurantId, c.CategoryName, c.Description, c.DisplayOrder
    FROM FoodCategories c
    WHERE c.RestaurantId = p_RestaurantId AND c.IsActive = 1 AND c.IsDeleted = 0
    ORDER BY c.DisplayOrder, c.CategoryName;

    -- Result set 2: Active Menu Items filtered strictly by DietaryMode
    SELECT fi.FoodItemId, fi.RestaurantId, fi.CategoryId, c.CategoryName,
           fi.ItemName, fi.Description, fi.Price, fi.FoodType, fi.ImagePath,
           fi.PreparationMinutes, fi.IsAvailable, fi.IsFeatured, fi.DisplayOrder
    FROM FoodItems fi
    INNER JOIN FoodCategories c ON c.CategoryId = fi.CategoryId AND c.IsActive = 1 AND c.IsDeleted = 0
    WHERE fi.RestaurantId = p_RestaurantId
      AND fi.IsActive = 1
      AND fi.IsDeleted = 0
      AND (
            v_DietaryMode = 1
            OR (v_DietaryMode = 2 AND fi.FoodType = 1)
            OR (v_DietaryMode = 3 AND fi.FoodType IN (1, 4))
          )
    ORDER BY c.DisplayOrder, fi.DisplayOrder, fi.ItemName;
END$$

DELIMITER ;

