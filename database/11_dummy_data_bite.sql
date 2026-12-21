-- =============================================================================
-- Migration 11: Fresh Sample / Dummy Data for Bite
--   - Keeps Restaurants.Name = 'Bite' untouched.
--   - Keeps ONLY superadmin / Admin@123 untouched.
--   - Populates 6 tables, 5 categories, 12 food items, 5 customers, 8 orders
--     across all statuses (Pending, Accepted, Preparing, Ready, Completed, Cancelled)
--     plus OrderItems and OrderStatusHistory for immediate Dashboard & Reports demos.
-- =============================================================================

USE FirstTestDB;
SET NAMES utf8mb4;
SET time_zone = '+00:00';

-- Dining Tables (6 tables) — generate/regenerate signed QR inside Admin Panel
INSERT IGNORE INTO RestaurantTables (TableId, RestaurantId, TableNumber, TableLabel, Capacity, FloorZone, IsActive, IsDeleted) VALUES
    (1, 1, 'T01', 'Window Table 1',  2, 'Ground Floor', 1, 0),
    (2, 1, 'T02', 'Center Table 2',  4, 'Ground Floor', 1, 0),
    (3, 1, 'T03', 'Family Booth 3',  6, 'Ground Floor', 1, 0),
    (4, 1, 'T04', 'Garden Patio 4',  4, 'Outdoor',      1, 0),
    (5, 1, 'T05', 'Lounge Table 5',  4, 'First Floor',  1, 0),
    (6, 1, 'T06', 'Private Corner 6',8, 'First Floor',  1, 0);

-- Food Categories (5)
INSERT IGNORE INTO FoodCategories (CategoryId, RestaurantId, CategoryName, Description, DisplayOrder, IsActive, IsDeleted) VALUES
    (1, 1, 'Starters & Appetizers', 'Crispy bites and small plates to start your meal', 1, 1, 0),
    (2, 1, 'Main Course',           'Signature curries, tandoor classics and chef specials', 2, 1, 0),
    (3, 1, 'Breads & Rice',         'Freshly baked naans, rotis and aromatic biryanis', 3, 1, 0),
    (4, 1, 'Beverages',             'Refreshing mocktails, lassi and chilled drinks', 4, 1, 0),
    (5, 1, 'Desserts',              'Warm traditional sweets and handcrafted treats', 5, 1, 0);

-- Food Items (12 across Veg=1, Non-Veg=2, Vegan=4)
INSERT IGNORE INTO FoodItems (
    FoodItemId, RestaurantId, CategoryId, ItemName, Description, Price,
    FoodType, ImagePath, PreparationMinutes, IsAvailable, IsFeatured, DisplayOrder, IsActive, IsDeleted
) VALUES
    (1,  1, 1, 'Paneer Tikka Platter',   'Char-grilled cottage cheese cubes marinated in smoked hung curd and spices.',   280.00, 1, '/assets/images/food-starter.svg', 15, 1, 1, 1, 1, 0),
    (2,  1, 1, 'Crispy Corn & Pepper',   'Golden sweet corn kernels tossed with cracked pepper, scallions and lime.',     220.00, 4, '/assets/images/food-starter.svg', 12, 1, 0, 2, 1, 0),
    (3,  1, 1, 'Chicken Malai Kebab',    'Succulent chicken morsels roasted in creamy cardamom cashew marinade.',         340.00, 2, '/assets/images/food-nonveg.svg',  18, 1, 1, 3, 1, 0),
    (4,  1, 2, 'Butter Paneer Masala',   'Velvety tomato-cashew gravy finished with cultured butter and kasuri methi.',   360.00, 1, '/assets/images/food-main.svg',    20, 1, 1, 1, 1, 0),
    (5,  1, 2, 'Dal Makhani Signature',  '24-hour slow-simmered black lentils with roasted garlic and cream.',            310.00, 1, '/assets/images/food-main.svg',    15, 1, 0, 2, 1, 0),
    (6,  1, 2, 'Classic Butter Chicken', 'Tandoor-roasted chicken tikka simmered in rich spiced makhani sauce.',          420.00, 2, '/assets/images/food-nonveg.svg',  22, 1, 1, 3, 1, 0),
    (7,  1, 3, 'Garlic Butter Naan',     'Clay-oven leavened flatbread brushed with garlic herb butter.',                  75.00, 1, '/assets/images/food-bread.svg',    8, 1, 0, 1, 1, 0),
    (8,  1, 3, 'Hyderabadi Veg Biryani', 'Long-grain basmati rice layered with saffron, mint and seasonal vegetables.',   330.00, 1, '/assets/images/food-bread.svg',   20, 1, 1, 2, 1, 0),
    (9,  1, 3, 'Chicken Dum Biryani',    'Aromatic sealed-pot biryani served with roasted cumin raita.',                  390.00, 2, '/assets/images/food-nonveg.svg',  25, 1, 0, 3, 1, 0),
    (10, 1, 4, 'Fresh Mint Lime Cooler', 'Chilled soda infused with crushed garden mint, lime juice and black salt.',     140.00, 4, '/assets/images/food-drink.svg',    5, 1, 0, 1, 1, 0),
    (11, 1, 4, 'Mango Kesaria Lassi',    'Thick churned yogurt smoothie blended with Alphonso mango and saffron.',        165.00, 1, '/assets/images/food-drink.svg',    6, 1, 1, 2, 1, 0),
    (12, 1, 5, 'Warm Gulab Jamun',       'Cardamom-scented milk dumplings soaked in warm rose-saffron syrup.',            150.00, 1, '/assets/images/food-dessert.svg',  8, 1, 0, 1, 1, 0);

-- Sample Customers (5)
INSERT IGNORE INTO Customers (CustomerId, RestaurantId, CustomerName, MobileNumber, Email) VALUES
    (1, 1, 'Aarav Patel',   '9825012345', 'aarav@example.local'),
    (2, 1, 'Meera Shah',    '9898011223', 'meera@example.local'),
    (3, 1, 'Rohan Desai',   '9727099887', NULL),
    (4, 1, 'Priya Mehta',   '9876543210', 'priya@example.local'),
    (5, 1, 'Kabir Joshi',   '9909988776', NULL);

-- Sample Orders (8 across all 6 statuses + recent days for Charts & Reports)
-- Status: 1=Pending, 2=Accepted, 3=Preparing, 4=Ready, 5=Completed, 6=Cancelled
INSERT IGNORE INTO Orders (
    OrderId, OrderNumber, RestaurantId, TableId, CustomerId, Status, IsDirectOrder,
    SubtotalAmount, TaxRatePercent, TaxAmount, GrandTotal, SpecialInstructions, CancelReason,
    OrderedAt, AcceptedAt, PreparingAt, ReadyAt, CompletedAt, CancelledAt
) VALUES
    (1, 'ORD-20261217-BIT001', 1, 1, 1, 5, 1, 640.00, 0.00, 0.00, 640.00, NULL, NULL,
     DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 4 DAY), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 4 DAY), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 4 DAY), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 4 DAY), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 4 DAY), NULL),
    (2, 'ORD-20261218-BIT002', 1, 2, 2, 5, 1, 895.00, 0.00, 0.00, 895.00, 'Extra butter on naan', NULL,
     DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 3 DAY), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 3 DAY), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 3 DAY), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 3 DAY), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 3 DAY), NULL),
    (3, 'ORD-20261219-BIT003', 1, 5, 4, 5, 1, 780.00, 0.00, 0.00, 780.00, NULL, NULL,
     DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 2 DAY), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 2 DAY), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 2 DAY), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 2 DAY), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 2 DAY), NULL),
    (4, 'ORD-20261220-BIT004', 1, 6, 5, 6, 1, 340.00, 0.00, 0.00, 340.00, NULL, 'Guest changed mind',
     DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 1 DAY), NULL, NULL, NULL, NULL, DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 1 DAY)),
    (5, 'ORD-20261221-BIT005', 1, 1, 1, 4, 1, 495.00, 0.00, 0.00, 495.00, 'Serve lassi chilled', NULL,
     DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 40 MINUTE), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 37 MINUTE), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 32 MINUTE), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 10 MINUTE), NULL, NULL),
    (6, 'ORD-20261221-BIT006', 1, 2, 2, 3, 1, 760.00, 0.00, 0.00, 760.00, 'Medium spicy', NULL,
     DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 22 MINUTE), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 20 MINUTE), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 16 MINUTE), NULL, NULL, NULL),
    (7, 'ORD-20261221-BIT007', 1, 3, 3, 2, 1, 510.00, 0.00, 0.00, 510.00, NULL, NULL,
     DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 10 MINUTE), DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 8 MINUTE), NULL, NULL, NULL, NULL),
    (8, 'ORD-20261221-BIT008', 1, 4, 4, 1, 1, 580.00, 0.00, 0.00, 580.00, 'Less oil, no onions', NULL,
     DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 2 MINUTE), NULL, NULL, NULL, NULL, NULL);

-- Order Items
INSERT IGNORE INTO OrderItems (OrderItemId, OrderId, FoodItemId, ItemNameSnapshot, FoodTypeSnapshot, UnitPriceSnapshot, Quantity, LineTotal) VALUES
    (1,  1, 1,  'Paneer Tikka Platter',   1, 280.00, 1, 280.00),
    (2,  1, 4,  'Butter Paneer Masala',   1, 360.00, 1, 360.00),
    (3,  2, 6,  'Classic Butter Chicken', 2, 420.00, 1, 420.00),
    (4,  2, 7,  'Garlic Butter Naan',     1,  75.00, 2, 150.00),
    (5,  2, 8,  'Hyderabadi Veg Biryani', 1, 325.00, 1, 325.00),
    (6,  3, 9,  'Chicken Dum Biryani',    2, 390.00, 2, 780.00),
    (7,  4, 3,  'Chicken Malai Kebab',    2, 340.00, 1, 340.00),
    (8,  5, 8,  'Hyderabadi Veg Biryani', 1, 330.00, 1, 330.00),
    (9,  5, 11, 'Mango Kesaria Lassi',    1, 165.00, 1, 165.00),
    (10, 6, 6,  'Classic Butter Chicken', 2, 420.00, 1, 420.00),
    (11, 6, 3,  'Chicken Malai Kebab',    2, 340.00, 1, 340.00),
    (12, 7, 4,  'Butter Paneer Masala',   1, 360.00, 1, 360.00),
    (13, 7, 12, 'Warm Gulab Jamun',       1, 150.00, 1, 150.00),
    (14, 8, 2,  'Crispy Corn & Pepper',   4, 220.00, 2, 440.00),
    (15, 8, 10, 'Fresh Mint Lime Cooler', 4, 140.00, 1, 140.00);

-- Order Status History
INSERT IGNORE INTO OrderStatusHistory (HistoryId, OrderId, PreviousStatus, NewStatus, ChangedByAdminUserId, Remarks, ChangedAt) VALUES
    (1, 1, NULL, 1, NULL, 'Order placed directly by customer', DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 4 DAY)),
    (2, 1, 1,    5, 1,    'Completed & served',                DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 4 DAY)),
    (3, 2, NULL, 1, NULL, 'Order placed directly by customer', DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 3 DAY)),
    (4, 2, 1,    5, 1,    'Completed & served',                DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 3 DAY)),
    (5, 3, NULL, 1, NULL, 'Order placed directly by customer', DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 2 DAY)),
    (6, 3, 1,    5, 1,    'Completed & served',                DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 2 DAY)),
    (7, 4, NULL, 1, NULL, 'Order placed directly by customer', DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 1 DAY)),
    (8, 4, 1,    6, 1,    'Guest changed mind',                DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 1 DAY)),
    (9, 5, NULL, 1, NULL, 'Order placed directly by customer', DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 40 MINUTE)),
    (10,5, 1,    4, 1,    'Ready for table T01',               DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 10 MINUTE)),
    (11,6, NULL, 1, NULL, 'Order placed directly by customer', DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 22 MINUTE)),
    (12,6, 1,    3, 1,    'Preparing in kitchen',              DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 16 MINUTE)),
    (13,7, NULL, 1, NULL, 'Order placed directly by customer', DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 10 MINUTE)),
    (14,7, 1,    2, 1,    'Accepted by counter',               DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 8 MINUTE)),
    (15,8, NULL, 1, NULL, 'Order placed directly by customer', DATE_SUB(UTC_TIMESTAMP(3), INTERVAL 2 MINUTE));

