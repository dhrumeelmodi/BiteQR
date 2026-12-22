-- =============================================================================
-- Migration 16: Allow Dynamic Restaurant Name Updates (The MESSY DOOR Cafe)
-- Database: FirstTestDB (MySQL 8.0+)
--   Fixes sp_Restaurant_UpdateBranding which previously hardcoded Name = 'Bite'.
-- =============================================================================

USE `FirstTestDB`;
SET NAMES utf8mb4;

DELIMITER $$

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
    IN p_DietaryMode TINYINT UNSIGNED,
    IN p_ShowPrepTime TINYINT(1)
)
BEGIN
    UPDATE `restaurants`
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
        `UpdatedAt` = UTC_TIMESTAMP(3)
    WHERE `RestaurantId` = p_RestaurantId AND `IsActive` = 1;
END$$

DELIMITER ;

