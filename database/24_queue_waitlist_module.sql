-- =============================================================================
-- Migration 24: Cafe Door Queue / Waitlist QR Module
-- Database: FirstTestDB (MySQL 8.0+)
--   1. Creates `queueentries` table for walk-in guest waitlist tracking.
--   2. Creates stored procedures:
--        - sp_Queue_Join
--        - sp_Queue_GetByCode
--        - sp_Queue_GetTodaySummary
--        - sp_Queue_GetTodayList
--        - sp_Queue_UpdateStatus
-- =============================================================================

USE `FirstTestDB`;
SET NAMES utf8mb4;
SET time_zone = '+00:00';

CREATE TABLE IF NOT EXISTS `queueentries` (
    `QueueEntryId`         BIGINT            NOT NULL AUTO_INCREMENT,
    `RestaurantId`         INT               NOT NULL,
    `QueueDate`            DATE              NOT NULL COMMENT 'IST calendar date so TokenNumber resets daily at 1',
    `TokenNumber`          INT               NOT NULL,
    `QueueCode`            VARCHAR(32)       NOT NULL,
    `CustomerName`         VARCHAR(120)      NOT NULL,
    `MobileNumber`         VARCHAR(20)       NOT NULL,
    `GuestCount`           INT               NOT NULL,
    `Notes`                VARCHAR(250)      NULL,
    `Status`               TINYINT UNSIGNED  NOT NULL DEFAULT 1 COMMENT '1=Waiting,2=Called,3=Seated,4=Cancelled,5=NoShow',
    `JoinedAt`             DATETIME(3)       NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `CalledAt`             DATETIME(3)       NULL,
    `SeatedAt`             DATETIME(3)       NULL,
    `CancelledAt`          DATETIME(3)       NULL,
    `UpdatedByAdminUserId` INT               NULL,
    `UpdatedAt`            DATETIME(3)       NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`QueueEntryId`),
    UNIQUE KEY `UQ_QueueEntries_QueueCode` (`QueueCode`),
    KEY `IX_QueueEntries_Rest_Date_Status` (`RestaurantId`, `QueueDate`, `Status`),
    KEY `IX_QueueEntries_Rest_Date_Token` (`RestaurantId`, `QueueDate`, `TokenNumber`),
    CONSTRAINT `FK_QueueEntries_Restaurants` FOREIGN KEY (`RestaurantId`) REFERENCES `restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT `FK_QueueEntries_AdminUsers` FOREIGN KEY (`UpdatedByAdminUserId`) REFERENCES `adminusers` (`AdminUserId`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

DELIMITER $$

DROP PROCEDURE IF EXISTS `sp_Queue_Join`$$
CREATE PROCEDURE `sp_Queue_Join`(
    IN  p_RestaurantId  INT,
    IN  p_QueueDate     DATE,
    IN  p_CustomerName  VARCHAR(120),
    IN  p_MobileNumber  VARCHAR(20),
    IN  p_GuestCount    INT,
    IN  p_Notes         VARCHAR(250),
    OUT p_QueueEntryId  BIGINT,
    OUT p_TokenNumber   INT,
    OUT p_QueueCode     VARCHAR(32)
)
BEGIN
    DECLARE v_NextToken INT DEFAULT 1;
    DECLARE v_DateCompact VARCHAR(8);

    SELECT COALESCE(MAX(TokenNumber), 0) + 1
    INTO v_NextToken
    FROM `queueentries`
    WHERE `RestaurantId` = p_RestaurantId
      AND `QueueDate` = p_QueueDate
    FOR UPDATE;

    SET v_DateCompact = DATE_FORMAT(p_QueueDate, '%Y%m%d');
    SET p_TokenNumber = v_NextToken;
    SET p_QueueCode = CONCAT('Q-', v_DateCompact, '-', LPAD(v_NextToken, 3, '0'));

    INSERT INTO `queueentries` (
        `RestaurantId`, `QueueDate`, `TokenNumber`, `QueueCode`,
        `CustomerName`, `MobileNumber`, `GuestCount`, `Notes`,
        `Status`, `JoinedAt`, `UpdatedAt`
    )
    VALUES (
        p_RestaurantId, p_QueueDate, p_TokenNumber, p_QueueCode,
        p_CustomerName, p_MobileNumber, p_GuestCount, NULLIF(TRIM(p_Notes), ''),
        1, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)
    );

    SET p_QueueEntryId = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_Queue_GetByCode`$$
CREATE PROCEDURE `sp_Queue_GetByCode`(
    IN p_RestaurantId INT,
    IN p_QueueCode    VARCHAR(32)
)
BEGIN
    DECLARE v_QueueDate DATE DEFAULT NULL;
    DECLARE v_Token INT DEFAULT 0;
    DECLARE v_Status TINYINT UNSIGNED DEFAULT 0;

    SELECT `QueueDate`, `TokenNumber`, `Status`
    INTO v_QueueDate, v_Token, v_Status
    FROM `queueentries`
    WHERE `RestaurantId` = p_RestaurantId
      AND `QueueCode` = p_QueueCode
    LIMIT 1;

    SELECT q.`QueueEntryId`, q.`RestaurantId`, q.`QueueDate`, q.`TokenNumber`, q.`QueueCode`,
           q.`CustomerName`, q.`MobileNumber`, q.`GuestCount`, q.`Notes`, q.`Status`,
           q.`JoinedAt`, q.`CalledAt`, q.`SeatedAt`, q.`CancelledAt`, q.`UpdatedAt`,
           r.`Name` AS RestaurantName, r.`LogoPath`, r.`Phone` AS RestaurantPhone,
           CASE WHEN v_Status IN (1, 2) THEN (
               SELECT COUNT(*) FROM `queueentries` a
               WHERE a.`RestaurantId` = p_RestaurantId
                 AND a.`QueueDate` = v_QueueDate
                 AND a.`Status` IN (1, 2)
                 AND a.`TokenNumber` < v_Token
           ) ELSE 0 END AS PartiesAhead,
           CASE WHEN v_Status IN (1, 2) THEN (
               SELECT COALESCE(SUM(a.`GuestCount`), 0) FROM `queueentries` a
               WHERE a.`RestaurantId` = p_RestaurantId
                 AND a.`QueueDate` = v_QueueDate
                 AND a.`Status` IN (1, 2)
                 AND a.`TokenNumber` < v_Token
           ) ELSE 0 END AS GuestsAhead
    FROM `queueentries` q
    INNER JOIN `restaurants` r ON r.`RestaurantId` = q.`RestaurantId`
    WHERE q.`RestaurantId` = p_RestaurantId
      AND q.`QueueCode` = p_QueueCode
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_Queue_GetTodaySummary`$$
CREATE PROCEDURE `sp_Queue_GetTodaySummary`(
    IN p_RestaurantId INT,
    IN p_QueueDate    DATE
)
BEGIN
    SELECT
        COALESCE(SUM(CASE WHEN `Status` = 1 THEN 1 ELSE 0 END), 0) AS WaitingParties,
        COALESCE(SUM(CASE WHEN `Status` = 1 THEN `GuestCount` ELSE 0 END), 0) AS WaitingGuests,
        COALESCE(SUM(CASE WHEN `Status` = 2 THEN 1 ELSE 0 END), 0) AS CalledParties,
        COALESCE(SUM(CASE WHEN `Status` = 3 THEN 1 ELSE 0 END), 0) AS SeatedToday,
        COALESCE(SUM(CASE WHEN `Status` IN (4, 5) THEN 1 ELSE 0 END), 0) AS CancelledToday,
        COALESCE(MAX(`QueueEntryId`), 0) AS LatestQueueEntryId
    FROM `queueentries`
    WHERE `RestaurantId` = p_RestaurantId
      AND `QueueDate` = p_QueueDate;
END$$

DROP PROCEDURE IF EXISTS `sp_Queue_GetTodayList`$$
CREATE PROCEDURE `sp_Queue_GetTodayList`(
    IN p_RestaurantId INT,
    IN p_QueueDate    DATE
)
BEGIN
    -- Result Set 1: Summary KPIs
    SELECT
        COALESCE(SUM(CASE WHEN `Status` = 1 THEN 1 ELSE 0 END), 0) AS WaitingParties,
        COALESCE(SUM(CASE WHEN `Status` = 1 THEN `GuestCount` ELSE 0 END), 0) AS WaitingGuests,
        COALESCE(SUM(CASE WHEN `Status` = 2 THEN 1 ELSE 0 END), 0) AS CalledParties,
        COALESCE(SUM(CASE WHEN `Status` = 3 THEN 1 ELSE 0 END), 0) AS SeatedToday,
        COALESCE(SUM(CASE WHEN `Status` IN (4, 5) THEN 1 ELSE 0 END), 0) AS CancelledToday,
        COALESCE(MAX(`QueueEntryId`), 0) AS LatestQueueEntryId
    FROM `queueentries`
    WHERE `RestaurantId` = p_RestaurantId
      AND `QueueDate` = p_QueueDate;

    -- Result Set 2: Entries (Called first, then Waiting in FIFO order, then closed newest first)
    SELECT `QueueEntryId`, `RestaurantId`, `QueueDate`, `TokenNumber`, `QueueCode`,
           `CustomerName`, `MobileNumber`, `GuestCount`, `Notes`, `Status`,
           `JoinedAt`, `CalledAt`, `SeatedAt`, `CancelledAt`, `UpdatedAt`
    FROM `queueentries`
    WHERE `RestaurantId` = p_RestaurantId
      AND `QueueDate` = p_QueueDate
    ORDER BY
        CASE `Status`
            WHEN 2 THEN 1
            WHEN 1 THEN 2
            ELSE 3
        END ASC,
        CASE WHEN `Status` IN (1, 2) THEN `TokenNumber` ELSE -`TokenNumber` END ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_Queue_UpdateStatus`$$
CREATE PROCEDURE `sp_Queue_UpdateStatus`(
    IN  p_RestaurantId  INT,
    IN  p_QueueEntryId  BIGINT,
    IN  p_NewStatus     TINYINT UNSIGNED,
    IN  p_AdminUserId   INT,
    OUT p_Updated       TINYINT(1)
)
BEGIN
    UPDATE `queueentries`
    SET `Status` = p_NewStatus,
        `CalledAt` = CASE WHEN p_NewStatus = 2 THEN UTC_TIMESTAMP(3) ELSE `CalledAt` END,
        `SeatedAt` = CASE WHEN p_NewStatus = 3 THEN UTC_TIMESTAMP(3) ELSE `SeatedAt` END,
        `CancelledAt` = CASE WHEN p_NewStatus IN (4, 5) THEN UTC_TIMESTAMP(3) ELSE `CancelledAt` END,
        `UpdatedByAdminUserId` = p_AdminUserId,
        `UpdatedAt` = UTC_TIMESTAMP(3)
    WHERE `RestaurantId` = p_RestaurantId
      AND `QueueEntryId` = p_QueueEntryId;

    SET p_Updated = IF(ROW_COUNT() > 0, 1, 0);
END$$

DELIMITER ;

