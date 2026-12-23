-- =============================================================================
-- Migration 19: Database-Level Customer Validation CHECK Constraints
-- Database: FirstTestDB (MySQL 8.0+)
--
-- Enforces at the DB layer (matching Client + Server validation):
--   1. customers.MobileNumber: exact 10-digit Indian mobile starting with 6-9
--   2. customers.CustomerName: min 2 chars, letters/spaces/./-/' only (no digits)
-- =============================================================================

USE `FirstTestDB`;
SET NAMES utf8mb4;

-- Normalize any invalid existing test customer mobile (>10 digits) before adding CHECK
UPDATE `customers`
SET `MobileNumber` = LEFT(REGEXP_REPLACE(`MobileNumber`, '[^0-9]', ''), 10)
WHERE CHAR_LENGTH(`MobileNumber`) > 10
  AND LEFT(REGEXP_REPLACE(`MobileNumber`, '[^0-9]', ''), 10) REGEXP '^[6-9][0-9]{9}$';

-- Strip any accidental digits from existing test customer names
UPDATE `customers`
SET `CustomerName` = TRIM(REGEXP_REPLACE(`CustomerName`, '[0-9]', ''))
WHERE `CustomerName` REGEXP '[0-9]';

-- Add Mobile CHECK constraint (idempotent)
SET @has_mob_chk := (
    SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS
    WHERE CONSTRAINT_SCHEMA = DATABASE()
      AND TABLE_NAME = 'customers'
      AND CONSTRAINT_NAME = 'CHK_Customers_Mobile_10Digit'
);
SET @sql_mob := IF(
    @has_mob_chk = 0,
    'ALTER TABLE `customers` ADD CONSTRAINT `CHK_Customers_Mobile_10Digit` CHECK (`MobileNumber` REGEXP ''^[6-9][0-9]{9}$'')',
    'SELECT ''CHK_Customers_Mobile_10Digit already exists'' AS Info'
);
PREPARE s1 FROM @sql_mob; EXECUTE s1; DEALLOCATE PREPARE s1;

-- Add Name CHECK constraint (idempotent)
SET @has_name_chk := (
    SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS
    WHERE CONSTRAINT_SCHEMA = DATABASE()
      AND TABLE_NAME = 'customers'
      AND CONSTRAINT_NAME = 'CHK_Customers_Name_NoDigits'
);
SET @sql_name := IF(
    @has_name_chk = 0,
    'ALTER TABLE `customers` ADD CONSTRAINT `CHK_Customers_Name_NoDigits` CHECK (CHAR_LENGTH(TRIM(`CustomerName`)) >= 2 AND `CustomerName` REGEXP ''^[A-Za-z][A-Za-z .''''-]{1,119}$'')',
    'SELECT ''CHK_Customers_Name_NoDigits already exists'' AS Info'
);
PREPARE s2 FROM @sql_name; EXECUTE s2; DEALLOCATE PREPARE s2;

