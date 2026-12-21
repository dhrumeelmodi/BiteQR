-- =============================================================================
-- QR-Based Restaurant Food Ordering & Management System
-- Script 01: Create Database FirstTestDB, Tables, Constraints & Indexes
-- Target Engine: MySQL 8.0+ (InnoDB, utf8mb4_0900_ai_ci, UTC timestamps)
-- =============================================================================

CREATE DATABASE IF NOT EXISTS `FirstTestDB`
    DEFAULT CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE `FirstTestDB`;

SET NAMES utf8mb4;
SET time_zone = '+00:00';
SET FOREIGN_KEY_CHECKS = 0;

-- 1. Restaurants
CREATE TABLE IF NOT EXISTS `Restaurants` (
    `RestaurantId`    INT            NOT NULL AUTO_INCREMENT,
    `Name`            VARCHAR(150)   NOT NULL,
    `Tagline`         VARCHAR(250)   NULL,
    `LogoPath`        VARCHAR(300)   NULL,
    `Address`         VARCHAR(300)   NULL,
    `City`            VARCHAR(100)   NULL,
    `State`           VARCHAR(100)   NULL,
    `PostalCode`      VARCHAR(20)    NULL,
    `Phone`           VARCHAR(25)    NULL,
    `Email`           VARCHAR(150)   NULL,
    `GstNumber`       VARCHAR(30)    NULL,
    `TaxRatePercent`  DECIMAL(5,2)   NOT NULL DEFAULT 5.00,
    `CurrencySymbol`  VARCHAR(8)     NOT NULL DEFAULT '₹',
    `CurrencyCode`    VARCHAR(10)    NOT NULL DEFAULT 'INR',
    `IsActive`        TINYINT(1)     NOT NULL DEFAULT 1,
    `CreatedAt`       DATETIME(3)    NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `UpdatedAt`       DATETIME(3)    NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`RestaurantId`),
    CONSTRAINT `CHK_Restaurants_TaxRate` CHECK (`TaxRatePercent` >= 0.00 AND `TaxRatePercent` <= 50.00)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 2. Roles
CREATE TABLE IF NOT EXISTS `Roles` (
    `RoleId`       INT           NOT NULL AUTO_INCREMENT,
    `RoleName`     VARCHAR(50)   NOT NULL,
    `Description`  VARCHAR(200)  NULL,
    `IsActive`     TINYINT(1)    NOT NULL DEFAULT 1,
    `CreatedAt`    DATETIME(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`RoleId`),
    UNIQUE KEY `UQ_Roles_RoleName` (`RoleName`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 3. AdminUsers
CREATE TABLE IF NOT EXISTS `AdminUsers` (
    `AdminUserId`          INT           NOT NULL AUTO_INCREMENT,
    `RestaurantId`         INT           NOT NULL,
    `Username`             VARCHAR(80)   NOT NULL,
    `Email`                VARCHAR(150)  NOT NULL,
    `FullName`             VARCHAR(120)  NOT NULL,
    `PasswordHash`         VARCHAR(350)  NOT NULL,
    `FailedLoginAttempts`  INT           NOT NULL DEFAULT 0,
    `LockoutEndUtc`        DATETIME(3)   NULL,
    `LastLoginAt`          DATETIME(3)   NULL,
    `IsActive`             TINYINT(1)    NOT NULL DEFAULT 1,
    `IsDeleted`            TINYINT(1)    NOT NULL DEFAULT 0,
    `CreatedAt`            DATETIME(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `UpdatedAt`            DATETIME(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`AdminUserId`),
    UNIQUE KEY `UQ_AdminUsers_Username` (`Username`),
    UNIQUE KEY `UQ_AdminUsers_Email` (`Email`),
    KEY `IX_AdminUsers_RestaurantId` (`RestaurantId`),
    CONSTRAINT `FK_AdminUsers_Restaurants` FOREIGN KEY (`RestaurantId`)
        REFERENCES `Restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 4. UserRoles
CREATE TABLE IF NOT EXISTS `UserRoles` (
    `AdminUserId`  INT          NOT NULL,
    `RoleId`       INT          NOT NULL,
    `AssignedAt`   DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`AdminUserId`, `RoleId`),
    KEY `IX_UserRoles_RoleId` (`RoleId`),
    CONSTRAINT `FK_UserRoles_AdminUsers` FOREIGN KEY (`AdminUserId`)
        REFERENCES `AdminUsers` (`AdminUserId`) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT `FK_UserRoles_Roles` FOREIGN KEY (`RoleId`)
        REFERENCES `Roles` (`RoleId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 5. RefreshTokens (Hashed server-side rotation for Admin JWT)
CREATE TABLE IF NOT EXISTS `RefreshTokens` (
    `RefreshTokenId`  BIGINT        NOT NULL AUTO_INCREMENT,
    `AdminUserId`     INT           NOT NULL,
    `TokenHash`       VARCHAR(128)  NOT NULL,
    `ExpiresAtUtc`    DATETIME(3)   NOT NULL,
    `IsRevoked`       TINYINT(1)    NOT NULL DEFAULT 0,
    `RevokedAtUtc`    DATETIME(3)   NULL,
    `CreatedByIp`     VARCHAR(64)   NULL,
    `CreatedAt`       DATETIME(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`RefreshTokenId`),
    UNIQUE KEY `UQ_RefreshTokens_TokenHash` (`TokenHash`),
    KEY `IX_RefreshTokens_AdminUserId` (`AdminUserId`),
    KEY `IX_RefreshTokens_ExpiresAtUtc` (`ExpiresAtUtc`),
    CONSTRAINT `FK_RefreshTokens_AdminUsers` FOREIGN KEY (`AdminUserId`)
        REFERENCES `AdminUsers` (`AdminUserId`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 6. RestaurantTables
CREATE TABLE IF NOT EXISTS `RestaurantTables` (
    `TableId`       INT           NOT NULL AUTO_INCREMENT,
    `RestaurantId`  INT           NOT NULL,
    `TableNumber`   VARCHAR(20)   NOT NULL,
    `TableLabel`    VARCHAR(80)   NOT NULL,
    `Capacity`      INT           NOT NULL DEFAULT 4,
    `FloorZone`     VARCHAR(60)   NULL,
    `IsActive`      TINYINT(1)    NOT NULL DEFAULT 1,
    `IsDeleted`     TINYINT(1)    NOT NULL DEFAULT 0,
    `CreatedAt`     DATETIME(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `UpdatedAt`     DATETIME(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`TableId`),
    UNIQUE KEY `UQ_RestaurantTables_Rest_Num` (`RestaurantId`, `TableNumber`),
    KEY `IX_RestaurantTables_Active` (`RestaurantId`, `IsActive`, `IsDeleted`),
    CONSTRAINT `CHK_RestaurantTables_Capacity` CHECK (`Capacity` >= 1 AND `Capacity` <= 100),
    CONSTRAINT `FK_RestaurantTables_Restaurants` FOREIGN KEY (`RestaurantId`)
        REFERENCES `Restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 7. TableQrCodes
CREATE TABLE IF NOT EXISTS `TableQrCodes` (
    `QrCodeId`             BIGINT        NOT NULL AUTO_INCREMENT,
    `TableId`              INT           NOT NULL,
    `RestaurantId`         INT           NOT NULL,
    `Version`              INT           NOT NULL,
    `TokenHash`            VARCHAR(128)  NOT NULL,
    `TokenNonce`           VARCHAR(64)   NOT NULL,
    `SignedTokenEncrypted` VARCHAR(600)  NOT NULL,
    `IsActive`             TINYINT(1)    NOT NULL DEFAULT 1,
    `IssuedAt`             DATETIME(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `RevokedAt`            DATETIME(3)   NULL,
    `IssuedByAdminUserId`  INT           NULL,
    PRIMARY KEY (`QrCodeId`),
    UNIQUE KEY `UQ_TableQrCodes_TokenHash` (`TokenHash`),
    UNIQUE KEY `UQ_TableQrCodes_Table_Version` (`TableId`, `Version`),
    KEY `IX_TableQrCodes_Table_Active` (`TableId`, `IsActive`),
    CONSTRAINT `FK_TableQrCodes_Tables` FOREIGN KEY (`TableId`)
        REFERENCES `RestaurantTables` (`TableId`) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT `FK_TableQrCodes_Restaurants` FOREIGN KEY (`RestaurantId`)
        REFERENCES `Restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT `FK_TableQrCodes_AdminUsers` FOREIGN KEY (`IssuedByAdminUserId`)
        REFERENCES `AdminUsers` (`AdminUserId`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 8. FoodCategories
CREATE TABLE IF NOT EXISTS `FoodCategories` (
    `CategoryId`    INT           NOT NULL AUTO_INCREMENT,
    `RestaurantId`  INT           NOT NULL,
    `CategoryName`  VARCHAR(100)  NOT NULL,
    `Description`   VARCHAR(300)  NULL,
    `DisplayOrder`  INT           NOT NULL DEFAULT 0,
    `IsActive`      TINYINT(1)    NOT NULL DEFAULT 1,
    `IsDeleted`     TINYINT(1)    NOT NULL DEFAULT 0,
    `CreatedAt`     DATETIME(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `UpdatedAt`     DATETIME(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`CategoryId`),
    UNIQUE KEY `UQ_FoodCategories_Rest_Name` (`RestaurantId`, `CategoryName`),
    KEY `IX_FoodCategories_Display` (`RestaurantId`, `IsActive`, `IsDeleted`, `DisplayOrder`),
    CONSTRAINT `FK_FoodCategories_Restaurants` FOREIGN KEY (`RestaurantId`)
        REFERENCES `Restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 9. FoodItems
CREATE TABLE IF NOT EXISTS `FoodItems` (
    `FoodItemId`          INT            NOT NULL AUTO_INCREMENT,
    `RestaurantId`        INT            NOT NULL,
    `CategoryId`          INT            NOT NULL,
    `ItemName`            VARCHAR(150)   NOT NULL,
    `Description`         VARCHAR(500)   NULL,
    `Price`               DECIMAL(12,2)  NOT NULL,
    `FoodType`            TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT '1=Veg,2=NonVeg,3=Egg,4=Vegan',
    `ImagePath`           VARCHAR(300)   NULL,
    `PreparationMinutes`  INT            NOT NULL DEFAULT 15,
    `IsAvailable`         TINYINT(1)     NOT NULL DEFAULT 1,
    `IsFeatured`          TINYINT(1)     NOT NULL DEFAULT 0,
    `DisplayOrder`        INT            NOT NULL DEFAULT 0,
    `IsActive`            TINYINT(1)     NOT NULL DEFAULT 1,
    `IsDeleted`           TINYINT(1)     NOT NULL DEFAULT 0,
    `CreatedAt`           DATETIME(3)    NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `UpdatedAt`           DATETIME(3)    NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`FoodItemId`),
    KEY `IX_FoodItems_Menu` (`RestaurantId`, `CategoryId`, `IsActive`, `IsDeleted`, `DisplayOrder`),
    KEY `IX_FoodItems_Available` (`RestaurantId`, `IsAvailable`, `IsActive`),
    CONSTRAINT `CHK_FoodItems_Price` CHECK (`Price` >= 0.00),
    CONSTRAINT `FK_FoodItems_Restaurants` FOREIGN KEY (`RestaurantId`)
        REFERENCES `Restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT `FK_FoodItems_Categories` FOREIGN KEY (`CategoryId`)
        REFERENCES `FoodCategories` (`CategoryId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 10. Customers
CREATE TABLE IF NOT EXISTS `Customers` (
    `CustomerId`    BIGINT        NOT NULL AUTO_INCREMENT,
    `RestaurantId`  INT           NOT NULL,
    `CustomerName`  VARCHAR(120)  NOT NULL,
    `MobileNumber`  VARCHAR(20)   NOT NULL,
    `Email`         VARCHAR(150)  NULL,
    `CreatedAt`     DATETIME(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `UpdatedAt`     DATETIME(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`CustomerId`),
    UNIQUE KEY `UQ_Customers_Rest_Mobile` (`RestaurantId`, `MobileNumber`),
    KEY `IX_Customers_Name` (`RestaurantId`, `CustomerName`),
    CONSTRAINT `FK_Customers_Restaurants` FOREIGN KEY (`RestaurantId`)
        REFERENCES `Restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 11. CustomerOtpVerifications (Hash-only storage, session-bound, rate-limited)
CREATE TABLE IF NOT EXISTS `CustomerOtpVerifications` (
    `OtpVerificationId`   BIGINT           NOT NULL AUTO_INCREMENT,
    `RestaurantId`        INT              NOT NULL,
    `MobileNumber`        VARCHAR(20)      NOT NULL,
    `Purpose`             TINYINT UNSIGNED NOT NULL DEFAULT 1,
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
    PRIMARY KEY (`OtpVerificationId`),
    KEY `IX_CustomerOtp_Lookup` (`RestaurantId`, `MobileNumber`, `Purpose`, `OtpVerificationId`),
    KEY `IX_CustomerOtp_Expires` (`ExpiresAtUtc`),
    CONSTRAINT `FK_CustomerOtp_Restaurants` FOREIGN KEY (`RestaurantId`)
        REFERENCES `Restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 12. Orders
CREATE TABLE IF NOT EXISTS `Orders` (
    `OrderId`              BIGINT           NOT NULL AUTO_INCREMENT,
    `OrderNumber`          VARCHAR(32)      NOT NULL,
    `RestaurantId`         INT              NOT NULL,
    `TableId`              INT              NOT NULL,
    `CustomerId`           BIGINT           NOT NULL,
    `Status`               TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT '1=Pending,2=Accepted,3=Preparing,4=Ready,5=Completed,6=Cancelled',
    `SubtotalAmount`       DECIMAL(12,2)    NOT NULL DEFAULT 0.00,
    `TaxRatePercent`       DECIMAL(5,2)     NOT NULL DEFAULT 0.00,
    `TaxAmount`            DECIMAL(12,2)    NOT NULL DEFAULT 0.00,
    `GrandTotal`           DECIMAL(12,2)    NOT NULL DEFAULT 0.00,
    `SpecialInstructions`  VARCHAR(500)     NULL,
    `CancelReason`         VARCHAR(300)     NULL,
    `OrderedAt`            DATETIME(3)      NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `AcceptedAt`           DATETIME(3)      NULL,
    `PreparingAt`          DATETIME(3)      NULL,
    `ReadyAt`              DATETIME(3)      NULL,
    `CompletedAt`          DATETIME(3)      NULL,
    `CancelledAt`          DATETIME(3)      NULL,
    `CreatedAt`            DATETIME(3)      NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `UpdatedAt`            DATETIME(3)      NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`OrderId`),
    UNIQUE KEY `UQ_Orders_OrderNumber` (`OrderNumber`),
    KEY `IX_Orders_Rest_OrderedAt` (`RestaurantId`, `OrderedAt`),
    KEY `IX_Orders_Rest_Status_OrderedAt` (`RestaurantId`, `Status`, `OrderedAt`),
    KEY `IX_Orders_Table_Status` (`TableId`, `Status`),
    KEY `IX_Orders_Customer` (`CustomerId`, `OrderedAt`),
    CONSTRAINT `CHK_Orders_Amounts` CHECK (`SubtotalAmount` >= 0.00 AND `TaxAmount` >= 0.00 AND `GrandTotal` >= 0.00),
    CONSTRAINT `FK_Orders_Restaurants` FOREIGN KEY (`RestaurantId`)
        REFERENCES `Restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT `FK_Orders_Tables` FOREIGN KEY (`TableId`)
        REFERENCES `RestaurantTables` (`TableId`) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT `FK_Orders_Customers` FOREIGN KEY (`CustomerId`)
        REFERENCES `Customers` (`CustomerId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 13. OrderItems
CREATE TABLE IF NOT EXISTS `OrderItems` (
    `OrderItemId`        BIGINT           NOT NULL AUTO_INCREMENT,
    `OrderId`            BIGINT           NOT NULL,
    `FoodItemId`         INT              NOT NULL,
    `ItemNameSnapshot`   VARCHAR(150)     NOT NULL,
    `FoodTypeSnapshot`   TINYINT UNSIGNED NOT NULL,
    `UnitPriceSnapshot`  DECIMAL(12,2)    NOT NULL,
    `Quantity`           INT              NOT NULL,
    `LineTotal`          DECIMAL(12,2)    NOT NULL,
    PRIMARY KEY (`OrderItemId`),
    KEY `IX_OrderItems_OrderId` (`OrderId`),
    KEY `IX_OrderItems_FoodItemId` (`FoodItemId`),
    CONSTRAINT `CHK_OrderItems_Qty` CHECK (`Quantity` >= 1 AND `Quantity` <= 100),
    CONSTRAINT `CHK_OrderItems_Money` CHECK (`UnitPriceSnapshot` >= 0.00 AND `LineTotal` >= 0.00),
    CONSTRAINT `FK_OrderItems_Orders` FOREIGN KEY (`OrderId`)
        REFERENCES `Orders` (`OrderId`) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT `FK_OrderItems_FoodItems` FOREIGN KEY (`FoodItemId`)
        REFERENCES `FoodItems` (`FoodItemId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 14. OrderStatusHistory
CREATE TABLE IF NOT EXISTS `OrderStatusHistory` (
    `HistoryId`            BIGINT           NOT NULL AUTO_INCREMENT,
    `OrderId`              BIGINT           NOT NULL,
    `PreviousStatus`       TINYINT UNSIGNED NULL,
    `NewStatus`            TINYINT UNSIGNED NOT NULL,
    `ChangedByAdminUserId` INT              NULL,
    `Remarks`              VARCHAR(300)     NULL,
    `ChangedAt`            DATETIME(3)      NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`HistoryId`),
    KEY `IX_OrderStatusHistory_OrderId` (`OrderId`, `ChangedAt`),
    CONSTRAINT `FK_OrderStatusHistory_Orders` FOREIGN KEY (`OrderId`)
        REFERENCES `Orders` (`OrderId`) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT `FK_OrderStatusHistory_AdminUsers` FOREIGN KEY (`ChangedByAdminUserId`)
        REFERENCES `AdminUsers` (`AdminUserId`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 15. PaymentTransactions (Future payment gateway integration)
CREATE TABLE IF NOT EXISTS `PaymentTransactions` (
    `PaymentTransactionId`  BIGINT           NOT NULL AUTO_INCREMENT,
    `OrderId`               BIGINT           NOT NULL,
    `Provider`              VARCHAR(50)      NOT NULL,
    `ExternalReference`     VARCHAR(120)     NULL,
    `Amount`                DECIMAL(12,2)    NOT NULL,
    `CurrencyCode`          VARCHAR(10)      NOT NULL DEFAULT 'INR',
    `Status`                TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT '1=Pending,2=Authorized,3=Paid,4=Failed,5=Refunded',
    `CreatedAt`             DATETIME(3)      NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `UpdatedAt`             DATETIME(3)      NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`PaymentTransactionId`),
    KEY `IX_PaymentTransactions_OrderId` (`OrderId`),
    UNIQUE KEY `UQ_PaymentTransactions_ExtRef` (`Provider`, `ExternalReference`),
    CONSTRAINT `FK_PaymentTransactions_Orders` FOREIGN KEY (`OrderId`)
        REFERENCES `Orders` (`OrderId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 16. AuditLogs
CREATE TABLE IF NOT EXISTS `AuditLogs` (
    `AuditLogId`     BIGINT        NOT NULL AUTO_INCREMENT,
    `RestaurantId`   INT           NULL,
    `AdminUserId`    INT           NULL,
    `ActorType`      VARCHAR(30)   NOT NULL,
    `Action`         VARCHAR(100)  NOT NULL,
    `EntityType`     VARCHAR(60)   NOT NULL,
    `EntityId`       VARCHAR(64)   NULL,
    `CorrelationId`  VARCHAR(64)   NULL,
    `IpAddress`      VARCHAR(64)   NULL,
    `DetailsJson`    JSON          NULL,
    `CreatedAt`      DATETIME(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`AuditLogId`),
    KEY `IX_AuditLogs_Rest_CreatedAt` (`RestaurantId`, `CreatedAt`),
    KEY `IX_AuditLogs_CorrelationId` (`CorrelationId`),
    CONSTRAINT `FK_AuditLogs_Restaurants` FOREIGN KEY (`RestaurantId`)
        REFERENCES `Restaurants` (`RestaurantId`) ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT `FK_AuditLogs_AdminUsers` FOREIGN KEY (`AdminUserId`)
        REFERENCES `AdminUsers` (`AdminUserId`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 17. RestaurantSettings
CREATE TABLE IF NOT EXISTS `RestaurantSettings` (
    `SettingId`     INT           NOT NULL AUTO_INCREMENT,
    `RestaurantId`  INT           NOT NULL,
    `SettingKey`    VARCHAR(80)   NOT NULL,
    `SettingValue`  VARCHAR(500)  NOT NULL,
    `Description`   VARCHAR(250)  NULL,
    `UpdatedAt`     DATETIME(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    PRIMARY KEY (`SettingId`),
    UNIQUE KEY `UQ_RestaurantSettings_Rest_Key` (`RestaurantId`, `SettingKey`),
    CONSTRAINT `FK_RestaurantSettings_Restaurants` FOREIGN KEY (`RestaurantId`)
        REFERENCES `Restaurants` (`RestaurantId`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

SET FOREIGN_KEY_CHECKS = 1;

