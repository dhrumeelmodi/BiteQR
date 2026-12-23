-- =============================================================================
-- Migration 21: Admin-Controlled Quick Cooking Request Notes (Zero Hardcoding)
-- Database: FirstTestDB (MySQL 8.0+)
--
-- Adds `QuickNotes` VARCHAR(500) NULL to `fooditems` so admins define exact
-- quick-tap Cooking Request chips per dish from Admin -> Food Menu Items -> Edit.
-- If NULL/empty, customers simply see the optional free-text note box.
-- =============================================================================

USE `FirstTestDB`;
SET NAMES utf8mb4;

-- 1. Add column safely (idempotent)
SET @has_qn := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'fooditems' AND COLUMN_NAME = 'QuickNotes');
SET @sql_qn := IF(@has_qn = 0, 'ALTER TABLE `fooditems` ADD COLUMN `QuickNotes` VARCHAR(500) NULL AFTER `CustomOptionsJson`', 'SELECT ''QuickNotes exists''');
PREPARE s1 FROM @sql_qn; EXECUTE s1; DEALLOCATE PREPARE s1;

-- 2. Recreate FoodItem stored procedures including QuickNotes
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
    IN p_QuickNotes VARCHAR(500),
    IN p_DisplayOrder INT,
    IN p_IsActive TINYINT(1),
    OUT p_NewFoodItemId INT
)
BEGIN
    INSERT INTO FoodItems (
        RestaurantId, CategoryId, ItemName, Description, Price, FoodType,
        ImagePath, VideoPath, PreparationMinutes, IsAvailable, IsFeatured,
        SupportsJain, OptionGroupName, CustomOptionsJson, QuickNotes, DisplayOrder,
        IsActive, IsDeleted, CreatedAt, UpdatedAt
    )
    VALUES (
        p_RestaurantId, p_CategoryId, p_ItemName, p_Description, p_Price, p_FoodType,
        p_ImagePath, NULLIF(p_VideoPath, ''), p_PreparationMinutes, p_IsAvailable, p_IsFeatured,
        IF(p_SupportsJain = 1, 1, 0), NULLIF(TRIM(p_OptionGroupName), ''), NULLIF(TRIM(p_CustomOptionsJson), ''), NULLIF(TRIM(p_QuickNotes), ''), p_DisplayOrder,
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
    IN p_QuickNotes VARCHAR(500),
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
        QuickNotes = NULLIF(TRIM(p_QuickNotes), ''),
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
           fi.SupportsJain, fi.OptionGroupName, fi.CustomOptionsJson, fi.QuickNotes,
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
           fi.SupportsJain, fi.OptionGroupName, fi.CustomOptionsJson, fi.QuickNotes,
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
           fi.SupportsJain, fi.OptionGroupName, fi.CustomOptionsJson, fi.QuickNotes, fi.DisplayOrder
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

