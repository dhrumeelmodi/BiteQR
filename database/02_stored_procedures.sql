-- =============================================================================
-- QR-Based Restaurant Food Ordering & Management System
-- Script 02: MySQL Stored Procedures (ALL database operations use SPs)
-- Database: FirstTestDB
-- =============================================================================

USE `FirstTestDB`;
DELIMITER $$

-- -----------------------------------------------------------------------------
-- RESTAURANT & SETTINGS
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_Restaurant_GetById`$$
CREATE PROCEDURE `sp_Restaurant_GetById`(IN p_RestaurantId INT)
BEGIN
    SELECT RestaurantId, Name, Tagline, LogoPath, Address, City, State, PostalCode,
           Phone, Email, GstNumber, TaxRatePercent, CurrencySymbol, CurrencyCode,
           IsActive, CreatedAt, UpdatedAt
    FROM Restaurants
    WHERE RestaurantId = p_RestaurantId AND IsActive = 1
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_Setting_GetAll`$$
CREATE PROCEDURE `sp_Setting_GetAll`(IN p_RestaurantId INT)
BEGIN
    SELECT SettingId, RestaurantId, SettingKey, SettingValue, Description, UpdatedAt
    FROM RestaurantSettings
    WHERE RestaurantId = p_RestaurantId
    ORDER BY SettingKey;
END$$

DROP PROCEDURE IF EXISTS `sp_Setting_Upsert`$$
CREATE PROCEDURE `sp_Setting_Upsert`(
    IN p_RestaurantId INT,
    IN p_SettingKey VARCHAR(80),
    IN p_SettingValue VARCHAR(500),
    IN p_Description VARCHAR(250)
)
BEGIN
    INSERT INTO RestaurantSettings (RestaurantId, SettingKey, SettingValue, Description, UpdatedAt)
    VALUES (p_RestaurantId, p_SettingKey, p_SettingValue, p_Description, UTC_TIMESTAMP(3))
    ON DUPLICATE KEY UPDATE
        SettingValue = VALUES(SettingValue),
        Description = COALESCE(VALUES(Description), Description),
        UpdatedAt = UTC_TIMESTAMP(3);
END$$

-- -----------------------------------------------------------------------------
-- ADMIN AUTHENTICATION & REFRESH TOKENS
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_Admin_Authenticate`$$
CREATE PROCEDURE `sp_Admin_Authenticate`(IN p_UsernameOrEmail VARCHAR(150))
BEGIN
    SELECT u.AdminUserId, u.RestaurantId, u.Username, u.Email, u.FullName, u.PasswordHash,
           u.FailedLoginAttempts, u.LockoutEndUtc, u.LastLoginAt, u.IsActive, u.IsDeleted,
           u.CreatedAt, u.UpdatedAt,
           COALESCE(r.RoleName, 'Admin') AS RoleName
    FROM AdminUsers u
    LEFT JOIN UserRoles ur ON ur.AdminUserId = u.AdminUserId
    LEFT JOIN Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1
    WHERE (u.Username = p_UsernameOrEmail OR u.Email = p_UsernameOrEmail)
      AND u.IsDeleted = 0
    ORDER BY CASE WHEN r.RoleName = 'SuperAdmin' THEN 0 ELSE 1 END
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_Admin_GetById`$$
CREATE PROCEDURE `sp_Admin_GetById`(IN p_AdminUserId INT)
BEGIN
    SELECT u.AdminUserId, u.RestaurantId, u.Username, u.Email, u.FullName, u.PasswordHash,
           u.FailedLoginAttempts, u.LockoutEndUtc, u.LastLoginAt, u.IsActive, u.IsDeleted,
           u.CreatedAt, u.UpdatedAt,
           COALESCE(r.RoleName, 'Admin') AS RoleName
    FROM AdminUsers u
    LEFT JOIN UserRoles ur ON ur.AdminUserId = u.AdminUserId
    LEFT JOIN Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1
    WHERE u.AdminUserId = p_AdminUserId AND u.IsDeleted = 0
    ORDER BY CASE WHEN r.RoleName = 'SuperAdmin' THEN 0 ELSE 1 END
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_Admin_RecordFailedLogin`$$
CREATE PROCEDURE `sp_Admin_RecordFailedLogin`(
    IN p_AdminUserId INT,
    IN p_MaxAttempts INT,
    IN p_LockoutMinutes INT
)
BEGIN
    UPDATE AdminUsers
    SET FailedLoginAttempts = FailedLoginAttempts + 1,
        LockoutEndUtc = CASE
            WHEN FailedLoginAttempts + 1 >= p_MaxAttempts
                THEN DATE_ADD(UTC_TIMESTAMP(3), INTERVAL p_LockoutMinutes MINUTE)
            ELSE LockoutEndUtc
        END,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE AdminUserId = p_AdminUserId;
END$$

DROP PROCEDURE IF EXISTS `sp_Admin_ResetLoginFailures`$$
CREATE PROCEDURE `sp_Admin_ResetLoginFailures`(IN p_AdminUserId INT)
BEGIN
    UPDATE AdminUsers
    SET FailedLoginAttempts = 0,
        LockoutEndUtc = NULL,
        LastLoginAt = UTC_TIMESTAMP(3),
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE AdminUserId = p_AdminUserId;
END$$

DROP PROCEDURE IF EXISTS `sp_Admin_UpdatePasswordHash`$$
CREATE PROCEDURE `sp_Admin_UpdatePasswordHash`(
    IN p_AdminUserId INT,
    IN p_PasswordHash VARCHAR(350)
)
BEGIN
    UPDATE AdminUsers
    SET PasswordHash = p_PasswordHash,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE AdminUserId = p_AdminUserId;
END$$

DROP PROCEDURE IF EXISTS `sp_RefreshToken_Save`$$
CREATE PROCEDURE `sp_RefreshToken_Save`(
    IN p_AdminUserId INT,
    IN p_TokenHash VARCHAR(128),
    IN p_ExpiresAtUtc DATETIME(3),
    IN p_CreatedByIp VARCHAR(64)
)
BEGIN
    INSERT INTO RefreshTokens (AdminUserId, TokenHash, ExpiresAtUtc, IsRevoked, CreatedByIp, CreatedAt)
    VALUES (p_AdminUserId, p_TokenHash, p_ExpiresAtUtc, 0, p_CreatedByIp, UTC_TIMESTAMP(3));
END$$

DROP PROCEDURE IF EXISTS `sp_RefreshToken_GetByHash`$$
CREATE PROCEDURE `sp_RefreshToken_GetByHash`(IN p_TokenHash VARCHAR(128))
BEGIN
    SELECT rt.RefreshTokenId, rt.AdminUserId, rt.TokenHash, rt.ExpiresAtUtc, rt.IsRevoked,
           rt.RevokedAtUtc, u.RestaurantId, u.Username, u.FullName, u.IsActive,
           COALESCE(r.RoleName, 'Admin') AS RoleName
    FROM RefreshTokens rt
    INNER JOIN AdminUsers u ON u.AdminUserId = rt.AdminUserId AND u.IsDeleted = 0
    LEFT JOIN UserRoles ur ON ur.AdminUserId = u.AdminUserId
    LEFT JOIN Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1
    WHERE rt.TokenHash = p_TokenHash
    ORDER BY CASE WHEN r.RoleName = 'SuperAdmin' THEN 0 ELSE 1 END
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_RefreshToken_Revoke`$$
CREATE PROCEDURE `sp_RefreshToken_Revoke`(IN p_TokenHash VARCHAR(128))
BEGIN
    UPDATE RefreshTokens
    SET IsRevoked = 1, RevokedAtUtc = UTC_TIMESTAMP(3)
    WHERE TokenHash = p_TokenHash;
END$$

-- -----------------------------------------------------------------------------
-- TABLES & QR CODES
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_Table_GetAll`$$
CREATE PROCEDURE `sp_Table_GetAll`(
    IN p_RestaurantId INT,
    IN p_IncludeInactive TINYINT(1)
)
BEGIN
    SELECT t.TableId, t.RestaurantId, t.TableNumber, t.TableLabel, t.Capacity,
           t.FloorZone, t.IsActive, t.IsDeleted, t.CreatedAt, t.UpdatedAt,
           qr.Version AS ActiveQrVersion,
           qr.IssuedAt AS QrIssuedAt,
           qr.SignedTokenEncrypted,
           (SELECT COUNT(*) FROM Orders o
            WHERE o.TableId = t.TableId
              AND o.Status IN (1, 2, 3, 4)) AS ActiveOrderCount
    FROM RestaurantTables t
    LEFT JOIN TableQrCodes qr ON qr.TableId = t.TableId AND qr.IsActive = 1
    WHERE t.RestaurantId = p_RestaurantId
      AND t.IsDeleted = 0
      AND (p_IncludeInactive = 1 OR t.IsActive = 1)
    ORDER BY t.TableNumber;
END$$

DROP PROCEDURE IF EXISTS `sp_Table_GetById`$$
CREATE PROCEDURE `sp_Table_GetById`(
    IN p_RestaurantId INT,
    IN p_TableId INT
)
BEGIN
    SELECT t.TableId, t.RestaurantId, t.TableNumber, t.TableLabel, t.Capacity,
           t.FloorZone, t.IsActive, t.IsDeleted, t.CreatedAt, t.UpdatedAt,
           qr.Version AS ActiveQrVersion,
           qr.IssuedAt AS QrIssuedAt,
           qr.SignedTokenEncrypted,
           (SELECT COUNT(*) FROM Orders o
            WHERE o.TableId = t.TableId
              AND o.Status IN (1, 2, 3, 4)) AS ActiveOrderCount
    FROM RestaurantTables t
    LEFT JOIN TableQrCodes qr ON qr.TableId = t.TableId AND qr.IsActive = 1
    WHERE t.RestaurantId = p_RestaurantId
      AND t.TableId = p_TableId
      AND t.IsDeleted = 0
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_Table_GetByQrTokenHash`$$
CREATE PROCEDURE `sp_Table_GetByQrTokenHash`(IN p_TokenHash VARCHAR(128))
BEGIN
    SELECT t.TableId, t.RestaurantId, t.TableNumber, t.TableLabel, t.Capacity,
           t.FloorZone, t.IsActive AS TableIsActive,
           qr.QrCodeId, qr.Version, qr.TokenNonce, qr.IsActive AS QrIsActive,
           r.Name AS RestaurantName, r.Tagline, r.LogoPath, r.TaxRatePercent,
           r.CurrencySymbol, r.CurrencyCode, r.IsActive AS RestaurantIsActive
    FROM TableQrCodes qr
    INNER JOIN RestaurantTables t ON t.TableId = qr.TableId AND t.IsDeleted = 0
    INNER JOIN Restaurants r ON r.RestaurantId = t.RestaurantId
    WHERE qr.TokenHash = p_TokenHash
      AND qr.IsActive = 1
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_Table_Create`$$
CREATE PROCEDURE `sp_Table_Create`(
    IN p_RestaurantId INT,
    IN p_TableNumber VARCHAR(20),
    IN p_TableLabel VARCHAR(80),
    IN p_Capacity INT,
    IN p_FloorZone VARCHAR(60),
    OUT p_NewTableId INT
)
BEGIN
    INSERT INTO RestaurantTables (RestaurantId, TableNumber, TableLabel, Capacity, FloorZone, IsActive, IsDeleted, CreatedAt, UpdatedAt)
    VALUES (p_RestaurantId, p_TableNumber, p_TableLabel, p_Capacity, p_FloorZone, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3));
    SET p_NewTableId = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_Table_Update`$$
CREATE PROCEDURE `sp_Table_Update`(
    IN p_RestaurantId INT,
    IN p_TableId INT,
    IN p_TableNumber VARCHAR(20),
    IN p_TableLabel VARCHAR(80),
    IN p_Capacity INT,
    IN p_FloorZone VARCHAR(60),
    IN p_IsActive TINYINT(1)
)
BEGIN
    UPDATE RestaurantTables
    SET TableNumber = p_TableNumber,
        TableLabel = p_TableLabel,
        Capacity = p_Capacity,
        FloorZone = p_FloorZone,
        IsActive = p_IsActive,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND TableId = p_TableId
      AND IsDeleted = 0;
END$$

DROP PROCEDURE IF EXISTS `sp_Table_SetActive`$$
CREATE PROCEDURE `sp_Table_SetActive`(
    IN p_RestaurantId INT,
    IN p_TableId INT,
    IN p_IsActive TINYINT(1)
)
BEGIN
    UPDATE RestaurantTables
    SET IsActive = p_IsActive,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND TableId = p_TableId
      AND IsDeleted = 0;
END$$

DROP PROCEDURE IF EXISTS `sp_TableQr_SaveAndRotate`$$
CREATE PROCEDURE `sp_TableQr_SaveAndRotate`(
    IN p_RestaurantId INT,
    IN p_TableId INT,
    IN p_TokenHash VARCHAR(128),
    IN p_TokenNonce VARCHAR(64),
    IN p_SignedTokenEncrypted VARCHAR(600),
    IN p_IssuedByAdminUserId INT,
    OUT p_NewVersion INT
)
BEGIN
    DECLARE v_MaxVer INT DEFAULT 0;

    SELECT COALESCE(MAX(Version), 0) INTO v_MaxVer
    FROM TableQrCodes
    WHERE TableId = p_TableId;

    UPDATE TableQrCodes
    SET IsActive = 0,
        RevokedAt = UTC_TIMESTAMP(3)
    WHERE TableId = p_TableId AND IsActive = 1;

    SET p_NewVersion = v_MaxVer + 1;

    INSERT INTO TableQrCodes (
        TableId, RestaurantId, Version, TokenHash, TokenNonce,
        SignedTokenEncrypted, IsActive, IssuedAt, IssuedByAdminUserId
    )
    VALUES (
        p_TableId, p_RestaurantId, p_NewVersion, p_TokenHash, p_TokenNonce,
        p_SignedTokenEncrypted, 1, UTC_TIMESTAMP(3), p_IssuedByAdminUserId
    );
END$$

DROP PROCEDURE IF EXISTS `sp_Table_GetOrderHistory`$$
CREATE PROCEDURE `sp_Table_GetOrderHistory`(
    IN p_RestaurantId INT,
    IN p_TableId INT,
    IN p_Limit INT
)
BEGIN
    SELECT o.OrderId, o.OrderNumber, o.Status, o.SubtotalAmount, o.TaxAmount, o.GrandTotal,
           o.OrderedAt, c.CustomerName, c.MobileNumber AS CustomerMobile
    FROM Orders o
    INNER JOIN Customers c ON c.CustomerId = o.CustomerId
    WHERE o.RestaurantId = p_RestaurantId
      AND o.TableId = p_TableId
    ORDER BY o.OrderedAt DESC
    LIMIT p_Limit;
END$$

-- -----------------------------------------------------------------------------
-- FOOD CATEGORIES
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_Category_GetAll`$$
CREATE PROCEDURE `sp_Category_GetAll`(
    IN p_RestaurantId INT,
    IN p_IncludeInactive TINYINT(1)
)
BEGIN
    SELECT c.CategoryId, c.RestaurantId, c.CategoryName, c.Description, c.DisplayOrder,
           c.IsActive, c.IsDeleted, c.CreatedAt, c.UpdatedAt,
           (SELECT COUNT(*) FROM FoodItems fi
            WHERE fi.CategoryId = c.CategoryId AND fi.IsDeleted = 0) AS ItemCount
    FROM FoodCategories c
    WHERE c.RestaurantId = p_RestaurantId
      AND c.IsDeleted = 0
      AND (p_IncludeInactive = 1 OR c.IsActive = 1)
    ORDER BY c.DisplayOrder, c.CategoryName;
END$$

DROP PROCEDURE IF EXISTS `sp_Category_GetById`$$
CREATE PROCEDURE `sp_Category_GetById`(
    IN p_RestaurantId INT,
    IN p_CategoryId INT
)
BEGIN
    SELECT c.CategoryId, c.RestaurantId, c.CategoryName, c.Description, c.DisplayOrder,
           c.IsActive, c.IsDeleted, c.CreatedAt, c.UpdatedAt,
           (SELECT COUNT(*) FROM FoodItems fi
            WHERE fi.CategoryId = c.CategoryId AND fi.IsDeleted = 0) AS ItemCount
    FROM FoodCategories c
    WHERE c.RestaurantId = p_RestaurantId
      AND c.CategoryId = p_CategoryId
      AND c.IsDeleted = 0
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_Category_Create`$$
CREATE PROCEDURE `sp_Category_Create`(
    IN p_RestaurantId INT,
    IN p_CategoryName VARCHAR(100),
    IN p_Description VARCHAR(300),
    IN p_DisplayOrder INT,
    IN p_IsActive TINYINT(1),
    OUT p_NewCategoryId INT
)
BEGIN
    INSERT INTO FoodCategories (RestaurantId, CategoryName, Description, DisplayOrder, IsActive, IsDeleted, CreatedAt, UpdatedAt)
    VALUES (p_RestaurantId, p_CategoryName, p_Description, p_DisplayOrder, p_IsActive, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3));
    SET p_NewCategoryId = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_Category_Update`$$
CREATE PROCEDURE `sp_Category_Update`(
    IN p_RestaurantId INT,
    IN p_CategoryId INT,
    IN p_CategoryName VARCHAR(100),
    IN p_Description VARCHAR(300),
    IN p_DisplayOrder INT,
    IN p_IsActive TINYINT(1)
)
BEGIN
    UPDATE FoodCategories
    SET CategoryName = p_CategoryName,
        Description = p_Description,
        DisplayOrder = p_DisplayOrder,
        IsActive = p_IsActive,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND CategoryId = p_CategoryId
      AND IsDeleted = 0;
END$$

DROP PROCEDURE IF EXISTS `sp_Category_SetActive`$$
CREATE PROCEDURE `sp_Category_SetActive`(
    IN p_RestaurantId INT,
    IN p_CategoryId INT,
    IN p_IsActive TINYINT(1)
)
BEGIN
    UPDATE FoodCategories
    SET IsActive = p_IsActive,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND CategoryId = p_CategoryId
      AND IsDeleted = 0;
END$$

DROP PROCEDURE IF EXISTS `sp_Category_SoftDelete`$$
CREATE PROCEDURE `sp_Category_SoftDelete`(
    IN p_RestaurantId INT,
    IN p_CategoryId INT,
    OUT p_Deleted TINYINT(1)
)
BEGIN
    DECLARE v_Count INT DEFAULT 0;
    SELECT COUNT(*) INTO v_Count
    FROM FoodItems
    WHERE RestaurantId = p_RestaurantId AND CategoryId = p_CategoryId AND IsDeleted = 0;

    IF v_Count > 0 THEN
        SET p_Deleted = 0;
    ELSE
        UPDATE FoodCategories
        SET IsDeleted = 1, IsActive = 0, UpdatedAt = UTC_TIMESTAMP(3)
        WHERE RestaurantId = p_RestaurantId AND CategoryId = p_CategoryId AND IsDeleted = 0;
        SET p_Deleted = 1;
    END IF;
END$$

-- -----------------------------------------------------------------------------
-- FOOD ITEMS
-- -----------------------------------------------------------------------------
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
           fi.ItemName, fi.Description, fi.Price, fi.FoodType, fi.ImagePath,
           fi.PreparationMinutes, fi.IsAvailable, fi.IsFeatured, fi.DisplayOrder,
           fi.IsActive, fi.IsDeleted, fi.CreatedAt, fi.UpdatedAt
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

DROP PROCEDURE IF EXISTS `sp_FoodItem_GetPublicMenu`$$
CREATE PROCEDURE `sp_FoodItem_GetPublicMenu`(IN p_RestaurantId INT)
BEGIN
    -- Result set 1: Active Categories
    SELECT CategoryId, RestaurantId, CategoryName, Description, DisplayOrder
    FROM FoodCategories
    WHERE RestaurantId = p_RestaurantId AND IsActive = 1 AND IsDeleted = 0
    ORDER BY DisplayOrder, CategoryName;

    -- Result set 2: Active Menu Items (includes unavailable badge state)
    SELECT fi.FoodItemId, fi.RestaurantId, fi.CategoryId, c.CategoryName,
           fi.ItemName, fi.Description, fi.Price, fi.FoodType, fi.ImagePath,
           fi.PreparationMinutes, fi.IsAvailable, fi.IsFeatured, fi.DisplayOrder
    FROM FoodItems fi
    INNER JOIN FoodCategories c ON c.CategoryId = fi.CategoryId AND c.IsActive = 1 AND c.IsDeleted = 0
    WHERE fi.RestaurantId = p_RestaurantId
      AND fi.IsActive = 1
      AND fi.IsDeleted = 0
    ORDER BY c.DisplayOrder, fi.DisplayOrder, fi.ItemName;
END$$

DROP PROCEDURE IF EXISTS `sp_FoodItem_GetById`$$
CREATE PROCEDURE `sp_FoodItem_GetById`(
    IN p_RestaurantId INT,
    IN p_FoodItemId INT
)
BEGIN
    SELECT fi.FoodItemId, fi.RestaurantId, fi.CategoryId, c.CategoryName,
           fi.ItemName, fi.Description, fi.Price, fi.FoodType, fi.ImagePath,
           fi.PreparationMinutes, fi.IsAvailable, fi.IsFeatured, fi.DisplayOrder,
           fi.IsActive, fi.IsDeleted, fi.CreatedAt, fi.UpdatedAt
    FROM FoodItems fi
    INNER JOIN FoodCategories c ON c.CategoryId = fi.CategoryId
    WHERE fi.RestaurantId = p_RestaurantId
      AND fi.FoodItemId = p_FoodItemId
      AND fi.IsDeleted = 0
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_FoodItem_Create`$$
CREATE PROCEDURE `sp_FoodItem_Create`(
    IN p_RestaurantId INT,
    IN p_CategoryId INT,
    IN p_ItemName VARCHAR(150),
    IN p_Description VARCHAR(500),
    IN p_Price DECIMAL(12,2),
    IN p_FoodType TINYINT UNSIGNED,
    IN p_ImagePath VARCHAR(300),
    IN p_PreparationMinutes INT,
    IN p_IsAvailable TINYINT(1),
    IN p_IsFeatured TINYINT(1),
    IN p_DisplayOrder INT,
    IN p_IsActive TINYINT(1),
    OUT p_NewFoodItemId INT
)
BEGIN
    INSERT INTO FoodItems (
        RestaurantId, CategoryId, ItemName, Description, Price, FoodType,
        ImagePath, PreparationMinutes, IsAvailable, IsFeatured, DisplayOrder,
        IsActive, IsDeleted, CreatedAt, UpdatedAt
    )
    VALUES (
        p_RestaurantId, p_CategoryId, p_ItemName, p_Description, p_Price, p_FoodType,
        p_ImagePath, p_PreparationMinutes, p_IsAvailable, p_IsFeatured, p_DisplayOrder,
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
    IN p_PreparationMinutes INT,
    IN p_IsAvailable TINYINT(1),
    IN p_IsFeatured TINYINT(1),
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
        PreparationMinutes = p_PreparationMinutes,
        IsAvailable = p_IsAvailable,
        IsFeatured = p_IsFeatured,
        DisplayOrder = p_DisplayOrder,
        IsActive = p_IsActive,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND FoodItemId = p_FoodItemId
      AND IsDeleted = 0;
END$$

DROP PROCEDURE IF EXISTS `sp_FoodItem_SetAvailability`$$
CREATE PROCEDURE `sp_FoodItem_SetAvailability`(
    IN p_RestaurantId INT,
    IN p_FoodItemId INT,
    IN p_IsAvailable TINYINT(1)
)
BEGIN
    UPDATE FoodItems
    SET IsAvailable = p_IsAvailable, UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId AND FoodItemId = p_FoodItemId AND IsDeleted = 0;
END$$

DROP PROCEDURE IF EXISTS `sp_FoodItem_SoftDelete`$$
CREATE PROCEDURE `sp_FoodItem_SoftDelete`(
    IN p_RestaurantId INT,
    IN p_FoodItemId INT
)
BEGIN
    UPDATE FoodItems
    SET IsDeleted = 1, IsActive = 0, IsAvailable = 0, UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId AND FoodItemId = p_FoodItemId AND IsDeleted = 0;
END$$

-- -----------------------------------------------------------------------------
-- CUSTOMERS & OTP VERIFICATIONS
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_Customer_CreateOrGet`$$
CREATE PROCEDURE `sp_Customer_CreateOrGet`(
    IN p_RestaurantId INT,
    IN p_CustomerName VARCHAR(120),
    IN p_MobileNumber VARCHAR(20),
    IN p_Email VARCHAR(150),
    OUT p_CustomerId BIGINT
)
BEGIN
    DECLARE v_ExistingId BIGINT DEFAULT NULL;

    SELECT CustomerId INTO v_ExistingId
    FROM Customers
    WHERE RestaurantId = p_RestaurantId AND MobileNumber = p_MobileNumber
    LIMIT 1;

    IF v_ExistingId IS NULL THEN
        INSERT INTO Customers (RestaurantId, CustomerName, MobileNumber, Email, CreatedAt, UpdatedAt)
        VALUES (p_RestaurantId, p_CustomerName, p_MobileNumber, NULLIF(p_Email, ''), UTC_TIMESTAMP(3), UTC_TIMESTAMP(3));
        SET p_CustomerId = LAST_INSERT_ID();
    ELSE
        UPDATE Customers
        SET CustomerName = p_CustomerName,
            Email = COALESCE(NULLIF(p_Email, ''), Email),
            UpdatedAt = UTC_TIMESTAMP(3)
        WHERE CustomerId = v_ExistingId;
        SET p_CustomerId = v_ExistingId;
    END IF;
END$$

DROP PROCEDURE IF EXISTS `sp_Customer_SaveOtpVerification`$$
CREATE PROCEDURE `sp_Customer_SaveOtpVerification`(
    IN p_RestaurantId INT,
    IN p_MobileNumber VARCHAR(20),
    IN p_Purpose TINYINT UNSIGNED,
    IN p_OtpHash VARCHAR(128),
    IN p_SessionBindingHash VARCHAR(128),
    IN p_ExpiresAtUtc DATETIME(3),
    IN p_MaxAttempts INT,
    IN p_RequestsInWindow INT,
    IN p_WindowStartedAtUtc DATETIME(3),
    IN p_ClientIpAddress VARCHAR(64),
    OUT p_OtpVerificationId BIGINT
)
BEGIN
    INSERT INTO CustomerOtpVerifications (
        RestaurantId, MobileNumber, Purpose, OtpHash, SessionBindingHash,
        ExpiresAtUtc, AttemptCount, MaxAttempts, IsConsumed, LastSentAtUtc,
        RequestsInWindow, WindowStartedAtUtc, ClientIpAddress, CreatedAt
    )
    VALUES (
        p_RestaurantId, p_MobileNumber, p_Purpose, p_OtpHash, p_SessionBindingHash,
        p_ExpiresAtUtc, 0, p_MaxAttempts, 0, UTC_TIMESTAMP(3),
        p_RequestsInWindow, p_WindowStartedAtUtc, p_ClientIpAddress, UTC_TIMESTAMP(3)
    );
    SET p_OtpVerificationId = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_Customer_GetLatestOtp`$$
CREATE PROCEDURE `sp_Customer_GetLatestOtp`(
    IN p_RestaurantId INT,
    IN p_MobileNumber VARCHAR(20),
    IN p_Purpose TINYINT UNSIGNED
)
BEGIN
    SELECT OtpVerificationId, RestaurantId, MobileNumber, Purpose, OtpHash,
           SessionBindingHash, ExpiresAtUtc, AttemptCount, MaxAttempts,
           IsConsumed, ConsumedAtUtc, LastSentAtUtc, RequestsInWindow,
           WindowStartedAtUtc, ClientIpAddress, CreatedAt
    FROM CustomerOtpVerifications
    WHERE RestaurantId = p_RestaurantId
      AND MobileNumber = p_MobileNumber
      AND Purpose = p_Purpose
    ORDER BY OtpVerificationId DESC
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_Customer_RecordOtpAttempt`$$
CREATE PROCEDURE `sp_Customer_RecordOtpAttempt`(IN p_OtpVerificationId BIGINT)
BEGIN
    UPDATE CustomerOtpVerifications
    SET AttemptCount = AttemptCount + 1
    WHERE OtpVerificationId = p_OtpVerificationId;
END$$

DROP PROCEDURE IF EXISTS `sp_Customer_MarkOtpConsumed`$$
CREATE PROCEDURE `sp_Customer_MarkOtpConsumed`(IN p_OtpVerificationId BIGINT)
BEGIN
    UPDATE CustomerOtpVerifications
    SET IsConsumed = 1,
        ConsumedAtUtc = UTC_TIMESTAMP(3)
    WHERE OtpVerificationId = p_OtpVerificationId;
END$$

-- -----------------------------------------------------------------------------
-- ORDERS (TRANSACTIONAL)
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_Order_Create`$$
CREATE PROCEDURE `sp_Order_Create`(
    IN p_OrderNumber VARCHAR(32),
    IN p_RestaurantId INT,
    IN p_TableId INT,
    IN p_CustomerId BIGINT,
    IN p_TaxRatePercent DECIMAL(5,2),
    IN p_SpecialInstructions VARCHAR(500),
    OUT p_OrderId BIGINT
)
BEGIN
    INSERT INTO Orders (
        OrderNumber, RestaurantId, TableId, CustomerId, Status,
        SubtotalAmount, TaxRatePercent, TaxAmount, GrandTotal,
        SpecialInstructions, OrderedAt, CreatedAt, UpdatedAt
    )
    VALUES (
        p_OrderNumber, p_RestaurantId, p_TableId, p_CustomerId, 1,
        0.00, p_TaxRatePercent, 0.00, 0.00,
        NULLIF(p_SpecialInstructions, ''), UTC_TIMESTAMP(3), UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)
    );
    SET p_OrderId = LAST_INSERT_ID();

    INSERT INTO OrderStatusHistory (OrderId, PreviousStatus, NewStatus, ChangedByAdminUserId, Remarks, ChangedAt)
    VALUES (p_OrderId, NULL, 1, NULL, 'Order placed by customer via QR menu', UTC_TIMESTAMP(3));
END$$

DROP PROCEDURE IF EXISTS `sp_Order_AddItem`$$
CREATE PROCEDURE `sp_Order_AddItem`(
    IN p_OrderId BIGINT,
    IN p_RestaurantId INT,
    IN p_FoodItemId INT,
    IN p_Quantity INT
)
BEGIN
    DECLARE v_ItemName VARCHAR(150);
    DECLARE v_FoodType TINYINT UNSIGNED;
    DECLARE v_Price DECIMAL(12,2);
    DECLARE v_IsAvailable TINYINT(1);
    DECLARE v_IsActive TINYINT(1);
    DECLARE v_LineTotal DECIMAL(12,2);

    SELECT ItemName, FoodType, Price, IsAvailable, IsActive
    INTO v_ItemName, v_FoodType, v_Price, v_IsAvailable, v_IsActive
    FROM FoodItems
    WHERE FoodItemId = p_FoodItemId
      AND RestaurantId = p_RestaurantId
      AND IsDeleted = 0
    FOR UPDATE;

    IF v_ItemName IS NULL OR v_IsActive = 0 OR v_IsAvailable = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ITEM_UNAVAILABLE';
    END IF;

    SET v_LineTotal = ROUND(v_Price * p_Quantity, 2);

    INSERT INTO OrderItems (OrderId, FoodItemId, ItemNameSnapshot, FoodTypeSnapshot, UnitPriceSnapshot, Quantity, LineTotal)
    VALUES (p_OrderId, p_FoodItemId, v_ItemName, v_FoodType, v_Price, p_Quantity, v_LineTotal);
END$$

DROP PROCEDURE IF EXISTS `sp_Order_RecalculateTotals`$$
CREATE PROCEDURE `sp_Order_RecalculateTotals`(
    IN p_OrderId BIGINT,
    OUT p_Subtotal DECIMAL(12,2),
    OUT p_TaxAmount DECIMAL(12,2),
    OUT p_GrandTotal DECIMAL(12,2)
)
BEGIN
    DECLARE v_TaxRate DECIMAL(5,2) DEFAULT 0.00;

    SELECT TaxRatePercent INTO v_TaxRate FROM Orders WHERE OrderId = p_OrderId FOR UPDATE;
    SELECT COALESCE(SUM(LineTotal), 0.00) INTO p_Subtotal FROM OrderItems WHERE OrderId = p_OrderId;

    SET p_TaxAmount = ROUND(p_Subtotal * v_TaxRate / 100.00, 2);
    SET p_GrandTotal = ROUND(p_Subtotal + p_TaxAmount, 2);

    UPDATE Orders
    SET SubtotalAmount = p_Subtotal,
        TaxAmount = p_TaxAmount,
        GrandTotal = p_GrandTotal,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE OrderId = p_OrderId;
END$$

DROP PROCEDURE IF EXISTS `sp_Order_GetById`$$
CREATE PROCEDURE `sp_Order_GetById`(
    IN p_RestaurantId INT,
    IN p_OrderId BIGINT
)
BEGIN
    SELECT o.OrderId, o.OrderNumber, o.RestaurantId, o.TableId,
           t.TableNumber, t.TableLabel,
           o.CustomerId, c.CustomerName, c.MobileNumber AS CustomerMobile, c.Email AS CustomerEmail,
           o.Status, o.SubtotalAmount, o.TaxRatePercent, o.TaxAmount, o.GrandTotal,
           o.SpecialInstructions, o.CancelReason, o.OrderedAt, o.AcceptedAt,
           o.PreparingAt, o.ReadyAt, o.CompletedAt, o.CancelledAt, o.CreatedAt, o.UpdatedAt
    FROM Orders o
    INNER JOIN RestaurantTables t ON t.TableId = o.TableId
    INNER JOIN Customers c ON c.CustomerId = o.CustomerId
    WHERE o.RestaurantId = p_RestaurantId AND o.OrderId = p_OrderId
    LIMIT 1;

    SELECT OrderItemId, OrderId, FoodItemId, ItemNameSnapshot, FoodTypeSnapshot,
           UnitPriceSnapshot, Quantity, LineTotal
    FROM OrderItems
    WHERE OrderId = p_OrderId
    ORDER BY OrderItemId;

    SELECT h.HistoryId, h.OrderId, h.PreviousStatus, h.NewStatus,
           h.ChangedByAdminUserId, COALESCE(u.FullName, 'Customer') AS ChangedByName,
           h.Remarks, h.ChangedAt
    FROM OrderStatusHistory h
    LEFT JOIN AdminUsers u ON u.AdminUserId = h.ChangedByAdminUserId
    WHERE h.OrderId = p_OrderId
    ORDER BY h.ChangedAt ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_Order_GetByNumber`$$
CREATE PROCEDURE `sp_Order_GetByNumber`(
    IN p_RestaurantId INT,
    IN p_OrderNumber VARCHAR(32)
)
BEGIN
    DECLARE v_OrderId BIGINT DEFAULT NULL;
    SELECT OrderId INTO v_OrderId
    FROM Orders
    WHERE RestaurantId = p_RestaurantId AND OrderNumber = p_OrderNumber
    LIMIT 1;

    IF v_OrderId IS NOT NULL THEN
        CALL sp_Order_GetById(p_RestaurantId, v_OrderId);
    END IF;
END$$

DROP PROCEDURE IF EXISTS `sp_Order_GetByStatus`$$
CREATE PROCEDURE `sp_Order_GetByStatus`(
    IN p_RestaurantId INT,
    IN p_Status TINYINT UNSIGNED,
    IN p_SearchTerm VARCHAR(100),
    IN p_PageNumber INT,
    IN p_PageSize INT
)
BEGIN
    DECLARE v_Offset INT;
    SET v_Offset = (GREATEST(p_PageNumber, 1) - 1) * GREATEST(p_PageSize, 1);

    SELECT COUNT(*) AS TotalCount
    FROM Orders o
    INNER JOIN RestaurantTables t ON t.TableId = o.TableId
    INNER JOIN Customers c ON c.CustomerId = o.CustomerId
    WHERE o.RestaurantId = p_RestaurantId
      AND (p_Status IS NULL OR o.Status = p_Status)
      AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
           OR o.OrderNumber LIKE CONCAT('%', p_SearchTerm, '%')
           OR t.TableNumber LIKE CONCAT('%', p_SearchTerm, '%')
           OR c.CustomerName LIKE CONCAT('%', p_SearchTerm, '%')
           OR c.MobileNumber LIKE CONCAT('%', p_SearchTerm, '%'));

    SELECT o.OrderId, o.OrderNumber, o.RestaurantId, o.TableId,
           t.TableNumber, t.TableLabel,
           o.CustomerId, c.CustomerName, c.MobileNumber AS CustomerMobile, c.Email AS CustomerEmail,
           o.Status, o.SubtotalAmount, o.TaxRatePercent, o.TaxAmount, o.GrandTotal,
           o.SpecialInstructions, o.CancelReason, o.OrderedAt, o.AcceptedAt,
           o.PreparingAt, o.ReadyAt, o.CompletedAt, o.CancelledAt, o.CreatedAt, o.UpdatedAt
    FROM Orders o
    INNER JOIN RestaurantTables t ON t.TableId = o.TableId
    INNER JOIN Customers c ON c.CustomerId = o.CustomerId
    WHERE o.RestaurantId = p_RestaurantId
      AND (p_Status IS NULL OR o.Status = p_Status)
      AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
           OR o.OrderNumber LIKE CONCAT('%', p_SearchTerm, '%')
           OR t.TableNumber LIKE CONCAT('%', p_SearchTerm, '%')
           OR c.CustomerName LIKE CONCAT('%', p_SearchTerm, '%')
           OR c.MobileNumber LIKE CONCAT('%', p_SearchTerm, '%'))
    ORDER BY o.OrderedAt DESC
    LIMIT p_PageSize OFFSET v_Offset;

    -- Items for the paged orders (join via derived table matching filter)
    SELECT oi.OrderItemId, oi.OrderId, oi.FoodItemId, oi.ItemNameSnapshot,
           oi.FoodTypeSnapshot, oi.UnitPriceSnapshot, oi.Quantity, oi.LineTotal
    FROM OrderItems oi
    INNER JOIN (
        SELECT o.OrderId
        FROM Orders o
        INNER JOIN RestaurantTables t ON t.TableId = o.TableId
        INNER JOIN Customers c ON c.CustomerId = o.CustomerId
        WHERE o.RestaurantId = p_RestaurantId
          AND (p_Status IS NULL OR o.Status = p_Status)
          AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
               OR o.OrderNumber LIKE CONCAT('%', p_SearchTerm, '%')
               OR t.TableNumber LIKE CONCAT('%', p_SearchTerm, '%')
               OR c.CustomerName LIKE CONCAT('%', p_SearchTerm, '%')
               OR c.MobileNumber LIKE CONCAT('%', p_SearchTerm, '%'))
        ORDER BY o.OrderedAt DESC
        LIMIT p_PageSize OFFSET v_Offset
    ) paged ON paged.OrderId = oi.OrderId
    ORDER BY oi.OrderItemId;
END$$

DROP PROCEDURE IF EXISTS `sp_Order_UpdateStatus`$$
CREATE PROCEDURE `sp_Order_UpdateStatus`(
    IN p_RestaurantId INT,
    IN p_OrderId BIGINT,
    IN p_ExpectedCurrentStatus TINYINT UNSIGNED,
    IN p_NewStatus TINYINT UNSIGNED,
    IN p_AdminUserId INT,
    IN p_Remarks VARCHAR(300),
    OUT p_Updated TINYINT(1)
)
BEGIN
    DECLARE v_CurrentStatus TINYINT UNSIGNED DEFAULT NULL;

    SELECT Status INTO v_CurrentStatus
    FROM Orders
    WHERE RestaurantId = p_RestaurantId AND OrderId = p_OrderId
    FOR UPDATE;

    IF v_CurrentStatus IS NULL OR v_CurrentStatus <> p_ExpectedCurrentStatus THEN
        SET p_Updated = 0;
    ELSE
        UPDATE Orders
        SET Status = p_NewStatus,
            AcceptedAt  = CASE WHEN p_NewStatus = 2 THEN UTC_TIMESTAMP(3) ELSE AcceptedAt END,
            PreparingAt = CASE WHEN p_NewStatus = 3 THEN UTC_TIMESTAMP(3) ELSE PreparingAt END,
            ReadyAt     = CASE WHEN p_NewStatus = 4 THEN UTC_TIMESTAMP(3) ELSE ReadyAt END,
            CompletedAt = CASE WHEN p_NewStatus = 5 THEN UTC_TIMESTAMP(3) ELSE CompletedAt END,
            CancelledAt = CASE WHEN p_NewStatus = 6 THEN UTC_TIMESTAMP(3) ELSE CancelledAt END,
            CancelReason = CASE WHEN p_NewStatus = 6 THEN NULLIF(p_Remarks, '') ELSE CancelReason END,
            UpdatedAt = UTC_TIMESTAMP(3)
        WHERE OrderId = p_OrderId;

        INSERT INTO OrderStatusHistory (OrderId, PreviousStatus, NewStatus, ChangedByAdminUserId, Remarks, ChangedAt)
        VALUES (p_OrderId, v_CurrentStatus, p_NewStatus, p_AdminUserId, NULLIF(p_Remarks, ''), UTC_TIMESTAMP(3));

        SET p_Updated = 1;
    END IF;
END$$

-- -----------------------------------------------------------------------------
-- DASHBOARD SUMMARY (MULTI-RESULT-SET)
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_Dashboard_GetSummary`$$
CREATE PROCEDURE `sp_Dashboard_GetSummary`(
    IN p_RestaurantId INT,
    IN p_TodayStartUtc DATETIME(3),
    IN p_TodayEndUtc DATETIME(3)
)
BEGIN
    -- RS1: KPI summary
    SELECT
        COUNT(CASE WHEN o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc THEN 1 END) AS TotalOrdersToday,
        COALESCE(SUM(CASE WHEN o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc AND o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenueToday,
        COALESCE(SUM(CASE WHEN o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc AND o.Status IN (1,2,3,4) THEN o.GrandTotal ELSE 0.00 END), 0.00) AS PendingPipelineRevenueToday,
        COUNT(CASE WHEN o.Status = 1 THEN 1 END) AS PendingOrders,
        COUNT(CASE WHEN o.Status = 2 THEN 1 END) AS AcceptedOrders,
        COUNT(CASE WHEN o.Status = 3 THEN 1 END) AS PreparingOrders,
        COUNT(CASE WHEN o.Status = 4 THEN 1 END) AS ReadyOrders,
        COUNT(CASE WHEN o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc AND o.Status = 5 THEN 1 END) AS CompletedOrdersToday,
        COUNT(CASE WHEN o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc AND o.Status = 6 THEN 1 END) AS CancelledOrdersToday,
        (SELECT COUNT(*) FROM FoodItems fi WHERE fi.RestaurantId = p_RestaurantId AND fi.IsDeleted = 0 AND fi.IsActive = 1) AS TotalFoodItems,
        (SELECT COUNT(*) FROM RestaurantTables rt WHERE rt.RestaurantId = p_RestaurantId AND rt.IsDeleted = 0 AND rt.IsActive = 1) AS ActiveTables,
        (SELECT MAX(OrderId) FROM Orders WHERE RestaurantId = p_RestaurantId) AS LatestOrderId
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId;

    -- RS2: Hourly orders today (0..23)
    SELECT HOUR(o.OrderedAt) AS HourOfDay, COUNT(*) AS OrderCount,
           COALESCE(SUM(CASE WHEN o.Status <> 6 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS Revenue
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc
    GROUP BY HOUR(o.OrderedAt)
    ORDER BY HourOfDay;

    -- RS3: Daily revenue (last 7 days)
    SELECT DATE(o.OrderedAt) AS OrderDate,
           COUNT(*) AS OrderCount,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue,
           COALESCE(SUM(CASE WHEN o.Status = 6 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CancelledAmount
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= DATE_SUB(p_TodayStartUtc, INTERVAL 6 DAY)
    GROUP BY DATE(o.OrderedAt)
    ORDER BY OrderDate;

    -- RS4: Order status distribution (today)
    SELECT o.Status, COUNT(*) AS StatusCount
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc
    GROUP BY o.Status
    ORDER BY o.Status;

    -- RS5: Top-selling items today
    SELECT oi.FoodItemId, oi.ItemNameSnapshot AS ItemName,
           SUM(oi.Quantity) AS TotalQuantity,
           SUM(oi.LineTotal) AS TotalRevenue
    FROM OrderItems oi
    INNER JOIN Orders o ON o.OrderId = oi.OrderId
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc
      AND o.Status <> 6
    GROUP BY oi.FoodItemId, oi.ItemNameSnapshot
    ORDER BY TotalQuantity DESC, TotalRevenue DESC
    LIMIT 8;

    -- RS6: Monthly revenue (last 12 months)
    SELECT DATE_FORMAT(o.OrderedAt, '%Y-%m') AS YearMonthLabel,
           COUNT(*) AS OrderCount,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= DATE_SUB(p_TodayStartUtc, INTERVAL 11 MONTH)
    GROUP BY DATE_FORMAT(o.OrderedAt, '%Y-%m')
    ORDER BY YearMonthLabel;
END$$

-- -----------------------------------------------------------------------------
-- REPORTS & ANALYTICS (10 Stored Procedures, DECIMAL accuracy)
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_Order_GetDailyReport`$$
CREATE PROCEDURE `sp_Order_GetDailyReport`(
    IN p_RestaurantId INT,
    IN p_ReportDate DATE
)
BEGIN
    SELECT o.OrderId, o.OrderNumber, t.TableNumber, c.CustomerName, c.MobileNumber,
           o.Status, o.SubtotalAmount, o.TaxAmount, o.GrandTotal, o.OrderedAt
    FROM Orders o
    INNER JOIN RestaurantTables t ON t.TableId = o.TableId
    INNER JOIN Customers c ON c.CustomerId = o.CustomerId
    WHERE o.RestaurantId = p_RestaurantId
      AND DATE(o.OrderedAt) = p_ReportDate
    ORDER BY o.OrderedAt DESC;

    SELECT
        COUNT(*) AS TotalOrders,
        COUNT(CASE WHEN Status = 5 THEN 1 END) AS CompletedOrders,
        COUNT(CASE WHEN Status = 6 THEN 1 END) AS CancelledOrders,
        COUNT(CASE WHEN Status IN (1,2,3,4) THEN 1 END) AS ActiveOrders,
        COALESCE(SUM(CASE WHEN Status = 5 THEN GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue,
        COALESCE(SUM(CASE WHEN Status = 6 THEN GrandTotal ELSE 0.00 END), 0.00) AS CancelledValue,
        COALESCE(SUM(CASE WHEN Status IN (1,2,3,4) THEN GrandTotal ELSE 0.00 END), 0.00) AS PendingValue,
        COALESCE(SUM(CASE WHEN Status = 5 THEN TaxAmount ELSE 0.00 END), 0.00) AS TaxCollected
    FROM Orders
    WHERE RestaurantId = p_RestaurantId
      AND DATE(OrderedAt) = p_ReportDate;
END$$

DROP PROCEDURE IF EXISTS `sp_Order_GetDateWiseReport`$$
CREATE PROCEDURE `sp_Order_GetDateWiseReport`(
    IN p_RestaurantId INT,
    IN p_FromDate DATE,
    IN p_ToDate DATE
)
BEGIN
    SELECT DATE(o.OrderedAt) AS ReportDate,
           COUNT(*) AS TotalOrders,
           COUNT(CASE WHEN o.Status = 5 THEN 1 END) AS CompletedOrders,
           COUNT(CASE WHEN o.Status = 6 THEN 1 END) AS CancelledOrders,
           COUNT(CASE WHEN o.Status IN (1,2,3,4) THEN 1 END) AS PendingOrders,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.SubtotalAmount ELSE 0.00 END), 0.00) AS CompletedSubtotal,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.TaxAmount ELSE 0.00 END), 0.00) AS CompletedTax,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue,
           COALESCE(SUM(CASE WHEN o.Status = 6 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CancelledAmount
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND DATE(o.OrderedAt) BETWEEN p_FromDate AND p_ToDate
    GROUP BY DATE(o.OrderedAt)
    ORDER BY ReportDate DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_Order_GetDailyRevenueReport`$$
CREATE PROCEDURE `sp_Order_GetDailyRevenueReport`(
    IN p_RestaurantId INT,
    IN p_FromDate DATE,
    IN p_ToDate DATE
)
BEGIN
    CALL sp_Order_GetDateWiseReport(p_RestaurantId, p_FromDate, p_ToDate);
END$$

DROP PROCEDURE IF EXISTS `sp_Order_GetMonthlyReport`$$
CREATE PROCEDURE `sp_Order_GetMonthlyReport`(
    IN p_RestaurantId INT,
    IN p_Year INT
)
BEGIN
    SELECT YEAR(o.OrderedAt) AS ReportYear,
           MONTH(o.OrderedAt) AS ReportMonth,
           DATE_FORMAT(o.OrderedAt, '%Y-%m') AS PeriodLabel,
           COUNT(*) AS TotalOrders,
           COUNT(CASE WHEN o.Status = 5 THEN 1 END) AS CompletedOrders,
           COUNT(CASE WHEN o.Status = 6 THEN 1 END) AS CancelledOrders,
           COUNT(CASE WHEN o.Status IN (1,2,3,4) THEN 1 END) AS PendingOrders,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.SubtotalAmount ELSE 0.00 END), 0.00) AS CompletedSubtotal,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.TaxAmount ELSE 0.00 END), 0.00) AS CompletedTax,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue,
           COALESCE(SUM(CASE WHEN o.Status = 6 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CancelledAmount
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND YEAR(o.OrderedAt) = p_Year
    GROUP BY YEAR(o.OrderedAt), MONTH(o.OrderedAt), DATE_FORMAT(o.OrderedAt, '%Y-%m')
    ORDER BY ReportMonth ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_Order_GetYearlyReport`$$
CREATE PROCEDURE `sp_Order_GetYearlyReport`(IN p_RestaurantId INT)
BEGIN
    SELECT YEAR(o.OrderedAt) AS ReportYear,
           COUNT(*) AS TotalOrders,
           COUNT(CASE WHEN o.Status = 5 THEN 1 END) AS CompletedOrders,
           COUNT(CASE WHEN o.Status = 6 THEN 1 END) AS CancelledOrders,
           COUNT(CASE WHEN o.Status IN (1,2,3,4) THEN 1 END) AS PendingOrders,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.SubtotalAmount ELSE 0.00 END), 0.00) AS CompletedSubtotal,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.TaxAmount ELSE 0.00 END), 0.00) AS CompletedTax,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue,
           COALESCE(SUM(CASE WHEN o.Status = 6 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CancelledAmount
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
    GROUP BY YEAR(o.OrderedAt)
    ORDER BY ReportYear DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_Order_GetTableWiseReport`$$
CREATE PROCEDURE `sp_Order_GetTableWiseReport`(
    IN p_RestaurantId INT,
    IN p_FromDate DATE,
    IN p_ToDate DATE
)
BEGIN
    SELECT t.TableId, t.TableNumber, t.TableLabel,
           COUNT(o.OrderId) AS TotalOrders,
           COUNT(CASE WHEN o.Status = 5 THEN 1 END) AS CompletedOrders,
           COUNT(CASE WHEN o.Status = 6 THEN 1 END) AS CancelledOrders,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue,
           COALESCE(SUM(CASE WHEN o.Status IN (1,2,3,4) THEN o.GrandTotal ELSE 0.00 END), 0.00) AS PendingRevenue
    FROM RestaurantTables t
    LEFT JOIN Orders o ON o.TableId = t.TableId
                      AND DATE(o.OrderedAt) BETWEEN p_FromDate AND p_ToDate
    WHERE t.RestaurantId = p_RestaurantId AND t.IsDeleted = 0
    GROUP BY t.TableId, t.TableNumber, t.TableLabel
    ORDER BY CompletedRevenue DESC, t.TableNumber;
END$$

DROP PROCEDURE IF EXISTS `sp_Order_GetFoodItemWiseReport`$$
CREATE PROCEDURE `sp_Order_GetFoodItemWiseReport`(
    IN p_RestaurantId INT,
    IN p_FromDate DATE,
    IN p_ToDate DATE
)
BEGIN
    SELECT oi.FoodItemId, oi.ItemNameSnapshot AS ItemName, c.CategoryName,
           oi.FoodTypeSnapshot AS FoodType,
           SUM(CASE WHEN o.Status <> 6 THEN oi.Quantity ELSE 0 END) AS QuantitySold,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN oi.LineTotal ELSE 0.00 END), 0.00) AS CompletedSales,
           COALESCE(SUM(CASE WHEN o.Status IN (1,2,3,4) THEN oi.LineTotal ELSE 0.00 END), 0.00) AS PendingSales,
           SUM(CASE WHEN o.Status = 6 THEN oi.Quantity ELSE 0 END) AS CancelledQuantity
    FROM OrderItems oi
    INNER JOIN Orders o ON o.OrderId = oi.OrderId
    INNER JOIN FoodItems fi ON fi.FoodItemId = oi.FoodItemId
    INNER JOIN FoodCategories c ON c.CategoryId = fi.CategoryId
    WHERE o.RestaurantId = p_RestaurantId
      AND DATE(o.OrderedAt) BETWEEN p_FromDate AND p_ToDate
    GROUP BY oi.FoodItemId, oi.ItemNameSnapshot, c.CategoryName, oi.FoodTypeSnapshot
    ORDER BY CompletedSales DESC, QuantitySold DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_Order_GetCategoryWiseReport`$$
CREATE PROCEDURE `sp_Order_GetCategoryWiseReport`(
    IN p_RestaurantId INT,
    IN p_FromDate DATE,
    IN p_ToDate DATE
)
BEGIN
    SELECT c.CategoryId, c.CategoryName,
           COUNT(DISTINCT o.OrderId) AS OrderCount,
           COALESCE(SUM(CASE WHEN o.Status <> 6 THEN oi.Quantity ELSE 0 END), 0) AS TotalQuantity,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN oi.LineTotal ELSE 0.00 END), 0.00) AS CompletedSales,
           COALESCE(SUM(CASE WHEN o.Status IN (1,2,3,4) THEN oi.LineTotal ELSE 0.00 END), 0.00) AS PendingSales
    FROM FoodCategories c
    LEFT JOIN FoodItems fi ON fi.CategoryId = c.CategoryId
    LEFT JOIN OrderItems oi ON oi.FoodItemId = fi.FoodItemId
    LEFT JOIN Orders o ON o.OrderId = oi.OrderId
                      AND DATE(o.OrderedAt) BETWEEN p_FromDate AND p_ToDate
    WHERE c.RestaurantId = p_RestaurantId AND c.IsDeleted = 0
    GROUP BY c.CategoryId, c.CategoryName
    ORDER BY CompletedSales DESC, c.CategoryName;
END$$

DROP PROCEDURE IF EXISTS `sp_Order_GetCancelledReport`$$
CREATE PROCEDURE `sp_Order_GetCancelledReport`(
    IN p_RestaurantId INT,
    IN p_FromDate DATE,
    IN p_ToDate DATE
)
BEGIN
    SELECT o.OrderId, o.OrderNumber, t.TableNumber, c.CustomerName, c.MobileNumber,
           o.GrandTotal AS CancelledAmount, o.CancelReason, o.OrderedAt, o.CancelledAt
    FROM Orders o
    INNER JOIN RestaurantTables t ON t.TableId = o.TableId
    INNER JOIN Customers c ON c.CustomerId = o.CustomerId
    WHERE o.RestaurantId = p_RestaurantId
      AND o.Status = 6
      AND DATE(o.OrderedAt) BETWEEN p_FromDate AND p_ToDate
    ORDER BY o.CancelledAt DESC, o.OrderedAt DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_Order_GetCustomerWiseReport`$$
CREATE PROCEDURE `sp_Order_GetCustomerWiseReport`(
    IN p_RestaurantId INT,
    IN p_FromDate DATE,
    IN p_ToDate DATE
)
BEGIN
    SELECT c.CustomerId, c.CustomerName, c.MobileNumber, c.Email,
           COUNT(o.OrderId) AS TotalOrders,
           COUNT(CASE WHEN o.Status = 5 THEN 1 END) AS CompletedOrders,
           COUNT(CASE WHEN o.Status = 6 THEN 1 END) AS CancelledOrders,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS TotalSpentCompleted,
           MAX(o.OrderedAt) AS LastOrderAt
    FROM Customers c
    INNER JOIN Orders o ON o.CustomerId = c.CustomerId
    WHERE c.RestaurantId = p_RestaurantId
      AND DATE(o.OrderedAt) BETWEEN p_FromDate AND p_ToDate
    GROUP BY c.CustomerId, c.CustomerName, c.MobileNumber, c.Email
    ORDER BY TotalSpentCompleted DESC, TotalOrders DESC;
END$$

-- -----------------------------------------------------------------------------
-- AUDIT LOGGING
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_AuditLog_Insert`$$
CREATE PROCEDURE `sp_AuditLog_Insert`(
    IN p_RestaurantId INT,
    IN p_AdminUserId INT,
    IN p_ActorType VARCHAR(30),
    IN p_Action VARCHAR(100),
    IN p_EntityType VARCHAR(60),
    IN p_EntityId VARCHAR(64),
    IN p_CorrelationId VARCHAR(64),
    IN p_IpAddress VARCHAR(64),
    IN p_DetailsJson JSON
)
BEGIN
    INSERT INTO AuditLogs (
        RestaurantId, AdminUserId, ActorType, Action, EntityType,
        EntityId, CorrelationId, IpAddress, DetailsJson, CreatedAt
    )
    VALUES (
        p_RestaurantId, p_AdminUserId, p_ActorType, p_Action, p_EntityType,
        p_EntityId, p_CorrelationId, p_IpAddress, p_DetailsJson, UTC_TIMESTAMP(3)
    );
END$$

DELIMITER ;

