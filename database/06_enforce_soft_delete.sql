-- =============================================================================
-- QR-Based Restaurant Food Ordering & Management System
-- Script 06: Enforce 100% Soft Delete Policy (ZERO hard DELETE FROM in any SP)
-- Database: FirstTestDB (MySQL 8.0+)
-- =============================================================================

USE `FirstTestDB`;
SET NAMES utf8mb4;
SET time_zone = '+00:00';

-- 1. Add soft-delete columns to UserRoles (idempotent using stored procedure helper)
DELIMITER $$

DROP PROCEDURE IF EXISTS `sp_Mig06_AddUserRoleSoftDeleteCols`$$
CREATE PROCEDURE `sp_Mig06_AddUserRoleSoftDeleteCols`()
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'UserRoles' AND COLUMN_NAME = 'IsActive'
    ) THEN
        ALTER TABLE `UserRoles` ADD COLUMN `IsActive` TINYINT(1) NOT NULL DEFAULT 1 AFTER `AssignedAt`;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'UserRoles' AND COLUMN_NAME = 'RevokedAtUtc'
    ) THEN
        ALTER TABLE `UserRoles` ADD COLUMN `RevokedAtUtc` DATETIME(3) NULL AFTER `IsActive`;
    END IF;
END$$

CALL `sp_Mig06_AddUserRoleSoftDeleteCols`()$$
DROP PROCEDURE IF EXISTS `sp_Mig06_AddUserRoleSoftDeleteCols`$$

-- 2. Replace sp_Admin_UpdateBySuperAdmin to soft-deactivate old roles instead of DELETE FROM
DROP PROCEDURE IF EXISTS `sp_Admin_UpdateBySuperAdmin`$$
CREATE PROCEDURE `sp_Admin_UpdateBySuperAdmin`(
    IN p_RestaurantId INT,
    IN p_AdminUserId INT,
    IN p_FullName VARCHAR(120),
    IN p_Email VARCHAR(150),
    IN p_RoleName VARCHAR(50),
    IN p_IsActive TINYINT(1)
)
BEGIN
    DECLARE v_RoleId INT DEFAULT NULL;

    SELECT RoleId INTO v_RoleId FROM Roles WHERE RoleName = p_RoleName AND IsActive = 1 LIMIT 1;
    IF v_RoleId IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID_ROLE';
    END IF;

    UPDATE AdminUsers
    SET FullName = TRIM(p_FullName),
        Email = LOWER(TRIM(p_Email)),
        IsActive = p_IsActive,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND AdminUserId = p_AdminUserId
      AND IsDeleted = 0;

    -- Soft-deactivate previous role assignments (NO hard delete)
    UPDATE UserRoles
    SET IsActive = 0, RevokedAtUtc = UTC_TIMESTAMP(3)
    WHERE AdminUserId = p_AdminUserId AND RoleId <> v_RoleId AND IsActive = 1;

    -- Reactivate or insert the requested role assignment
    INSERT INTO UserRoles (AdminUserId, RoleId, AssignedAt, IsActive, RevokedAtUtc)
    VALUES (p_AdminUserId, v_RoleId, UTC_TIMESTAMP(3), 1, NULL)
    ON DUPLICATE KEY UPDATE
        IsActive = 1,
        RevokedAtUtc = NULL,
        AssignedAt = UTC_TIMESTAMP(3);
END$$

-- 3. Ensure all admin lookup procedures only consider active UserRoles rows
DROP PROCEDURE IF EXISTS `sp_Admin_Authenticate`$$
CREATE PROCEDURE `sp_Admin_Authenticate`(IN p_UsernameOrEmail VARCHAR(150))
BEGIN
    SELECT u.AdminUserId, u.RestaurantId, u.Username, u.Email, u.FullName, u.PasswordHash,
           u.FailedLoginAttempts, u.LockoutEndUtc, u.LastLoginAt, u.IsActive, u.IsDeleted,
           u.CreatedAt, u.UpdatedAt,
           COALESCE(r.RoleName, 'Admin') AS RoleName
    FROM AdminUsers u
    LEFT JOIN UserRoles ur ON ur.AdminUserId = u.AdminUserId AND ur.IsActive = 1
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
    LEFT JOIN UserRoles ur ON ur.AdminUserId = u.AdminUserId AND ur.IsActive = 1
    LEFT JOIN Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1
    WHERE u.AdminUserId = p_AdminUserId AND u.IsDeleted = 0
    ORDER BY CASE WHEN r.RoleName = 'SuperAdmin' THEN 0 ELSE 1 END
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_Admin_GetByEmail`$$
CREATE PROCEDURE `sp_Admin_GetByEmail`(IN p_Email VARCHAR(150))
BEGIN
    SELECT u.AdminUserId, u.RestaurantId, u.Username, u.Email, u.FullName, u.PasswordHash,
           u.FailedLoginAttempts, u.LockoutEndUtc, u.LastLoginAt, u.IsActive, u.IsDeleted,
           u.CreatedAt, u.UpdatedAt,
           COALESCE(r.RoleName, 'Admin') AS RoleName
    FROM AdminUsers u
    LEFT JOIN UserRoles ur ON ur.AdminUserId = u.AdminUserId AND ur.IsActive = 1
    LEFT JOIN Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1
    WHERE LOWER(u.Email) = LOWER(p_Email)
      AND u.IsDeleted = 0
    ORDER BY CASE WHEN r.RoleName = 'SuperAdmin' THEN 0 ELSE 1 END
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_Admin_GetAllByRestaurant`$$
CREATE PROCEDURE `sp_Admin_GetAllByRestaurant`(IN p_RestaurantId INT)
BEGIN
    SELECT u.AdminUserId, u.RestaurantId, u.Username, u.Email, u.FullName,
           COALESCE(r.RoleName, 'Admin') AS RoleName,
           u.FailedLoginAttempts, u.LockoutEndUtc, u.LastLoginAt,
           u.IsActive, u.CreatedAt, u.UpdatedAt
    FROM AdminUsers u
    LEFT JOIN UserRoles ur ON ur.AdminUserId = u.AdminUserId AND ur.IsActive = 1
    LEFT JOIN Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1
    WHERE u.RestaurantId = p_RestaurantId
      AND u.IsDeleted = 0
    ORDER BY CASE WHEN r.RoleName = 'SuperAdmin' THEN 0 ELSE 1 END, u.FullName;
END$$

DROP PROCEDURE IF EXISTS `sp_RefreshToken_GetByHash`$$
CREATE PROCEDURE `sp_RefreshToken_GetByHash`(IN p_TokenHash VARCHAR(128))
BEGIN
    SELECT rt.RefreshTokenId, rt.AdminUserId, rt.TokenHash, rt.ExpiresAtUtc, rt.IsRevoked,
           rt.RevokedAtUtc, u.RestaurantId, u.Username, u.FullName, u.IsActive,
           COALESCE(r.RoleName, 'Admin') AS RoleName
    FROM RefreshTokens rt
    INNER JOIN AdminUsers u ON u.AdminUserId = rt.AdminUserId AND u.IsDeleted = 0
    LEFT JOIN UserRoles ur ON ur.AdminUserId = u.AdminUserId AND ur.IsActive = 1
    LEFT JOIN Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1
    WHERE rt.TokenHash = p_TokenHash
    ORDER BY CASE WHEN r.RoleName = 'SuperAdmin' THEN 0 ELSE 1 END
    LIMIT 1;
END$$

-- 4. Soft-delete procedure for RestaurantTables (revokes QR codes cleanly; never removes history)
DROP PROCEDURE IF EXISTS `sp_Table_SoftDelete`$$
CREATE PROCEDURE `sp_Table_SoftDelete`(
    IN p_RestaurantId INT,
    IN p_TableId INT
)
BEGIN
    UPDATE RestaurantTables
    SET IsDeleted = 1, IsActive = 0, UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId AND TableId = p_TableId AND IsDeleted = 0;

    UPDATE TableQrCodes
    SET IsActive = 0, RevokedAt = UTC_TIMESTAMP(3)
    WHERE TableId = p_TableId AND IsActive = 1;
END$$

DELIMITER ;

