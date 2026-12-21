-- =============================================================================
-- Migration 10: Fresh Clean Start for Bite
--   1. Clears ALL data from FirstTestDB (resets AUTO_INCREMENT to 1).
--   2. Locks application brand name to 'Bite' (no custom restaurant name).
--   3. Seeds Roles + clean Bite profile + default settings.
--   4. Seeds ONLY ONE user: superadmin / Admin@123 (PBKDF2-HMAC-SHA512, 210k iter).
-- =============================================================================

USE FirstTestDB;
SET NAMES utf8mb4;
SET time_zone = '+00:00';
SET FOREIGN_KEY_CHECKS = 0;

TRUNCATE TABLE OrderStatusHistory;
TRUNCATE TABLE OrderItems;
TRUNCATE TABLE PaymentTransactions;
TRUNCATE TABLE Orders;
TRUNCATE TABLE TableQrCodes;
TRUNCATE TABLE RestaurantTables;
TRUNCATE TABLE FoodItems;
TRUNCATE TABLE FoodCategories;
TRUNCATE TABLE CustomerOtpVerifications;
TRUNCATE TABLE Customers;
TRUNCATE TABLE AdminOtpVerifications;
TRUNCATE TABLE RefreshTokens;
TRUNCATE TABLE AuditLogs;
TRUNCATE TABLE UserRoles;
TRUNCATE TABLE AdminUsers;
TRUNCATE TABLE RestaurantSettings;
TRUNCATE TABLE Restaurants;
TRUNCATE TABLE Roles;

SET FOREIGN_KEY_CHECKS = 1;

-- Roles
INSERT INTO Roles (RoleId, RoleName, Description, IsActive) VALUES
    (1, 'SuperAdmin', 'Full system administration including settings and user control', 1),
    (2, 'Admin', 'Order management, menu, tables, QR codes and business reports', 1);

-- Clean Bite Profile (fixed brand name: Bite)
INSERT INTO Restaurants (
    RestaurantId, Name, Tagline, LogoPath, TaxRatePercent,
    CurrencySymbol, CurrencyCode, DietaryMode, ShowPrepTime, IsActive
)
VALUES (
    1, 'Bite', 'Freshly Crafted • Served at Your Table', '/assets/images/restaurant-logo.svg', 0.00,
    '₹', 'INR', 1, 1, 1
);

-- Single SuperAdmin User: superadmin / Admin@123
INSERT INTO AdminUsers (
    AdminUserId, RestaurantId, Username, Email, FullName, PasswordHash, IsActive, IsDeleted
)
VALUES (
    1, 1, 'superadmin', 'superadmin@bite.local', 'Super Admin',
    'PBKDF2$SHA512$210000$CL9hJ/+0w/RmT8H4TBUXJQ==$ZHnBAXdFJVRx8Y2UIJGxT0waUs6SdsjAT0ejJaHhsXM=',
    1, 0
);

INSERT INTO UserRoles (AdminUserId, RoleId, IsActive) VALUES (1, 1, 1);

-- Clean Operational Settings
INSERT INTO RestaurantSettings (RestaurantId, SettingKey, SettingValue, Description) VALUES
    (1, 'LiveOrderPollIntervalSeconds', '5', 'Polling interval in seconds for live order refresh'),
    (1, 'SoundAlertEnabled', 'false', 'Sound alert disabled'),
    (1, 'OrderPrefix', 'ORD', 'Prefix used when generating customer order numbers'),
    (1, 'AllowNewOrders', 'true', 'Master toggle to accept new QR orders'),
    (1, 'EstimatedPrepMinutes', '20', 'Average order preparation time shown to customers'),
    (1, 'RequireCustomerOtp', 'false', 'Direct customer ordering without SMS OTP');

-- Ensure sp_Restaurant_UpdateBranding always enforces fixed name 'Bite'
DROP PROCEDURE IF EXISTS sp_Restaurant_UpdateBranding;

DELIMITER $$

CREATE PROCEDURE sp_Restaurant_UpdateBranding(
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
    UPDATE Restaurants
    SET Name = 'Bite',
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
        CurrencySymbol = COALESCE(NULLIF(p_CurrencySymbol, ''), '₹'),
        CurrencyCode = COALESCE(NULLIF(p_CurrencyCode, ''), 'INR'),
        DietaryMode = CASE WHEN p_DietaryMode IN (1, 2, 3) THEN p_DietaryMode ELSE 1 END,
        ShowPrepTime = IF(p_ShowPrepTime = 1, 1, 0),
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId AND IsActive = 1;
END$$

DELIMITER ;

