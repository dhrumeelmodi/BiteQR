-- =============================================================================
-- Migration 18: Admin-Controlled Jain Option & Custom Add-On/Variant Options
-- Database: FirstTestDB (MySQL 8.0+)
--
-- Adds to `fooditems`:
--   1. SupportsJain      TINYINT(1)    - Admin toggle for Regular / Jain preference
--   2. OptionGroupName   VARCHAR(80)   - e.g. 'Choose Curry Base' or 'Choose Bread'
--   3. CustomOptionsJson VARCHAR(2000) - JSON array of { label, extraPrice, description }
--
-- Backfills current cafe rules so existing dishes keep exact behaviour while
-- becoming 100% editable from Admin -> Food Menu Items -> Edit Food Item.
-- =============================================================================

USE `FirstTestDB`;
SET NAMES utf8mb4;

-- 1. Add columns safely (idempotent)
SET @has_jain := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'fooditems' AND COLUMN_NAME = 'SupportsJain');
SET @sql_jain := IF(@has_jain = 0, 'ALTER TABLE `fooditems` ADD COLUMN `SupportsJain` TINYINT(1) NOT NULL DEFAULT 0 AFTER `IsFeatured`', 'SELECT ''SupportsJain exists''');
PREPARE s1 FROM @sql_jain; EXECUTE s1; DEALLOCATE PREPARE s1;

SET @has_grp := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'fooditems' AND COLUMN_NAME = 'OptionGroupName');
SET @sql_grp := IF(@has_grp = 0, 'ALTER TABLE `fooditems` ADD COLUMN `OptionGroupName` VARCHAR(80) NULL AFTER `SupportsJain`', 'SELECT ''OptionGroupName exists''');
PREPARE s2 FROM @sql_grp; EXECUTE s2; DEALLOCATE PREPARE s2;

SET @has_opts := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'fooditems' AND COLUMN_NAME = 'CustomOptionsJson');
SET @sql_opts := IF(@has_opts = 0, 'ALTER TABLE `fooditems` ADD COLUMN `CustomOptionsJson` VARCHAR(2000) NULL AFTER `OptionGroupName`', 'SELECT ''CustomOptionsJson exists''');
PREPARE s3 FROM @sql_opts; EXECUTE s3; DEALLOCATE PREPARE s3;

-- 2. Backfill SupportsJain matching existing menu rules (Veg/Vegan non-beverage, non-excluded)
UPDATE `fooditems` fi
INNER JOIN `foodcategories` c ON c.CategoryId = fi.CategoryId
SET fi.`SupportsJain` = CASE
    WHEN fi.`FoodType` IN (1, 4)
         AND LOWER(c.`CategoryName`) <> 'signature mocktails'
         AND LOWER(fi.`ItemName`) NOT IN (
             'sourdough bread upgrade',
             'chocolate fondue',
             'peri peri fries',
             'butter garlic fries',
             'cheesy loaded fries',
             'loaded mushroom balls',
             'chilli garlic noodles',
             'cheesy garlic toast',
             'creamy mushroom sandwich',
             'hummus platter'
         )
    THEN 1 ELSE 0
END
WHERE fi.`IsDeleted` = 0;

-- 3. Backfill Thai Curry (Red / Green) options
UPDATE `fooditems`
SET `OptionGroupName` = 'Choose Curry Base',
    `CustomOptionsJson` = '[{"label":"Red Curry","extraPrice":0,"description":"Rich & mildly spiced coconut red curry"},{"label":"Green Curry","extraPrice":0,"description":"Aromatic sweet-basil & herb coconut green curry"}]'
WHERE LOWER(`ItemName`) LIKE '%thai curry%'
  AND `IsDeleted` = 0
  AND (`CustomOptionsJson` IS NULL OR `CustomOptionsJson` = '');

-- 4. Backfill Bread Affairs bread upgrade options (White Jumbo / Panini or Croissant + Sourdough +50)
UPDATE `fooditems` fi
INNER JOIN `foodcategories` c ON c.CategoryId = fi.CategoryId
SET fi.`OptionGroupName` = 'Choose Bread',
    fi.`CustomOptionsJson` = CASE
        WHEN LOWER(fi.`ItemName`) LIKE '%croissant%'
            THEN '[{"label":"Classic Croissant","extraPrice":0,"description":"Flaky house butter croissant"},{"label":"Sourdough Bread","extraPrice":50,"description":"Naturally fermented crusty artisan sourdough"}]'
        ELSE
            '[{"label":"White Jumbo / Panini","extraPrice":0,"description":"Classic cafe loaf or grilled panini"},{"label":"Sourdough Bread","extraPrice":50,"description":"Naturally fermented crusty artisan sourdough"}]'
    END
WHERE LOWER(c.`CategoryName`) = 'bread affairs'
  AND LOWER(fi.`ItemName`) <> 'sourdough bread upgrade'
  AND fi.`IsDeleted` = 0
  AND (fi.`CustomOptionsJson` IS NULL OR fi.`CustomOptionsJson` = '');

-- 5. Recreate FoodItem stored procedures with new columns
DELIMITER $$

DROP PROCEDURE IF EXISTS `sp_FoodItem_Create`$$
CREATE PROCEDURE `sp_FoodItem_Create`(
    IN p_RestaurantId INT,
    IN p_CategoryId INT,
    IN p_ItemName VARCHAR(150),
    IN p_Description VARCHAR(500),
    IN p_Price DECIMAL(12,2),
    IN p_FoodType TINYINT UNSIGNED,
    IN p_ImagePath VARCHAR(300),
    IN p_VideoPath VARCHAR(300),
    IN p_PreparationMinutes INT,
    IN p_IsAvailable TINYINT(1),
    IN p_IsFeatured TINYINT(1),
    IN p_SupportsJain TINYINT(1),
    IN p_OptionGroupName VARCHAR(80),
    IN p_CustomOptionsJson VARCHAR(2000),
    IN p_DisplayOrder INT,
    IN p_IsActive TINYINT(1),
    OUT p_NewFoodItemId INT
)
BEGIN
    INSERT INTO FoodItems (
        RestaurantId, CategoryId, ItemName, Description, Price, FoodType,
        ImagePath, VideoPath, PreparationMinutes, IsAvailable, IsFeatured,
        SupportsJain, OptionGroupName, CustomOptionsJson, DisplayOrder,
        IsActive, IsDeleted, CreatedAt, UpdatedAt
    )
    VALUES (
        p_RestaurantId, p_CategoryId, p_ItemName, p_Description, p_Price, p_FoodType,
        p_ImagePath, NULLIF(p_VideoPath, ''), p_PreparationMinutes, p_IsAvailable, p_IsFeatured,
        IF(p_SupportsJain = 1, 1, 0), NULLIF(TRIM(p_OptionGroupName), ''), NULLIF(TRIM(p_CustomOptionsJson), ''), p_DisplayOrder,
        p_IsActive, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)
    );
    SET p_NewFoodItemId = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_FoodItem_Update`$$
CREATE PROCEDURE `sp_FoodItem_Update`(
    IN p_RestaurantId INT,
    IN p_FoodItemId INT,
    IN p_CategoryId INT,
    IN p_ItemName VARCHAR(150),
    IN p_Description VARCHAR(500),
    IN p_Price DECIMAL(12,2),
    IN p_FoodType TINYINT UNSIGNED,
    IN p_ImagePath VARCHAR(300),
    IN p_VideoPath VARCHAR(300),
    IN p_PreparationMinutes INT,
    IN p_IsAvailable TINYINT(1),
    IN p_IsFeatured TINYINT(1),
    IN p_SupportsJain TINYINT(1),
    IN p_OptionGroupName VARCHAR(80),
    IN p_CustomOptionsJson VARCHAR(2000),
    IN p_DisplayOrder INT,
    IN p_IsActive TINYINT(1)
)
BEGIN
    UPDATE FoodItems
    SET CategoryId = p_CategoryId,
        ItemName = p_ItemName,
        Description = p_Description,
        Price = p_Price,
        FoodType = p_FoodType,
        ImagePath = COALESCE(p_ImagePath, ImagePath),
        VideoPath = NULLIF(p_VideoPath, ''),
        PreparationMinutes = p_PreparationMinutes,
        IsAvailable = p_IsAvailable,
        IsFeatured = p_IsFeatured,
        SupportsJain = IF(p_SupportsJain = 1, 1, 0),
        OptionGroupName = NULLIF(TRIM(p_OptionGroupName), ''),
        CustomOptionsJson = NULLIF(TRIM(p_CustomOptionsJson), ''),
        DisplayOrder = p_DisplayOrder,
        IsActive = p_IsActive,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND FoodItemId = p_FoodItemId
      AND IsDeleted = 0;
END$$

DROP PROCEDURE IF EXISTS `sp_FoodItem_GetAll`$$
CREATE PROCEDURE `sp_FoodItem_GetAll`(
    IN p_RestaurantId INT,
    IN p_CategoryId INT,
    IN p_IncludeInactive TINYINT(1),
    IN p_SearchTerm VARCHAR(100),
    IN p_PageNumber INT,
    IN p_PageSize INT
)
BEGIN
    DECLARE v_Offset INT;
    SET v_Offset = (GREATEST(p_PageNumber, 1) - 1) * GREATEST(p_PageSize, 1);

    SELECT COUNT(*) AS TotalCount
    FROM FoodItems fi
    INNER JOIN FoodCategories c ON c.CategoryId = fi.CategoryId
    WHERE fi.RestaurantId = p_RestaurantId
      AND fi.IsDeleted = 0
      AND (p_CategoryId IS NULL OR fi.CategoryId = p_CategoryId)
      AND (p_IncludeInactive = 1 OR fi.IsActive = 1)
      AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
           OR fi.ItemName LIKE CONCAT('%', p_SearchTerm, '%')
           OR fi.Description LIKE CONCAT('%', p_SearchTerm, '%'));

    SELECT fi.FoodItemId, fi.RestaurantId, fi.CategoryId, c.CategoryName,
           fi.ItemName, fi.Description, fi.Price, fi.FoodType, fi.ImagePath, fi.VideoPath,
           fi.PreparationMinutes, fi.IsAvailable, fi.IsFeatured,
           fi.SupportsJain, fi.OptionGroupName, fi.CustomOptionsJson,
           fi.DisplayOrder, fi.IsActive, fi.IsDeleted, fi.CreatedAt, fi.UpdatedAt
    FROM FoodItems fi
    INNER JOIN FoodCategories c ON c.CategoryId = fi.CategoryId
    WHERE fi.RestaurantId = p_RestaurantId
      AND fi.IsDeleted = 0
      AND (p_CategoryId IS NULL OR fi.CategoryId = p_CategoryId)
      AND (p_IncludeInactive = 1 OR fi.IsActive = 1)
      AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
           OR fi.ItemName LIKE CONCAT('%', p_SearchTerm, '%')
           OR fi.Description LIKE CONCAT('%', p_SearchTerm, '%'))
    ORDER BY c.DisplayOrder, fi.DisplayOrder, fi.ItemName
    LIMIT p_PageSize OFFSET v_Offset;
END$$

DROP PROCEDURE IF EXISTS `sp_FoodItem_GetById`$$
CREATE PROCEDURE `sp_FoodItem_GetById`(
    IN p_RestaurantId INT,
    IN p_FoodItemId INT
)
BEGIN
    SELECT fi.FoodItemId, fi.RestaurantId, fi.CategoryId, c.CategoryName,
           fi.ItemName, fi.Description, fi.Price, fi.FoodType, fi.ImagePath, fi.VideoPath,
           fi.PreparationMinutes, fi.IsAvailable, fi.IsFeatured,
           fi.SupportsJain, fi.OptionGroupName, fi.CustomOptionsJson,
           fi.DisplayOrder, fi.IsActive, fi.IsDeleted, fi.CreatedAt, fi.UpdatedAt
    FROM FoodItems fi
    INNER JOIN FoodCategories c ON c.CategoryId = fi.CategoryId
    WHERE fi.RestaurantId = p_RestaurantId
      AND fi.FoodItemId = p_FoodItemId
      AND fi.IsDeleted = 0
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_FoodItem_GetPublicMenu`$$
CREATE PROCEDURE `sp_FoodItem_GetPublicMenu`(IN p_RestaurantId INT)
BEGIN
    DECLARE v_DietaryMode TINYINT UNSIGNED DEFAULT 1;
    SELECT COALESCE(DietaryMode, 1) INTO v_DietaryMode
    FROM Restaurants WHERE RestaurantId = p_RestaurantId LIMIT 1;

    SELECT c.CategoryId, c.RestaurantId, c.CategoryName, c.Description, c.DisplayOrder
    FROM FoodCategories c
    WHERE c.RestaurantId = p_RestaurantId AND c.IsActive = 1 AND c.IsDeleted = 0
    ORDER BY c.DisplayOrder, c.CategoryName;

    SELECT fi.FoodItemId, fi.RestaurantId, fi.CategoryId, c.CategoryName,
           fi.ItemName, fi.Description, fi.Price, fi.FoodType, fi.ImagePath, fi.VideoPath,
           fi.PreparationMinutes, fi.IsAvailable, fi.IsFeatured,
           fi.SupportsJain, fi.OptionGroupName, fi.CustomOptionsJson, fi.DisplayOrder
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

