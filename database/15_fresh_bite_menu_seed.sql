-- =============================================================================
-- Migration 15: Fresh Start & Official BITE Pure-Veg Menu Seed
-- Database: FirstTestDB (MySQL 8.0+)
--
-- What this script does:
--   1. Clears old operational/dummy orders, customers, audit/error logs,
--      food items, and food categories (fresh start).
--   2. Preserves Restaurants, AdminUsers, Roles, UserRoles, RestaurantSettings,
--      RestaurantTables, and active TableQrCodes so logins & QR codes keep working.
--   3. Sets Restaurant #1 to PureVeg mode (DietaryMode = 2, no Non-Veg items)
--      and enables Prep Time display (ShowPrepTime = 1).
--   4. Seeds the 6 official BITE categories, 51 Pure-Veg menu items, and
--      1 Sourdough Bread Upgrade (+₹50) add-on item for Bread Affairs orders.
--   5. Attaches the sample preparation video to most menu items (46/51).
-- =============================================================================

USE `FirstTestDB`;
SET NAMES utf8mb4;
SET time_zone = '+00:00';

SET @SAMPLE_VIDEO := '/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4';

-- 1. Fresh start: clear operational & old menu data (respecting FK order)
DELETE FROM `paymenttransactions`;
DELETE FROM `orderstatushistory`;
DELETE FROM `orderitems`;
DELETE FROM `orders`;
DELETE FROM `customerotpverifications`;
DELETE FROM `customers`;
DELETE FROM `auditlogs`;
DELETE FROM `errorlogs`;
DELETE FROM `fooditems`;
DELETE FROM `foodcategories`;

ALTER TABLE `paymenttransactions` AUTO_INCREMENT = 1;
ALTER TABLE `orderstatushistory` AUTO_INCREMENT = 1;
ALTER TABLE `orderitems` AUTO_INCREMENT = 1;
ALTER TABLE `orders` AUTO_INCREMENT = 1;
ALTER TABLE `customerotpverifications` AUTO_INCREMENT = 1;
ALTER TABLE `customers` AUTO_INCREMENT = 1;
ALTER TABLE `auditlogs` AUTO_INCREMENT = 1;
ALTER TABLE `errorlogs` AUTO_INCREMENT = 1;
ALTER TABLE `fooditems` AUTO_INCREMENT = 1;
ALTER TABLE `foodcategories` AUTO_INCREMENT = 1;

-- 2. Configure Restaurant #1 as The MESSY DOOR Cafe (Pure Veg & show prep times)
UPDATE `restaurants`
SET `Name` = 'The MESSY DOOR Cafe',
    `DietaryMode` = 2,   -- 2 = PureVeg (hides Non-Veg/Egg everywhere)
    `ShowPrepTime` = 1,  -- Show realistic preparation times on menu
    `UpdatedAt` = UTC_TIMESTAMP(3)
WHERE `RestaurantId` = 1;

-- 3. Seed 6 official categories
INSERT INTO `foodcategories` (
    `CategoryId`, `RestaurantId`, `CategoryName`, `Description`,
    `DisplayOrder`, `IsActive`, `IsDeleted`, `CreatedAt`, `UpdatedAt`
) VALUES
(1, 1, 'Fondue',              'Warm, velvety dipping pots served with toasted artisan bites and fresh accompaniments.', 1, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(2, 1, 'Side by Side',        'Crisp sharing plates, loaded fries, and warm dips made for the table.',                  2, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(3, 1, 'Oriental',            'Wok-tossed noodles, crispy starters, and fragrant Asian curries.',                       3, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(4, 1, 'Bread Affairs',       'Toasts, sandwiches, and croissants. Choose White Jumbo/Panini or Sourdough (+₹50).',     4, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(5, 1, 'Bowls',               'Wholesome, layered comfort bowls packed with grains, greens, and bold house sauces.',    5, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(6, 1, 'Signature Mocktails', 'House-crafted mojitos, chilled iced teas, thick shakes, and popping bubble teas.',       6, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3));

-- 4. Seed 51 Pure-Veg menu items + 1 Sourdough Bread Upgrade add-on (FoodType = 1 Veg)
INSERT INTO `fooditems` (
    `RestaurantId`, `CategoryId`, `ItemName`, `Description`, `Price`, `FoodType`,
    `ImagePath`, `VideoPath`, `PreparationMinutes`, `IsAvailable`, `IsFeatured`,
    `DisplayOrder`, `IsActive`, `IsDeleted`, `CreatedAt`, `UpdatedAt`
) VALUES
-- ── 1. FONDUE (3 items) ───────────────────────────────────────────────────────
(1, 1, '4 Cheese Fondue',
 'Silky blend of cheddar, mozzarella, parmesan, and gouda served warm with toasted bread cubes and sautéed veggies.',
 520.00, 1, '/assets/images/food-main.svg', @SAMPLE_VIDEO, 16, 1, 1, 1, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 1, 'Chocolate Fondue',
 'Rich melted Belgian-style dark & milk chocolate pot served with fresh seasonal fruits, marshmallows, and brownie bites.',
 550.00, 1, '/assets/images/food-dessert.svg', @SAMPLE_VIDEO, 14, 1, 1, 2, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 1, 'Basil Pesto Fondue',
 'Creamy cheese fondue folded with fresh house basil pesto, paired with warm garlic-free herb bread bites and roasted veggies.',
 520.00, 1, '/assets/images/food-main.svg', @SAMPLE_VIDEO, 16, 1, 0, 3, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),

-- ── 2. SIDE BY SIDE (8 items) ─────────────────────────────────────────────────
(1, 2, 'Peri Peri Fries',
 'Golden skin-on potato fries tossed in smoky, zesty peri peri seasoning.',
 250.00, 1, '/assets/images/food-starter.svg', @SAMPLE_VIDEO, 10, 1, 0, 1, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 2, 'Butter Garlic Fries',
 'Crisp fries glazed with herb butter and golden roasted garlic.',
 250.00, 1, '/assets/images/food-starter.svg', NULL, 10, 1, 0, 2, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 2, 'Cheesy Loaded Fries',
 'Crispy fries smothered in molten cheddar sauce, jalapeños, and cracked pepper.',
 280.00, 1, '/assets/images/food-starter.svg', @SAMPLE_VIDEO, 12, 1, 1, 3, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 2, 'Quesadilla',
 'Toasted flour tortilla stuffed with spiced veggies, sweet corn, and melted cheese. Served with salsa and sour cream.',
 300.00, 1, '/assets/images/food-starter.svg', @SAMPLE_VIDEO, 14, 1, 0, 4, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 2, 'Cheese Corn Balls',
 'Crisp golden bites filled with sweet corn, creamy melted cheese, and garden herbs.',
 320.00, 1, '/assets/images/food-starter.svg', @SAMPLE_VIDEO, 14, 1, 0, 5, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 2, 'Overloaded Nachos',
 'Crunchy tortilla chips layered with warm cheese sauce, black beans, jalapeños, olives, salsa, and sour cream.',
 350.00, 1, '/assets/images/food-starter.svg', @SAMPLE_VIDEO, 12, 1, 1, 6, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 2, 'Loaded Mushroom Balls',
 'Savory button mushroom and herbed cheese croquettes, crumb-fried till crisp.',
 350.00, 1, '/assets/images/food-starter.svg', @SAMPLE_VIDEO, 15, 1, 0, 7, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 2, 'Chip and Dip Platter',
 'House-baked tortilla and pita chips paired with chunky tomato salsa, herbed cheese dip, and sour cream.',
 350.00, 1, '/assets/images/food-starter.svg', @SAMPLE_VIDEO, 10, 1, 0, 8, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),

-- ── 3. ORIENTAL (7 items) ─────────────────────────────────────────────────────
(1, 3, 'Veg. Hakka Noodles',
 'Classic wok-tossed noodles with crisp bell peppers, cabbage, and light soy seasoning.',
 320.00, 1, '/assets/images/food-main.svg', @SAMPLE_VIDEO, 14, 1, 0, 1, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 3, 'Chilli Garlic Noodles',
 'Fiery wok-tossed noodles finished with burnt garlic, red chilli flakes, and spring greens.',
 350.00, 1, '/assets/images/food-main.svg', @SAMPLE_VIDEO, 14, 1, 0, 2, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 3, 'Manchurian Noodles',
 'Smoky stir-fried noodles tossed with crispy vegetable Manchurian balls in savory dark sauce.',
 350.00, 1, '/assets/images/food-main.svg', @SAMPLE_VIDEO, 16, 1, 0, 3, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 3, 'Paneer Chilli',
 'Crispy cottage cheese cubes tossed with crunchy peppers in a bold, tangy Indo-Chinese glaze.',
 380.00, 1, '/assets/images/food-main.svg', @SAMPLE_VIDEO, 15, 1, 1, 4, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 3, 'Veg. Manchurian',
 'Crispy vegetable dumplings simmered in a rich, glossy ginger-soy sauce.',
 350.00, 1, '/assets/images/food-main.svg', @SAMPLE_VIDEO, 15, 1, 0, 5, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 3, 'Crispy Chilli Baby Corn',
 'Golden battered baby corn tossed with sweet chilli, cracked pepper, and sesame.',
 350.00, 1, '/assets/images/food-starter.svg', @SAMPLE_VIDEO, 14, 1, 0, 6, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 3, 'Thai Curry (Red / Green)',
 'Fragrant coconut curry simmered with exotic vegetables and sweet basil, served with steamed jasmine rice. Choose Red or Green.',
 420.00, 1, '/assets/images/food-main.svg', @SAMPLE_VIDEO, 18, 1, 1, 7, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),

-- ── 4. BREAD AFFAIRS (10 items + 1 Sourdough Bread Upgrade add-on) ───────────
(1, 4, 'Bruschetta Pomodoro',
 'Toasted bread topped with ripe vine tomatoes, fresh basil, olive oil, and aged balsamic drizzle.',
 250.00, 1, '/assets/images/food-bread.svg', @SAMPLE_VIDEO, 10, 1, 0, 1, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 4, 'Cheesy Garlic Toast',
 'Oven-toasted slices brushed with roasted garlic butter and baked golden with melted mozzarella.',
 280.00, 1, '/assets/images/food-bread.svg', @SAMPLE_VIDEO, 10, 1, 0, 2, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 4, 'Tandoori Paneer Sandwich',
 'Smoky char-grilled tandoori paneer, crunchy peppers, and mint mayo layered inside toasted bread.',
 330.00, 1, '/assets/images/food-bread.svg', @SAMPLE_VIDEO, 14, 1, 0, 3, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 4, 'Basil Pesto Croissant Sandwich',
 'Flaky butter croissant filled with house basil pesto, fresh mozzarella, tomato, and crisp greens.',
 350.00, 1, '/assets/images/food-bread.svg', @SAMPLE_VIDEO, 12, 1, 1, 4, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 4, 'Avocado Tomatina Toast',
 'Smashed creamy avocado over warm toast crowned with cherry tomato confit, sea salt, and microgreens.',
 350.00, 1, '/assets/images/food-bread.svg', @SAMPLE_VIDEO, 10, 1, 1, 5, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 4, 'Guac Toastie',
 'Zesty lime guacamole layered with crisp greens, sweet corn, and flaky chilli sea salt.',
 350.00, 1, '/assets/images/food-bread.svg', @SAMPLE_VIDEO, 10, 1, 0, 6, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 4, 'Cheesy Chilli Toast',
 'Crisp toast topped with bubbling cheddar-mozzarella blend and finely diced green chillies.',
 280.00, 1, '/assets/images/food-bread.svg', NULL, 10, 1, 0, 7, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 4, 'Veg Club Sandwich',
 'Triple-decker toasted classic packed with crunchy veggies, cheese slice, and creamy house dressing.',
 300.00, 1, '/assets/images/food-bread.svg', @SAMPLE_VIDEO, 14, 1, 0, 8, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 4, 'Creamy Mushroom Sandwich',
 'Thyme-sautéed button mushrooms folded in rich creamy sauce and melted cheese, grilled golden.',
 330.00, 1, '/assets/images/food-bread.svg', @SAMPLE_VIDEO, 14, 1, 0, 9, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 4, 'Mediterranean Sandwich',
 'Grilled zucchini, roasted bell peppers, olives, feta, and herb spread on warm toasted bread.',
 350.00, 1, '/assets/images/food-bread.svg', @SAMPLE_VIDEO, 14, 1, 0, 10, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 4, 'Sourdough Bread Upgrade',
 'Artisan sourdough bread upgrade add-on for Bread Affairs toasts and sandwiches (+₹50 per serving).',
 50.00, 1, '/assets/images/food-bread.svg', NULL, 0, 1, 0, 99, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),

-- ── 5. BOWLS (7 items) ────────────────────────────────────────────────────────
(1, 5, 'Peri Peri Bowl',
 'Herb rice topped with smoky peri peri veggies, grilled paneer, crunchy slaw, and creamy peri peri drizzle.',
 380.00, 1, '/assets/images/food-main.svg', @SAMPLE_VIDEO, 16, 1, 0, 1, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 5, 'Mexican Bowl',
 'Cilantro-lime rice loaded with spiced beans, charred corn, fresh salsa, cheese, and sour cream.',
 380.00, 1, '/assets/images/food-main.svg', @SAMPLE_VIDEO, 16, 1, 0, 2, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 5, 'Buddha Bowl',
 'Nourishing mix of warm grains, roasted seasonal vegetables, crisp greens, seeds, and tahini-lemon dressing.',
 400.00, 1, '/assets/images/food-main.svg', @SAMPLE_VIDEO, 16, 1, 1, 3, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 5, 'Hummus Platter',
 'Silky whipped classic hummus drizzled with olive oil, served with warm pita, olives, and crisp crudités.',
 450.00, 1, '/assets/images/food-starter.svg', @SAMPLE_VIDEO, 12, 1, 1, 4, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 5, 'Burrito Bowl',
 'Seasoned Mexican rice, fajita peppers, kidney beans, melted cheese, crisp tortilla strips, and salsa.',
 380.00, 1, '/assets/images/food-main.svg', @SAMPLE_VIDEO, 16, 1, 0, 5, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 5, 'Hum Pum Paneer Bowl',
 'Signature smoky cottage cheese cooked in velvety tomato-herb gravy over fragrant seasoned rice.',
 400.00, 1, '/assets/images/food-main.svg', @SAMPLE_VIDEO, 18, 1, 0, 6, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 5, 'Mexican Hot Pot',
 'Sizzling layered bowl of spiced Mexican rice, beans, molten cheese, roasted veggies, and crisp nachos.',
 400.00, 1, '/assets/images/food-main.svg', @SAMPLE_VIDEO, 18, 1, 0, 7, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),

-- ── 6. SIGNATURE MOCKTAILS (16 items: Mojitos, Iced Teas, Shakes, Bubble Teas)
-- Mojitos
(1, 6, 'Mint Mojito',
 'Mojito · Muddled garden mint leaves, fresh lime juice, raw sugar, and sparkling fizz over crushed ice.',
 200.00, 1, '/assets/images/food-drink.svg', NULL, 5, 1, 0, 1, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 6, 'Watermelon Mojito',
 'Mojito · Chilled fresh watermelon muddled with crisp mint, zesty lime, and sparkling soda.',
 220.00, 1, '/assets/images/food-drink.svg', @SAMPLE_VIDEO, 6, 1, 0, 2, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 6, 'Cranberry Mojito',
 'Mojito · Bright cranberry cooler layered with fresh mint sprigs, lime, and crushed ice.',
 220.00, 1, '/assets/images/food-drink.svg', @SAMPLE_VIDEO, 6, 1, 0, 3, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 6, 'Litchi Lemon Mojito',
 'Mojito · Sweet floral litchi paired with crisp lemon juice, garden mint, and bubbly fizz.',
 230.00, 1, '/assets/images/food-drink.svg', @SAMPLE_VIDEO, 6, 1, 0, 4, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 6, 'Chilli Guava Mojito',
 'Mojito · Refreshing pink guava with fresh mint, lime, and a lively spiced chilli-salt rim.',
 230.00, 1, '/assets/images/food-drink.svg', @SAMPLE_VIDEO, 6, 1, 1, 5, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
-- Iced Teas
(1, 6, 'Lemon Iced Tea',
 'Iced Tea · Classic cold-brewed black tea infused with zesty fresh lemon and light sweetness.',
 200.00, 1, '/assets/images/food-drink.svg', NULL, 5, 1, 0, 6, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 6, 'Peach Iced Tea',
 'Iced Tea · Smooth chilled black tea delicately sweetened with ripe juicy peach.',
 200.00, 1, '/assets/images/food-drink.svg', NULL, 5, 1, 0, 7, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
-- Shakes
(1, 6, 'Chocolate Chip Shake',
 'Thick Shake · Creamy chocolate milkshake blended generously with crunchy dark choco chips.',
 220.00, 1, '/assets/images/food-drink.svg', @SAMPLE_VIDEO, 7, 1, 0, 8, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 6, 'Oreo Shake',
 'Thick Shake · Smooth vanilla-chocolate shake loaded with crushed Oreo cookies and drizzle.',
 220.00, 1, '/assets/images/food-drink.svg', @SAMPLE_VIDEO, 7, 1, 0, 9, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 6, 'Kit Kat Shake',
 'Thick Shake · Rich malted chocolate shake whipped with crisp wafer Kit Kat bars.',
 230.00, 1, '/assets/images/food-drink.svg', @SAMPLE_VIDEO, 7, 1, 0, 10, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 6, 'Blueberry Shake',
 'Thick Shake · Velvety cream shake swirled with sweet-tart wild blueberry compote.',
 230.00, 1, '/assets/images/food-drink.svg', @SAMPLE_VIDEO, 7, 1, 0, 11, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 6, 'Nutella Shake',
 'Thick Shake · Decadent roasted hazelnut-cocoa Nutella blended silky with cold cream and milk.',
 260.00, 1, '/assets/images/food-drink.svg', @SAMPLE_VIDEO, 8, 1, 0, 12, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 6, 'Choco Brownie Shake',
 'Thick Shake · Indulgent dark chocolate shake spun thick with fudgy warm-baked brownie chunks.',
 250.00, 1, '/assets/images/food-drink.svg', @SAMPLE_VIDEO, 8, 1, 0, 13, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 6, 'Biscoff Shake',
 'Thick Shake · Caramelised Lotus Biscoff cookie butter whipped rich with cold cream and biscuit crumble.',
 260.00, 1, '/assets/images/food-drink.svg', @SAMPLE_VIDEO, 8, 1, 1, 14, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
-- Bubble Teas
(1, 6, 'Berry Blast Bubble Tea',
 'Bubble Tea · Chilled mixed-berry milk tea packed with juicy popping fruit boba pearls.',
 250.00, 1, '/assets/images/food-drink.svg', @SAMPLE_VIDEO, 7, 1, 1, 15, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)),
(1, 6, 'Cranberry Bubble Tea',
 'Bubble Tea · Crisp, refreshing cranberry iced brew topped with sweet popping boba pearls.',
 250.00, 1, '/assets/images/food-drink.svg', @SAMPLE_VIDEO, 7, 1, 0, 16, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3));

-- Verification output
SELECT c.CategoryId, c.CategoryName, COUNT(fi.FoodItemId) AS ItemCount,
       SUM(CASE WHEN fi.VideoPath IS NOT NULL THEN 1 ELSE 0 END) AS WithVideo
FROM `foodcategories` c
LEFT JOIN `fooditems` fi ON fi.CategoryId = c.CategoryId AND fi.IsDeleted = 0
GROUP BY c.CategoryId, c.CategoryName
ORDER BY c.DisplayOrder;

