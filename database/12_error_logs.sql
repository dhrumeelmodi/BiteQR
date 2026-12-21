-- =============================================================================
-- Migration 12: Persistent Application Error Logs Table & Stored Procedures
-- Database: FirstTestDB (MySQL 8.0+)
--   1. Creates ErrorLogs table capturing full diagnostic context.
--   2. Creates sp_ErrorLog_Insert, sp_ErrorLog_GetPaged, sp_ErrorLog_GetById.
-- =============================================================================

USE `FirstTestDB`;
SET NAMES utf8mb4;
SET time_zone = '+00:00';

CREATE TABLE IF NOT EXISTS `ErrorLogs` (
    `ErrorLogId` BIGINT NOT NULL AUTO_INCREMENT,
    `CorrelationId` VARCHAR(64) NULL,
    `SourceApp` VARCHAR(30) NOT NULL DEFAULT 'Bite.API',
    `Environment` VARCHAR(30) NULL,
    `Severity` VARCHAR(20) NOT NULL DEFAULT 'Error',
    `ErrorCode` VARCHAR(50) NULL,
    `RestaurantId` INT NULL,
    `AdminUserId` INT NULL,
    `Username` VARCHAR(100) NULL,
    `HttpMethod` VARCHAR(10) NULL,
    `RequestPath` VARCHAR(500) NULL,
    `QueryString` VARCHAR(500) NULL,
    `StatusCode` INT NULL,
    `ControllerName` VARCHAR(100) NULL,
    `ActionName` VARCHAR(100) NULL,
    `ExceptionType` VARCHAR(250) NOT NULL,
    `Message` VARCHAR(2000) NOT NULL,
    `InnerExceptionType` VARCHAR(250) NULL,
    `InnerExceptionMessage` VARCHAR(2000) NULL,
    `StackTrace` LONGTEXT NULL,
    `RequestBody` TEXT NULL,
    `HeadersJson` TEXT NULL,
    `IpAddress` VARCHAR(64) NULL,
    `UserAgent` VARCHAR(500) NULL,
    `MachineName` VARCHAR(100) NULL,
    `AdditionalDataJson` JSON NULL,
    `CreatedAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`ErrorLogId`),
    KEY `IX_ErrorLogs_CreatedAt` (`CreatedAt`),
    KEY `IX_ErrorLogs_CorrelationId` (`CorrelationId`),
    KEY `IX_ErrorLogs_SourceApp_Severity` (`SourceApp`, `Severity`),
    KEY `IX_ErrorLogs_RestaurantId` (`RestaurantId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

DELIMITER $$

DROP PROCEDURE IF EXISTS `sp_ErrorLog_Insert`$$
CREATE PROCEDURE `sp_ErrorLog_Insert`(
    IN p_CorrelationId VARCHAR(64),
    IN p_SourceApp VARCHAR(30),
    IN p_Environment VARCHAR(30),
    IN p_Severity VARCHAR(20),
    IN p_ErrorCode VARCHAR(50),
    IN p_RestaurantId INT,
    IN p_AdminUserId INT,
    IN p_Username VARCHAR(100),
    IN p_HttpMethod VARCHAR(10),
    IN p_RequestPath VARCHAR(500),
    IN p_QueryString VARCHAR(500),
    IN p_StatusCode INT,
    IN p_ControllerName VARCHAR(100),
    IN p_ActionName VARCHAR(100),
    IN p_ExceptionType VARCHAR(250),
    IN p_Message VARCHAR(2000),
    IN p_InnerExceptionType VARCHAR(250),
    IN p_InnerExceptionMessage VARCHAR(2000),
    IN p_StackTrace LONGTEXT,
    IN p_RequestBody TEXT,
    IN p_HeadersJson TEXT,
    IN p_IpAddress VARCHAR(64),
    IN p_UserAgent VARCHAR(500),
    IN p_MachineName VARCHAR(100),
    IN p_AdditionalDataJson JSON,
    OUT p_NewErrorLogId BIGINT
)
BEGIN
    INSERT INTO `ErrorLogs` (
        `CorrelationId`, `SourceApp`, `Environment`, `Severity`, `ErrorCode`,
        `RestaurantId`, `AdminUserId`, `Username`,
        `HttpMethod`, `RequestPath`, `QueryString`, `StatusCode`,
        `ControllerName`, `ActionName`,
        `ExceptionType`, `Message`, `InnerExceptionType`, `InnerExceptionMessage`,
        `StackTrace`, `RequestBody`, `HeadersJson`,
        `IpAddress`, `UserAgent`, `MachineName`, `AdditionalDataJson`,
        `CreatedAt`
    )
    VALUES (
        LEFT(NULLIF(p_CorrelationId, ''), 64),
        LEFT(COALESCE(NULLIF(p_SourceApp, ''), 'Bite.API'), 30),
        LEFT(NULLIF(p_Environment, ''), 30),
        LEFT(COALESCE(NULLIF(p_Severity, ''), 'Error'), 20),
        LEFT(NULLIF(p_ErrorCode, ''), 50),
        p_RestaurantId,
        p_AdminUserId,
        LEFT(NULLIF(p_Username, ''), 100),
        LEFT(NULLIF(p_HttpMethod, ''), 10),
        LEFT(NULLIF(p_RequestPath, ''), 500),
        LEFT(NULLIF(p_QueryString, ''), 500),
        p_StatusCode,
        LEFT(NULLIF(p_ControllerName, ''), 100),
        LEFT(NULLIF(p_ActionName, ''), 100),
        LEFT(COALESCE(NULLIF(p_ExceptionType, ''), 'System.Exception'), 250),
        LEFT(COALESCE(NULLIF(p_Message, ''), 'Unhandled error'), 2000),
        LEFT(NULLIF(p_InnerExceptionType, ''), 250),
        LEFT(NULLIF(p_InnerExceptionMessage, ''), 2000),
        p_StackTrace,
        p_RequestBody,
        p_HeadersJson,
        LEFT(NULLIF(p_IpAddress, ''), 64),
        LEFT(NULLIF(p_UserAgent, ''), 500),
        LEFT(NULLIF(p_MachineName, ''), 100),
        p_AdditionalDataJson,
        UTC_TIMESTAMP(3)
    );

    SET p_NewErrorLogId = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_ErrorLog_GetPaged`$$
CREATE PROCEDURE `sp_ErrorLog_GetPaged`(
    IN p_RestaurantId INT,
    IN p_SourceApp VARCHAR(30),
    IN p_Severity VARCHAR(20),
    IN p_SearchTerm VARCHAR(100),
    IN p_FromDate DATE,
    IN p_ToDate DATE,
    IN p_PageNumber INT,
    IN p_PageSize INT
)
BEGIN
    DECLARE v_Offset INT;
    DECLARE v_SafePageSize INT;
    SET v_SafePageSize = LEAST(GREATEST(COALESCE(p_PageSize, 25), 1), 200);
    SET v_Offset = (GREATEST(COALESCE(p_PageNumber, 1), 1) - 1) * v_SafePageSize;

    -- RS1: Total count
    SELECT COUNT(*) AS TotalCount
    FROM `ErrorLogs` e
    WHERE (p_RestaurantId IS NULL OR e.RestaurantId = p_RestaurantId OR e.RestaurantId IS NULL)
      AND (p_SourceApp IS NULL OR p_SourceApp = '' OR e.SourceApp = p_SourceApp)
      AND (p_Severity IS NULL OR p_Severity = '' OR e.Severity = p_Severity)
      AND (p_FromDate IS NULL OR DATE(e.CreatedAt) >= p_FromDate)
      AND (p_ToDate IS NULL OR DATE(e.CreatedAt) <= p_ToDate)
      AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
           OR COALESCE(e.CorrelationId, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR e.ExceptionType LIKE CONCAT('%', p_SearchTerm, '%')
           OR e.Message LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(e.RequestPath, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(e.Username, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(e.ErrorCode, '') LIKE CONCAT('%', p_SearchTerm, '%'));

    -- RS2: Paged summary rows
    SELECT e.ErrorLogId, e.CorrelationId, e.SourceApp, e.Environment, e.Severity, e.ErrorCode,
           e.RestaurantId, e.AdminUserId, e.Username,
           e.HttpMethod, e.RequestPath, e.QueryString, e.StatusCode,
           e.ControllerName, e.ActionName,
           e.ExceptionType, e.Message, e.InnerExceptionType, e.InnerExceptionMessage,
           e.IpAddress, e.UserAgent, e.MachineName, e.CreatedAt
    FROM `ErrorLogs` e
    WHERE (p_RestaurantId IS NULL OR e.RestaurantId = p_RestaurantId OR e.RestaurantId IS NULL)
      AND (p_SourceApp IS NULL OR p_SourceApp = '' OR e.SourceApp = p_SourceApp)
      AND (p_Severity IS NULL OR p_Severity = '' OR e.Severity = p_Severity)
      AND (p_FromDate IS NULL OR DATE(e.CreatedAt) >= p_FromDate)
      AND (p_ToDate IS NULL OR DATE(e.CreatedAt) <= p_ToDate)
      AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
           OR COALESCE(e.CorrelationId, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR e.ExceptionType LIKE CONCAT('%', p_SearchTerm, '%')
           OR e.Message LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(e.RequestPath, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(e.Username, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(e.ErrorCode, '') LIKE CONCAT('%', p_SearchTerm, '%'))
    ORDER BY e.CreatedAt DESC, e.ErrorLogId DESC
    LIMIT v_SafePageSize OFFSET v_Offset;
END$$

DROP PROCEDURE IF EXISTS `sp_ErrorLog_GetById`$$
CREATE PROCEDURE `sp_ErrorLog_GetById`(
    IN p_ErrorLogId BIGINT
)
BEGIN
    SELECT e.ErrorLogId, e.CorrelationId, e.SourceApp, e.Environment, e.Severity, e.ErrorCode,
           e.RestaurantId, e.AdminUserId, e.Username,
           e.HttpMethod, e.RequestPath, e.QueryString, e.StatusCode,
           e.ControllerName, e.ActionName,
           e.ExceptionType, e.Message, e.InnerExceptionType, e.InnerExceptionMessage,
           e.StackTrace, e.RequestBody, e.HeadersJson,
           e.IpAddress, e.UserAgent, e.MachineName, e.AdditionalDataJson, e.CreatedAt
    FROM `ErrorLogs` e
    WHERE e.ErrorLogId = p_ErrorLogId
    LIMIT 1;
END$$

DELIMITER ;

