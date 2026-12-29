-- Migration 26: Virtual TAKEAWAY counter table + SP for Open Menu Takeaway orders
-- Safe to run multiple times (idempotent).
-- Keeps IsActive = 0 and IsDeleted = 1 so it stays hidden from Admin "Tables & QR Codes"
-- and Active Tables KPIs while satisfying FK_Orders_Tables for every report & order query.

DROP PROCEDURE IF EXISTS `sp_Table_GetOrCreateTakeaway`;
DELIMITER $$
CREATE PROCEDURE `sp_Table_GetOrCreateTakeaway`(
    IN p_RestaurantId INT,
    OUT p_TableId INT
)
BEGIN
    SET p_TableId = NULL;

    SELECT TableId INTO p_TableId
    FROM RestaurantTables
    WHERE RestaurantId = p_RestaurantId
      AND TableNumber = 'TAKEAWAY'
    ORDER BY TableId ASC
    LIMIT 1;

    IF p_TableId IS NULL THEN
        INSERT INTO RestaurantTables (
            RestaurantId, TableNumber, TableLabel, Capacity, FloorZone,
            IsActive, IsDeleted, CreatedAt, UpdatedAt
        )
        VALUES (
            p_RestaurantId, 'TAKEAWAY', 'Takeaway Order', 1, 'Takeaway',
            0, 1, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)
        );
        SET p_TableId = LAST_INSERT_ID();
    END IF;
END$$
DELIMITER ;

-- Pre-seed for RestaurantId = 1 if present
SET @tw_id := 0;
CALL sp_Table_GetOrCreateTakeaway(1, @tw_id);
SELECT @tw_id AS TakeawayTableId;

