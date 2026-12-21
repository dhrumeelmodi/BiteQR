-- =============================================================================
-- QR-Based Restaurant Food Ordering & Management System
-- Script 04: Account Management, Admin Email OTP (Forgot Password) & Branding
-- Database: FirstTestDB (MySQL 8.0+)
-- Safe to run multiple times (uses IF NOT EXISTS / DROP PROCEDURE IF EXISTS)
-- =============================================================================

USE `FirstTestDB`;
SET NAMES utf8mb4;
SET time_zone = '+00:00';

-- 1. New table: AdminOtpVerifications (Hash-only Email OTP for Forgot Password)
CREATE TABLE IF NOT EXISTS `AdminOtpVerifications` (
    `AdminOtpId`          BIGINT           NOT NULL AUTO_INCREMENT,
    `RestaurantId`        INT              NULL,
    `AdminUserId`         INT              NOT NULL,
    `Email`               VARCHAR(150)     NOT NULL,
    `Purpose`             TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT '1=PasswordReset',
    `OtpHash`             VARCHAR(128)     NOT NULL,
    `SessionBindingHash`  VARCHAR(128)     NOT NULL,
    `ExpiresAtUtc`        DATETIME(3)      NOT NULL,
    `AttemptCount`        INT              NOT NULL DEFAULT 0,
    `MaxAttempts`         INT              NOT NULL DEFAULT 5,
    `IsConsumed`          TINYINT(1)       NOT NULL DEFAULT 0,
    `ConsumedAtUtc`       DATETIME(3)      NULL,
    `LastSentAtUtc`       DATETIME(3)      NOT NULL,
    `RequestsInWindow`    INT              NOT NULL DEFAULT 1,
    `WindowStartedAtUtc`  DATETIME(3)      NOT NULL,
    `ClientIpAddress`     VARCHAR(64)      NULL,
    `CreatedAt`           DATETIME(3)      NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`AdminOtpId`),
    KEY `IX_AdminOtp_Lookup` (`Email`, `Purpose`, `AdminOtpId`),
    KEY `IX_AdminOtp_User` (`AdminUserId`),
    KEY `IX_AdminOtp_Expires` (`ExpiresAtUtc`),
    CONSTRAINT `FK_AdminOtp_AdminUsers` FOREIGN KEY (`AdminUserId`)
        REFERENCES `AdminUsers` (`AdminUserId`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

DELIMITER $$

-- -----------------------------------------------------------------------------
-- RESTAURANT BRANDING UPDATE
-- -----------------------------------------------------------------------------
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
    IN p_CurrencyCode VARCHAR(10)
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
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId AND IsActive = 1;
END$$

-- -----------------------------------------------------------------------------
-- ADMIN LIST, PROFILE & TEAM MANAGEMENT
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_Admin_GetAllByRestaurant`$$
CREATE PROCEDURE `sp_Admin_GetAllByRestaurant`(IN p_RestaurantId INT)
BEGIN
    SELECT u.AdminUserId, u.RestaurantId, u.Username, u.Email, u.FullName,
           COALESCE(r.RoleName, 'Admin') AS RoleName,
           u.FailedLoginAttempts, u.LockoutEndUtc, u.LastLoginAt,
           u.IsActive, u.CreatedAt, u.UpdatedAt
    FROM AdminUsers u
    LEFT JOIN UserRoles ur ON ur.AdminUserId = u.AdminUserId
    LEFT JOIN Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1
    WHERE u.RestaurantId = p_RestaurantId
      AND u.IsDeleted = 0
    ORDER BY CASE WHEN r.RoleName = 'SuperAdmin' THEN 0 ELSE 1 END, u.FullName;
END$$

DROP PROCEDURE IF EXISTS `sp_Admin_GetByEmail`$$
CREATE PROCEDURE `sp_Admin_GetByEmail`(IN p_Email VARCHAR(150))
BEGIN
    SELECT u.AdminUserId, u.RestaurantId, u.Username, u.Email, u.FullName, u.PasswordHash,
           u.FailedLoginAttempts, u.LockoutEndUtc, u.LastLoginAt, u.IsActive, u.IsDeleted,
           u.CreatedAt, u.UpdatedAt,
           COALESCE(r.RoleName, 'Admin') AS RoleName
    FROM AdminUsers u
    LEFT JOIN UserRoles ur ON ur.AdminUserId = u.AdminUserId
    LEFT JOIN Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1
    WHERE LOWER(u.Email) = LOWER(p_Email)
      AND u.IsDeleted = 0
    ORDER BY CASE WHEN r.RoleName = 'SuperAdmin' THEN 0 ELSE 1 END
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_Admin_Create`$$
CREATE PROCEDURE `sp_Admin_Create`(
    IN p_RestaurantId INT,
    IN p_Username VARCHAR(80),
    IN p_Email VARCHAR(150),
    IN p_FullName VARCHAR(120),
    IN p_PasswordHash VARCHAR(350),
    IN p_RoleName VARCHAR(50),
    OUT p_NewAdminUserId INT
)
BEGIN
    DECLARE v_RoleId INT DEFAULT NULL;

    SELECT RoleId INTO v_RoleId FROM Roles WHERE RoleName = p_RoleName AND IsActive = 1 LIMIT 1;
    IF v_RoleId IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID_ROLE';
    END IF;

    INSERT INTO AdminUsers (
        RestaurantId, Username, Email, FullName, PasswordHash,
        FailedLoginAttempts, IsActive, IsDeleted, CreatedAt, UpdatedAt
    )
    VALUES (
        p_RestaurantId, LOWER(TRIM(p_Username)), LOWER(TRIM(p_Email)), TRIM(p_FullName),
        p_PasswordHash, 0, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)
    );
    SET p_NewAdminUserId = LAST_INSERT_ID();

    INSERT INTO UserRoles (AdminUserId, RoleId, AssignedAt)
    VALUES (p_NewAdminUserId, v_RoleId, UTC_TIMESTAMP(3));
END$$

DROP PROCEDURE IF EXISTS `sp_Admin_UpdateProfile`$$
CREATE PROCEDURE `sp_Admin_UpdateProfile`(
    IN p_RestaurantId INT,
    IN p_AdminUserId INT,
    IN p_FullName VARCHAR(120),
    IN p_Email VARCHAR(150)
)
BEGIN
    UPDATE AdminUsers
    SET FullName = TRIM(p_FullName),
        Email = LOWER(TRIM(p_Email)),
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND AdminUserId = p_AdminUserId
      AND IsDeleted = 0;
END$$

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

    DELETE FROM UserRoles WHERE AdminUserId = p_AdminUserId;
    INSERT INTO UserRoles (AdminUserId, RoleId, AssignedAt)
    VALUES (p_AdminUserId, v_RoleId, UTC_TIMESTAMP(3));
END$$

DROP PROCEDURE IF EXISTS `sp_Admin_SetActive`$$
CREATE PROCEDURE `sp_Admin_SetActive`(
    IN p_RestaurantId INT,
    IN p_AdminUserId INT,
    IN p_IsActive TINYINT(1)
)
BEGIN
    UPDATE AdminUsers
    SET IsActive = p_IsActive,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND AdminUserId = p_AdminUserId
      AND IsDeleted = 0;
END$$

DROP PROCEDURE IF EXISTS `sp_Admin_UnlockAccount`$$
CREATE PROCEDURE `sp_Admin_UnlockAccount`(
    IN p_RestaurantId INT,
    IN p_AdminUserId INT
)
BEGIN
    UPDATE AdminUsers
    SET FailedLoginAttempts = 0,
        LockoutEndUtc = NULL,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND AdminUserId = p_AdminUserId
      AND IsDeleted = 0;
END$$

DROP PROCEDURE IF EXISTS `sp_Admin_SoftDelete`$$
CREATE PROCEDURE `sp_Admin_SoftDelete`(
    IN p_RestaurantId INT,
    IN p_AdminUserId INT
)
BEGIN
    UPDATE AdminUsers
    SET IsDeleted = 1,
        IsActive = 0,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND AdminUserId = p_AdminUserId
      AND IsDeleted = 0;

    UPDATE RefreshTokens
    SET IsRevoked = 1, RevokedAtUtc = UTC_TIMESTAMP(3)
    WHERE AdminUserId = p_AdminUserId AND IsRevoked = 0;
END$$

DROP PROCEDURE IF EXISTS `sp_Admin_RevokeAllRefreshTokens`$$
CREATE PROCEDURE `sp_Admin_RevokeAllRefreshTokens`(IN p_AdminUserId INT)
BEGIN
    UPDATE RefreshTokens
    SET IsRevoked = 1, RevokedAtUtc = UTC_TIMESTAMP(3)
    WHERE AdminUserId = p_AdminUserId AND IsRevoked = 0;
END$$

-- -----------------------------------------------------------------------------
-- ADMIN EMAIL OTP (FORGOT PASSWORD)
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_AdminOtp_Save`$$
CREATE PROCEDURE `sp_AdminOtp_Save`(
    IN p_RestaurantId INT,
    IN p_AdminUserId INT,
    IN p_Email VARCHAR(150),
    IN p_Purpose TINYINT UNSIGNED,
    IN p_OtpHash VARCHAR(128),
    IN p_SessionBindingHash VARCHAR(128),
    IN p_ExpiresAtUtc DATETIME(3),
    IN p_MaxAttempts INT,
    IN p_RequestsInWindow INT,
    IN p_WindowStartedAtUtc DATETIME(3),
    IN p_ClientIpAddress VARCHAR(64),
    OUT p_AdminOtpId BIGINT
)
BEGIN
    INSERT INTO AdminOtpVerifications (
        RestaurantId, AdminUserId, Email, Purpose, OtpHash, SessionBindingHash,
        ExpiresAtUtc, AttemptCount, MaxAttempts, IsConsumed, LastSentAtUtc,
        RequestsInWindow, WindowStartedAtUtc, ClientIpAddress, CreatedAt
    )
    VALUES (
        p_RestaurantId, p_AdminUserId, LOWER(TRIM(p_Email)), p_Purpose, p_OtpHash, p_SessionBindingHash,
        p_ExpiresAtUtc, 0, p_MaxAttempts, 0, UTC_TIMESTAMP(3),
        p_RequestsInWindow, p_WindowStartedAtUtc, p_ClientIpAddress, UTC_TIMESTAMP(3)
    );
    SET p_AdminOtpId = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_AdminOtp_GetLatest`$$
CREATE PROCEDURE `sp_AdminOtp_GetLatest`(
    IN p_Email VARCHAR(150),
    IN p_Purpose TINYINT UNSIGNED
)
BEGIN
    SELECT AdminOtpId, RestaurantId, AdminUserId, Email, Purpose, OtpHash,
           SessionBindingHash, ExpiresAtUtc, AttemptCount, MaxAttempts,
           IsConsumed, ConsumedAtUtc, LastSentAtUtc, RequestsInWindow,
           WindowStartedAtUtc, ClientIpAddress, CreatedAt
    FROM AdminOtpVerifications
    WHERE LOWER(Email) = LOWER(TRIM(p_Email))
      AND Purpose = p_Purpose
    ORDER BY AdminOtpId DESC
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_AdminOtp_RecordAttempt`$$
CREATE PROCEDURE `sp_AdminOtp_RecordAttempt`(IN p_AdminOtpId BIGINT)
BEGIN
    UPDATE AdminOtpVerifications
    SET AttemptCount = AttemptCount + 1
    WHERE AdminOtpId = p_AdminOtpId;
END$$

DROP PROCEDURE IF EXISTS `sp_AdminOtp_MarkConsumed`$$
CREATE PROCEDURE `sp_AdminOtp_MarkConsumed`(IN p_AdminOtpId BIGINT)
BEGIN
    UPDATE AdminOtpVerifications
    SET IsConsumed = 1,
        ConsumedAtUtc = UTC_TIMESTAMP(3)
    WHERE AdminOtpId = p_AdminOtpId;
END$$

DELIMITER ;

