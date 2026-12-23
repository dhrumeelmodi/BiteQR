-- =============================================================================
-- Migration 17: Allow Reusing TableNumber After Soft Delete
-- Database: FirstTestDB (MySQL 8.0+)
--
-- Problem:
--   Soft-deleting a table sets IsDeleted = 1, leaving its row in restauranttables.
--   The UNIQUE index UQ_RestaurantTables_Rest_Num (RestaurantId, TableNumber)
--   blocked creating a new table with the same TableNumber (e.g. 'T01').
--
-- Fix:
--   Add a STORED generated column ActiveTableNumber that is TableNumber only when
--   IsDeleted = 0 (otherwise NULL), and enforce the unique index on
--   (RestaurantId, ActiveTableNumber). MySQL allows multiple NULL values in a
--   UNIQUE index, so deleted history stays intact while active table numbers
--   remain strictly unique per restaurant.
-- =============================================================================

USE `FirstTestDB`;
SET NAMES utf8mb4;

-- Guard so the migration can be re-run safely
SET @col_exists := (
    SELECT COUNT(*)
    FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'restauranttables'
      AND COLUMN_NAME = 'ActiveTableNumber'
);

SET @sql := IF(
    @col_exists = 0,
    'ALTER TABLE `restauranttables`
        ADD COLUMN `ActiveTableNumber` VARCHAR(20)
            GENERATED ALWAYS AS (IF(`IsDeleted` = 0, `TableNumber`, NULL)) STORED,
        DROP INDEX `UQ_RestaurantTables_Rest_Num`,
        ADD UNIQUE KEY `UQ_RestaurantTables_Rest_Num` (`RestaurantId`, `ActiveTableNumber`)',
    'SELECT ''ActiveTableNumber already exists; skipping ALTER TABLE.'' AS Info'
);

PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

