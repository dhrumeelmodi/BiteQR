-- =============================================================================
-- Migration 13: Enrich Audit Logs with Customer & Order Information
-- Database: FirstTestDB (MySQL 8.0+)
--   Updates sp_AuditLog_GetPaged to LEFT JOIN Orders, Customers, and
--   RestaurantTables for EntityType = 'Order' so BOTH existing and future
--   order audit logs display Customer Name, Mobile, Email, Table #, and Total.
-- =============================================================================

USE `FirstTestDB`;
SET NAMES utf8mb4;
SET time_zone = '+00:00';

DELIMITER $$

DROP PROCEDURE IF EXISTS `sp_AuditLog_GetPaged`$$
CREATE PROCEDURE `sp_AuditLog_GetPaged`(
    IN p_RestaurantId INT,
    IN p_AdminUserId INT,
    IN p_ActorType VARCHAR(30),
    IN p_SearchTerm VARCHAR(100),
    IN p_FromDate DATE,
    IN p_ToDate DATE,
    IN p_PageNumber INT,
    IN p_PageSize INT
)
BEGIN
    DECLARE v_Offset INT;
    SET v_Offset = (GREATEST(p_PageNumber, 1) - 1) * GREATEST(p_PageSize, 1);

    -- RS1: Total count
    SELECT COUNT(*) AS TotalCount
    FROM AuditLogs a
    LEFT JOIN AdminUsers u ON u.AdminUserId = a.AdminUserId
    LEFT JOIN Orders o ON a.EntityType = 'Order' AND o.OrderNumber = a.EntityId AND (o.RestaurantId = p_RestaurantId OR a.RestaurantId IS NULL)
    LEFT JOIN Customers c ON c.CustomerId = o.CustomerId
    WHERE (a.RestaurantId = p_RestaurantId OR a.RestaurantId IS NULL)
      AND (p_AdminUserId IS NULL OR a.AdminUserId = p_AdminUserId)
      AND (p_ActorType IS NULL OR p_ActorType = '' OR a.ActorType = p_ActorType)
      AND (p_FromDate IS NULL OR DATE(a.CreatedAt) >= p_FromDate)
      AND (p_ToDate IS NULL OR DATE(a.CreatedAt) <= p_ToDate)
      AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
           OR a.Action LIKE CONCAT('%', p_SearchTerm, '%')
           OR a.EntityType LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(a.EntityId, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(u.FullName, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(u.Username, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(c.CustomerName, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(c.MobileNumber, '') LIKE CONCAT('%', p_SearchTerm, '%'));

    -- RS2: Paged rows
    SELECT a.AuditLogId, a.RestaurantId, a.AdminUserId,
           COALESCE(
               u.FullName,
               CASE WHEN a.ActorType = 'Customer' THEN COALESCE(NULLIF(c.CustomerName, ''), 'Customer (QR Guest)')
                    ELSE 'System / Unknown' END
           ) AS ActorName,
           COALESCE(u.Username, CASE WHEN a.ActorType = 'Customer' THEN COALESCE(c.MobileNumber, '-') ELSE '-' END) AS ActorUsername,
           a.ActorType, a.Action, a.EntityType, a.EntityId,
           a.CorrelationId, a.IpAddress, a.DetailsJson, a.CreatedAt,
           c.CustomerName, c.MobileNumber AS CustomerMobile, c.Email AS CustomerEmail,
           t.TableNumber, o.GrandTotal AS OrderGrandTotal
    FROM AuditLogs a
    LEFT JOIN AdminUsers u ON u.AdminUserId = a.AdminUserId
    LEFT JOIN Orders o ON a.EntityType = 'Order' AND o.OrderNumber = a.EntityId AND (o.RestaurantId = p_RestaurantId OR a.RestaurantId IS NULL)
    LEFT JOIN Customers c ON c.CustomerId = o.CustomerId
    LEFT JOIN RestaurantTables t ON t.TableId = o.TableId
    WHERE (a.RestaurantId = p_RestaurantId OR a.RestaurantId IS NULL)
      AND (p_AdminUserId IS NULL OR a.AdminUserId = p_AdminUserId)
      AND (p_ActorType IS NULL OR p_ActorType = '' OR a.ActorType = p_ActorType)
      AND (p_FromDate IS NULL OR DATE(a.CreatedAt) >= p_FromDate)
      AND (p_ToDate IS NULL OR DATE(a.CreatedAt) <= p_ToDate)
      AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
           OR a.Action LIKE CONCAT('%', p_SearchTerm, '%')
           OR a.EntityType LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(a.EntityId, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(u.FullName, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(u.Username, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(c.CustomerName, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(c.MobileNumber, '') LIKE CONCAT('%', p_SearchTerm, '%'))
    ORDER BY a.CreatedAt DESC, a.AuditLogId DESC
    LIMIT p_PageSize OFFSET v_Offset;
END$$

DELIMITER ;

