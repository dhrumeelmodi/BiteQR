-- MySQL dump 10.13  Distrib 8.0.46, for Win64 (x86_64)
--
-- Host: localhost    Database: FirstTestDB
-- ------------------------------------------------------
-- Server version	8.0.46

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Current Database: `FirstTestDB`
--

/*!40000 DROP DATABASE IF EXISTS `FirstTestDB`*/;

CREATE DATABASE /*!32312 IF NOT EXISTS*/ `FirstTestDB` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci */ /*!80016 DEFAULT ENCRYPTION='N' */;

USE `FirstTestDB`;

--
-- Table structure for table `adminotpverifications`
--

DROP TABLE IF EXISTS `adminotpverifications`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `adminotpverifications` (
  `AdminOtpId` bigint NOT NULL AUTO_INCREMENT,
  `RestaurantId` int DEFAULT NULL,
  `AdminUserId` int NOT NULL,
  `Email` varchar(150) NOT NULL,
  `Purpose` tinyint unsigned NOT NULL DEFAULT '1' COMMENT '1=PasswordReset',
  `OtpHash` varchar(128) NOT NULL,
  `SessionBindingHash` varchar(128) NOT NULL,
  `ExpiresAtUtc` datetime(3) NOT NULL,
  `AttemptCount` int NOT NULL DEFAULT '0',
  `MaxAttempts` int NOT NULL DEFAULT '5',
  `IsConsumed` tinyint(1) NOT NULL DEFAULT '0',
  `ConsumedAtUtc` datetime(3) DEFAULT NULL,
  `LastSentAtUtc` datetime(3) NOT NULL,
  `RequestsInWindow` int NOT NULL DEFAULT '1',
  `WindowStartedAtUtc` datetime(3) NOT NULL,
  `ClientIpAddress` varchar(64) DEFAULT NULL,
  `CreatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`AdminOtpId`),
  KEY `IX_AdminOtp_Lookup` (`Email`,`Purpose`,`AdminOtpId`),
  KEY `IX_AdminOtp_User` (`AdminUserId`),
  KEY `IX_AdminOtp_Expires` (`ExpiresAtUtc`),
  CONSTRAINT `FK_AdminOtp_AdminUsers` FOREIGN KEY (`AdminUserId`) REFERENCES `adminusers` (`AdminUserId`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `adminotpverifications`
--

LOCK TABLES `adminotpverifications` WRITE;
/*!40000 ALTER TABLE `adminotpverifications` DISABLE KEYS */;
/*!40000 ALTER TABLE `adminotpverifications` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `adminusers`
--

DROP TABLE IF EXISTS `adminusers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `adminusers` (
  `AdminUserId` int NOT NULL AUTO_INCREMENT,
  `RestaurantId` int NOT NULL,
  `Username` varchar(80) NOT NULL,
  `Email` varchar(150) NOT NULL,
  `FullName` varchar(120) NOT NULL,
  `PasswordHash` varchar(350) NOT NULL,
  `FailedLoginAttempts` int NOT NULL DEFAULT '0',
  `LockoutEndUtc` datetime(3) DEFAULT NULL,
  `LastLoginAt` datetime(3) DEFAULT NULL,
  `IsActive` tinyint(1) NOT NULL DEFAULT '1',
  `IsDeleted` tinyint(1) NOT NULL DEFAULT '0',
  `CreatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `UpdatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`AdminUserId`),
  UNIQUE KEY `UQ_AdminUsers_Username` (`Username`),
  UNIQUE KEY `UQ_AdminUsers_Email` (`Email`),
  KEY `IX_AdminUsers_RestaurantId` (`RestaurantId`),
  CONSTRAINT `FK_AdminUsers_Restaurants` FOREIGN KEY (`RestaurantId`) REFERENCES `restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `adminusers`
--

LOCK TABLES `adminusers` WRITE;
/*!40000 ALTER TABLE `adminusers` DISABLE KEYS */;
INSERT INTO `adminusers` VALUES (1,1,'superadmin','superadmin@bite.local','Super Admin','PBKDF2$SHA512$210000$CL9hJ/+0w/RmT8H4TBUXJQ==$ZHnBAXdFJVRx8Y2UIJGxT0waUs6SdsjAT0ejJaHhsXM=',0,NULL,'2026-12-21 08:31:15.250',1,0,'2026-12-21 08:28:40.773','2026-12-21 08:31:15.250');
/*!40000 ALTER TABLE `adminusers` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `auditlogs`
--

DROP TABLE IF EXISTS `auditlogs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `auditlogs` (
  `AuditLogId` bigint NOT NULL AUTO_INCREMENT,
  `RestaurantId` int DEFAULT NULL,
  `AdminUserId` int DEFAULT NULL,
  `ActorType` varchar(30) NOT NULL,
  `Action` varchar(100) NOT NULL,
  `EntityType` varchar(60) NOT NULL,
  `EntityId` varchar(64) DEFAULT NULL,
  `CorrelationId` varchar(64) DEFAULT NULL,
  `IpAddress` varchar(64) DEFAULT NULL,
  `DetailsJson` json DEFAULT NULL,
  `CreatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`AuditLogId`),
  KEY `IX_AuditLogs_Rest_CreatedAt` (`RestaurantId`,`CreatedAt`),
  KEY `IX_AuditLogs_CorrelationId` (`CorrelationId`),
  KEY `FK_AuditLogs_AdminUsers` (`AdminUserId`),
  CONSTRAINT `FK_AuditLogs_AdminUsers` FOREIGN KEY (`AdminUserId`) REFERENCES `adminusers` (`AdminUserId`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `FK_AuditLogs_Restaurants` FOREIGN KEY (`RestaurantId`) REFERENCES `restaurants` (`RestaurantId`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `auditlogs`
--

LOCK TABLES `auditlogs` WRITE;
/*!40000 ALTER TABLE `auditlogs` DISABLE KEYS */;
INSERT INTO `auditlogs` VALUES (1,NULL,NULL,'Admin','LOGIN_FAILED_UNKNOWN','AdminUser',NULL,'40000004-0008-f600-b63f-84710c7967bb','::1',NULL,'2026-12-21 08:31:08.601'),(2,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','4000000a-0006-f800-b63f-84710c7967bb','::1',NULL,'2026-12-21 08:31:15.366');
/*!40000 ALTER TABLE `auditlogs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `customerotpverifications`
--

DROP TABLE IF EXISTS `customerotpverifications`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `customerotpverifications` (
  `OtpVerificationId` bigint NOT NULL AUTO_INCREMENT,
  `RestaurantId` int NOT NULL,
  `MobileNumber` varchar(20) NOT NULL,
  `Purpose` tinyint unsigned NOT NULL DEFAULT '1',
  `OtpHash` varchar(128) NOT NULL,
  `SessionBindingHash` varchar(128) NOT NULL,
  `ExpiresAtUtc` datetime(3) NOT NULL,
  `AttemptCount` int NOT NULL DEFAULT '0',
  `MaxAttempts` int NOT NULL DEFAULT '5',
  `IsConsumed` tinyint(1) NOT NULL DEFAULT '0',
  `ConsumedAtUtc` datetime(3) DEFAULT NULL,
  `LastSentAtUtc` datetime(3) NOT NULL,
  `RequestsInWindow` int NOT NULL DEFAULT '1',
  `WindowStartedAtUtc` datetime(3) NOT NULL,
  `ClientIpAddress` varchar(64) DEFAULT NULL,
  `CreatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`OtpVerificationId`),
  KEY `IX_CustomerOtp_Lookup` (`RestaurantId`,`MobileNumber`,`Purpose`,`OtpVerificationId`),
  KEY `IX_CustomerOtp_Expires` (`ExpiresAtUtc`),
  CONSTRAINT `FK_CustomerOtp_Restaurants` FOREIGN KEY (`RestaurantId`) REFERENCES `restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `customerotpverifications`
--

LOCK TABLES `customerotpverifications` WRITE;
/*!40000 ALTER TABLE `customerotpverifications` DISABLE KEYS */;
/*!40000 ALTER TABLE `customerotpverifications` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `customers`
--

DROP TABLE IF EXISTS `customers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `customers` (
  `CustomerId` bigint NOT NULL AUTO_INCREMENT,
  `RestaurantId` int NOT NULL,
  `CustomerName` varchar(120) NOT NULL,
  `MobileNumber` varchar(20) NOT NULL,
  `Email` varchar(150) DEFAULT NULL,
  `CreatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `UpdatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`CustomerId`),
  UNIQUE KEY `UQ_Customers_Rest_Mobile` (`RestaurantId`,`MobileNumber`),
  KEY `IX_Customers_Name` (`RestaurantId`,`CustomerName`),
  CONSTRAINT `FK_Customers_Restaurants` FOREIGN KEY (`RestaurantId`) REFERENCES `restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `customers`
--

LOCK TABLES `customers` WRITE;
/*!40000 ALTER TABLE `customers` DISABLE KEYS */;
INSERT INTO `customers` VALUES (1,1,'Aarav Patel','9825012345','aarav@example.local','2026-12-21 08:33:51.907','2026-12-21 08:33:51.907'),(2,1,'Meera Shah','9898011223','meera@example.local','2026-12-21 08:33:51.907','2026-12-21 08:33:51.907'),(3,1,'Rohan Desai','9727099887',NULL,'2026-12-21 08:33:51.907','2026-12-21 08:33:51.907'),(4,1,'Priya Mehta','9876543210','priya@example.local','2026-12-21 08:33:51.907','2026-12-21 08:33:51.907'),(5,1,'Kabir Joshi','9909988776',NULL,'2026-12-21 08:33:51.907','2026-12-21 08:33:51.907');
/*!40000 ALTER TABLE `customers` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `foodcategories`
--

DROP TABLE IF EXISTS `foodcategories`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `foodcategories` (
  `CategoryId` int NOT NULL AUTO_INCREMENT,
  `RestaurantId` int NOT NULL,
  `CategoryName` varchar(100) NOT NULL,
  `Description` varchar(300) DEFAULT NULL,
  `DisplayOrder` int NOT NULL DEFAULT '0',
  `IsActive` tinyint(1) NOT NULL DEFAULT '1',
  `IsDeleted` tinyint(1) NOT NULL DEFAULT '0',
  `CreatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `UpdatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`CategoryId`),
  UNIQUE KEY `UQ_FoodCategories_Rest_Name` (`RestaurantId`,`CategoryName`),
  KEY `IX_FoodCategories_Display` (`RestaurantId`,`IsActive`,`IsDeleted`,`DisplayOrder`),
  CONSTRAINT `FK_FoodCategories_Restaurants` FOREIGN KEY (`RestaurantId`) REFERENCES `restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `foodcategories`
--

LOCK TABLES `foodcategories` WRITE;
/*!40000 ALTER TABLE `foodcategories` DISABLE KEYS */;
INSERT INTO `foodcategories` VALUES (1,1,'Starters & Appetizers','Crispy bites and small plates to start your meal',1,1,0,'2026-12-21 08:33:51.898','2026-12-21 08:33:51.898'),(2,1,'Main Course','Signature curries, tandoor classics and chef specials',2,1,0,'2026-12-21 08:33:51.898','2026-12-21 08:33:51.898'),(3,1,'Breads & Rice','Freshly baked naans, rotis and aromatic biryanis',3,1,0,'2026-12-21 08:33:51.898','2026-12-21 08:33:51.898'),(4,1,'Beverages','Refreshing mocktails, lassi and chilled drinks',4,1,0,'2026-12-21 08:33:51.898','2026-12-21 08:33:51.898'),(5,1,'Desserts','Warm traditional sweets and handcrafted treats',5,1,0,'2026-12-21 08:33:51.898','2026-12-21 08:33:51.898');
/*!40000 ALTER TABLE `foodcategories` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `fooditems`
--

DROP TABLE IF EXISTS `fooditems`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `fooditems` (
  `FoodItemId` int NOT NULL AUTO_INCREMENT,
  `RestaurantId` int NOT NULL,
  `CategoryId` int NOT NULL,
  `ItemName` varchar(150) NOT NULL,
  `Description` varchar(500) DEFAULT NULL,
  `Price` decimal(12,2) NOT NULL,
  `FoodType` tinyint unsigned NOT NULL DEFAULT '1' COMMENT '1=Veg,2=NonVeg,3=Egg,4=Vegan',
  `ImagePath` varchar(300) DEFAULT NULL,
  `PreparationMinutes` int NOT NULL DEFAULT '15',
  `IsAvailable` tinyint(1) NOT NULL DEFAULT '1',
  `IsFeatured` tinyint(1) NOT NULL DEFAULT '0',
  `DisplayOrder` int NOT NULL DEFAULT '0',
  `IsActive` tinyint(1) NOT NULL DEFAULT '1',
  `IsDeleted` tinyint(1) NOT NULL DEFAULT '0',
  `CreatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `UpdatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`FoodItemId`),
  KEY `IX_FoodItems_Menu` (`RestaurantId`,`CategoryId`,`IsActive`,`IsDeleted`,`DisplayOrder`),
  KEY `IX_FoodItems_Available` (`RestaurantId`,`IsAvailable`,`IsActive`),
  KEY `FK_FoodItems_Categories` (`CategoryId`),
  CONSTRAINT `FK_FoodItems_Categories` FOREIGN KEY (`CategoryId`) REFERENCES `foodcategories` (`CategoryId`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `FK_FoodItems_Restaurants` FOREIGN KEY (`RestaurantId`) REFERENCES `restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `CHK_FoodItems_Price` CHECK ((`Price` >= 0.00))
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `fooditems`
--

LOCK TABLES `fooditems` WRITE;
/*!40000 ALTER TABLE `fooditems` DISABLE KEYS */;
INSERT INTO `fooditems` VALUES (1,1,1,'Paneer Tikka Platter','Char-grilled cottage cheese cubes marinated in smoked hung curd and spices.',280.00,1,'/assets/images/food-starter.svg',15,1,1,1,1,0,'2026-12-21 08:33:51.902','2026-12-21 08:33:51.902'),(2,1,1,'Crispy Corn & Pepper','Golden sweet corn kernels tossed with cracked pepper, scallions and lime.',220.00,4,'/assets/images/food-starter.svg',12,1,0,2,1,0,'2026-12-21 08:33:51.902','2026-12-21 08:33:51.902'),(3,1,1,'Chicken Malai Kebab','Succulent chicken morsels roasted in creamy cardamom cashew marinade.',340.00,2,'/assets/images/food-nonveg.svg',18,1,1,3,1,0,'2026-12-21 08:33:51.902','2026-12-21 08:33:51.902'),(4,1,2,'Butter Paneer Masala','Velvety tomato-cashew gravy finished with cultured butter and kasuri methi.',360.00,1,'/assets/images/food-main.svg',20,1,1,1,1,0,'2026-12-21 08:33:51.902','2026-12-21 08:33:51.902'),(5,1,2,'Dal Makhani Signature','24-hour slow-simmered black lentils with roasted garlic and cream.',310.00,1,'/assets/images/food-main.svg',15,1,0,2,1,0,'2026-12-21 08:33:51.902','2026-12-21 08:33:51.902'),(6,1,2,'Classic Butter Chicken','Tandoor-roasted chicken tikka simmered in rich spiced makhani sauce.',420.00,2,'/assets/images/food-nonveg.svg',22,1,1,3,1,0,'2026-12-21 08:33:51.902','2026-12-21 08:33:51.902'),(7,1,3,'Garlic Butter Naan','Clay-oven leavened flatbread brushed with garlic herb butter.',75.00,1,'/assets/images/food-bread.svg',8,1,0,1,1,0,'2026-12-21 08:33:51.902','2026-12-21 08:33:51.902'),(8,1,3,'Hyderabadi Veg Biryani','Long-grain basmati rice layered with saffron, mint and seasonal vegetables.',330.00,1,'/assets/images/food-bread.svg',20,1,1,2,1,0,'2026-12-21 08:33:51.902','2026-12-21 08:33:51.902'),(9,1,3,'Chicken Dum Biryani','Aromatic sealed-pot biryani served with roasted cumin raita.',390.00,2,'/assets/images/food-nonveg.svg',25,1,0,3,1,0,'2026-12-21 08:33:51.902','2026-12-21 08:33:51.902'),(10,1,4,'Fresh Mint Lime Cooler','Chilled soda infused with crushed garden mint, lime juice and black salt.',140.00,4,'/assets/images/food-drink.svg',5,1,0,1,1,0,'2026-12-21 08:33:51.902','2026-12-21 08:33:51.902'),(11,1,4,'Mango Kesaria Lassi','Thick churned yogurt smoothie blended with Alphonso mango and saffron.',165.00,1,'/assets/images/food-drink.svg',6,1,1,2,1,0,'2026-12-21 08:33:51.902','2026-12-21 08:33:51.902'),(12,1,5,'Warm Gulab Jamun','Cardamom-scented milk dumplings soaked in warm rose-saffron syrup.',150.00,1,'/assets/images/food-dessert.svg',8,1,0,1,1,0,'2026-12-21 08:33:51.902','2026-12-21 08:33:51.902');
/*!40000 ALTER TABLE `fooditems` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `orderitems`
--

DROP TABLE IF EXISTS `orderitems`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `orderitems` (
  `OrderItemId` bigint NOT NULL AUTO_INCREMENT,
  `OrderId` bigint NOT NULL,
  `FoodItemId` int NOT NULL,
  `ItemNameSnapshot` varchar(150) NOT NULL,
  `FoodTypeSnapshot` tinyint unsigned NOT NULL,
  `UnitPriceSnapshot` decimal(12,2) NOT NULL,
  `Quantity` int NOT NULL,
  `LineTotal` decimal(12,2) NOT NULL,
  PRIMARY KEY (`OrderItemId`),
  KEY `IX_OrderItems_OrderId` (`OrderId`),
  KEY `IX_OrderItems_FoodItemId` (`FoodItemId`),
  CONSTRAINT `FK_OrderItems_FoodItems` FOREIGN KEY (`FoodItemId`) REFERENCES `fooditems` (`FoodItemId`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `FK_OrderItems_Orders` FOREIGN KEY (`OrderId`) REFERENCES `orders` (`OrderId`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `CHK_OrderItems_Money` CHECK (((`UnitPriceSnapshot` >= 0.00) and (`LineTotal` >= 0.00))),
  CONSTRAINT `CHK_OrderItems_Qty` CHECK (((`Quantity` >= 1) and (`Quantity` <= 100)))
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `orderitems`
--

LOCK TABLES `orderitems` WRITE;
/*!40000 ALTER TABLE `orderitems` DISABLE KEYS */;
INSERT INTO `orderitems` VALUES (1,1,1,'Paneer Tikka Platter',1,280.00,1,280.00),(2,1,4,'Butter Paneer Masala',1,360.00,1,360.00),(3,2,6,'Classic Butter Chicken',2,420.00,1,420.00),(4,2,7,'Garlic Butter Naan',1,75.00,2,150.00),(5,2,8,'Hyderabadi Veg Biryani',1,325.00,1,325.00),(6,3,9,'Chicken Dum Biryani',2,390.00,2,780.00),(7,4,3,'Chicken Malai Kebab',2,340.00,1,340.00),(8,5,8,'Hyderabadi Veg Biryani',1,330.00,1,330.00),(9,5,11,'Mango Kesaria Lassi',1,165.00,1,165.00),(10,6,6,'Classic Butter Chicken',2,420.00,1,420.00),(11,6,3,'Chicken Malai Kebab',2,340.00,1,340.00),(12,7,4,'Butter Paneer Masala',1,360.00,1,360.00),(13,7,12,'Warm Gulab Jamun',1,150.00,1,150.00),(14,8,2,'Crispy Corn & Pepper',4,220.00,2,440.00),(15,8,10,'Fresh Mint Lime Cooler',4,140.00,1,140.00);
/*!40000 ALTER TABLE `orderitems` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `orders`
--

DROP TABLE IF EXISTS `orders`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `orders` (
  `OrderId` bigint NOT NULL AUTO_INCREMENT,
  `OrderNumber` varchar(32) NOT NULL,
  `RestaurantId` int NOT NULL,
  `TableId` int NOT NULL,
  `CustomerId` bigint NOT NULL,
  `Status` tinyint unsigned NOT NULL DEFAULT '1' COMMENT '1=Pending,2=Accepted,3=Preparing,4=Ready,5=Completed,6=Cancelled',
  `IsDirectOrder` tinyint(1) NOT NULL DEFAULT '1' COMMENT '1=Direct order placed without SMS OTP',
  `SubtotalAmount` decimal(12,2) NOT NULL DEFAULT '0.00',
  `TaxRatePercent` decimal(5,2) NOT NULL DEFAULT '0.00',
  `TaxAmount` decimal(12,2) NOT NULL DEFAULT '0.00',
  `GrandTotal` decimal(12,2) NOT NULL DEFAULT '0.00',
  `SpecialInstructions` varchar(500) DEFAULT NULL,
  `CancelReason` varchar(300) DEFAULT NULL,
  `OrderedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `AcceptedAt` datetime(3) DEFAULT NULL,
  `PreparingAt` datetime(3) DEFAULT NULL,
  `ReadyAt` datetime(3) DEFAULT NULL,
  `CompletedAt` datetime(3) DEFAULT NULL,
  `CancelledAt` datetime(3) DEFAULT NULL,
  `CreatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `UpdatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`OrderId`),
  UNIQUE KEY `UQ_Orders_OrderNumber` (`OrderNumber`),
  KEY `IX_Orders_Rest_OrderedAt` (`RestaurantId`,`OrderedAt`),
  KEY `IX_Orders_Rest_Status_OrderedAt` (`RestaurantId`,`Status`,`OrderedAt`),
  KEY `IX_Orders_Table_Status` (`TableId`,`Status`),
  KEY `IX_Orders_Customer` (`CustomerId`,`OrderedAt`),
  CONSTRAINT `FK_Orders_Customers` FOREIGN KEY (`CustomerId`) REFERENCES `customers` (`CustomerId`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `FK_Orders_Restaurants` FOREIGN KEY (`RestaurantId`) REFERENCES `restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `FK_Orders_Tables` FOREIGN KEY (`TableId`) REFERENCES `restauranttables` (`TableId`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `CHK_Orders_Amounts` CHECK (((`SubtotalAmount` >= 0.00) and (`TaxAmount` >= 0.00) and (`GrandTotal` >= 0.00)))
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `orders`
--

LOCK TABLES `orders` WRITE;
/*!40000 ALTER TABLE `orders` DISABLE KEYS */;
INSERT INTO `orders` VALUES (1,'ORD-20261217-BIT001',1,1,1,5,1,640.00,0.00,0.00,640.00,NULL,NULL,'2026-12-17 08:33:51.910','2026-12-17 08:33:51.910','2026-12-17 08:33:51.910','2026-12-17 08:33:51.910','2026-12-17 08:33:51.910',NULL,'2026-12-21 08:33:51.910','2026-12-21 08:33:51.910'),(2,'ORD-20261218-BIT002',1,2,2,5,1,895.00,0.00,0.00,895.00,'Extra butter on naan',NULL,'2026-12-18 08:33:51.910','2026-12-18 08:33:51.910','2026-12-18 08:33:51.910','2026-12-18 08:33:51.910','2026-12-18 08:33:51.910',NULL,'2026-12-21 08:33:51.910','2026-12-21 08:33:51.910'),(3,'ORD-20261219-BIT003',1,5,4,5,1,780.00,0.00,0.00,780.00,NULL,NULL,'2026-12-19 08:33:51.910','2026-12-19 08:33:51.910','2026-12-19 08:33:51.910','2026-12-19 08:33:51.910','2026-12-19 08:33:51.910',NULL,'2026-12-21 08:33:51.910','2026-12-21 08:33:51.910'),(4,'ORD-20261220-BIT004',1,6,5,6,1,340.00,0.00,0.00,340.00,NULL,'Guest changed mind','2026-12-20 08:33:51.910',NULL,NULL,NULL,NULL,'2026-12-20 08:33:51.910','2026-12-21 08:33:51.910','2026-12-21 08:33:51.910'),(5,'ORD-20261221-BIT005',1,1,1,4,1,495.00,0.00,0.00,495.00,'Serve lassi chilled',NULL,'2026-12-21 07:53:51.910','2026-12-21 07:56:51.910','2026-12-21 08:01:51.910','2026-12-21 08:23:51.910',NULL,NULL,'2026-12-21 08:33:51.910','2026-12-21 08:33:51.910'),(6,'ORD-20261221-BIT006',1,2,2,3,1,760.00,0.00,0.00,760.00,'Medium spicy',NULL,'2026-12-21 08:11:51.910','2026-12-21 08:13:51.910','2026-12-21 08:17:51.910',NULL,NULL,NULL,'2026-12-21 08:33:51.910','2026-12-21 08:33:51.910'),(7,'ORD-20261221-BIT007',1,3,3,2,1,510.00,0.00,0.00,510.00,NULL,NULL,'2026-12-21 08:23:51.910','2026-12-21 08:25:51.910',NULL,NULL,NULL,NULL,'2026-12-21 08:33:51.910','2026-12-21 08:33:51.910'),(8,'ORD-20261221-BIT008',1,4,4,1,1,580.00,0.00,0.00,580.00,'Less oil, no onions',NULL,'2026-12-21 08:31:51.910',NULL,NULL,NULL,NULL,NULL,'2026-12-21 08:33:51.910','2026-12-21 08:33:51.910');
/*!40000 ALTER TABLE `orders` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `orderstatushistory`
--

DROP TABLE IF EXISTS `orderstatushistory`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `orderstatushistory` (
  `HistoryId` bigint NOT NULL AUTO_INCREMENT,
  `OrderId` bigint NOT NULL,
  `PreviousStatus` tinyint unsigned DEFAULT NULL,
  `NewStatus` tinyint unsigned NOT NULL,
  `ChangedByAdminUserId` int DEFAULT NULL,
  `Remarks` varchar(300) DEFAULT NULL,
  `ChangedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`HistoryId`),
  KEY `IX_OrderStatusHistory_OrderId` (`OrderId`,`ChangedAt`),
  KEY `FK_OrderStatusHistory_AdminUsers` (`ChangedByAdminUserId`),
  CONSTRAINT `FK_OrderStatusHistory_AdminUsers` FOREIGN KEY (`ChangedByAdminUserId`) REFERENCES `adminusers` (`AdminUserId`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `FK_OrderStatusHistory_Orders` FOREIGN KEY (`OrderId`) REFERENCES `orders` (`OrderId`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `orderstatushistory`
--

LOCK TABLES `orderstatushistory` WRITE;
/*!40000 ALTER TABLE `orderstatushistory` DISABLE KEYS */;
INSERT INTO `orderstatushistory` VALUES (1,1,NULL,1,NULL,'Order placed directly by customer','2026-12-17 08:33:51.916'),(2,1,1,5,1,'Completed & served','2026-12-17 08:33:51.916'),(3,2,NULL,1,NULL,'Order placed directly by customer','2026-12-18 08:33:51.916'),(4,2,1,5,1,'Completed & served','2026-12-18 08:33:51.916'),(5,3,NULL,1,NULL,'Order placed directly by customer','2026-12-19 08:33:51.916'),(6,3,1,5,1,'Completed & served','2026-12-19 08:33:51.916'),(7,4,NULL,1,NULL,'Order placed directly by customer','2026-12-20 08:33:51.916'),(8,4,1,6,1,'Guest changed mind','2026-12-20 08:33:51.916'),(9,5,NULL,1,NULL,'Order placed directly by customer','2026-12-21 07:53:51.916'),(10,5,1,4,1,'Ready for table T01','2026-12-21 08:23:51.916'),(11,6,NULL,1,NULL,'Order placed directly by customer','2026-12-21 08:11:51.916'),(12,6,1,3,1,'Preparing in kitchen','2026-12-21 08:17:51.916'),(13,7,NULL,1,NULL,'Order placed directly by customer','2026-12-21 08:23:51.916'),(14,7,1,2,1,'Accepted by counter','2026-12-21 08:25:51.916'),(15,8,NULL,1,NULL,'Order placed directly by customer','2026-12-21 08:31:51.916');
/*!40000 ALTER TABLE `orderstatushistory` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `paymenttransactions`
--

DROP TABLE IF EXISTS `paymenttransactions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `paymenttransactions` (
  `PaymentTransactionId` bigint NOT NULL AUTO_INCREMENT,
  `OrderId` bigint NOT NULL,
  `Provider` varchar(50) NOT NULL,
  `ExternalReference` varchar(120) DEFAULT NULL,
  `Amount` decimal(12,2) NOT NULL,
  `CurrencyCode` varchar(10) NOT NULL DEFAULT 'INR',
  `Status` tinyint unsigned NOT NULL DEFAULT '1' COMMENT '1=Pending,2=Authorized,3=Paid,4=Failed,5=Refunded',
  `CreatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `UpdatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`PaymentTransactionId`),
  UNIQUE KEY `UQ_PaymentTransactions_ExtRef` (`Provider`,`ExternalReference`),
  KEY `IX_PaymentTransactions_OrderId` (`OrderId`),
  CONSTRAINT `FK_PaymentTransactions_Orders` FOREIGN KEY (`OrderId`) REFERENCES `orders` (`OrderId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `paymenttransactions`
--

LOCK TABLES `paymenttransactions` WRITE;
/*!40000 ALTER TABLE `paymenttransactions` DISABLE KEYS */;
/*!40000 ALTER TABLE `paymenttransactions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `refreshtokens`
--

DROP TABLE IF EXISTS `refreshtokens`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `refreshtokens` (
  `RefreshTokenId` bigint NOT NULL AUTO_INCREMENT,
  `AdminUserId` int NOT NULL,
  `TokenHash` varchar(128) NOT NULL,
  `ExpiresAtUtc` datetime(3) NOT NULL,
  `IsRevoked` tinyint(1) NOT NULL DEFAULT '0',
  `RevokedAtUtc` datetime(3) DEFAULT NULL,
  `CreatedByIp` varchar(64) DEFAULT NULL,
  `CreatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`RefreshTokenId`),
  UNIQUE KEY `UQ_RefreshTokens_TokenHash` (`TokenHash`),
  KEY `IX_RefreshTokens_AdminUserId` (`AdminUserId`),
  KEY `IX_RefreshTokens_ExpiresAtUtc` (`ExpiresAtUtc`),
  CONSTRAINT `FK_RefreshTokens_AdminUsers` FOREIGN KEY (`AdminUserId`) REFERENCES `adminusers` (`AdminUserId`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `refreshtokens`
--

LOCK TABLES `refreshtokens` WRITE;
/*!40000 ALTER TABLE `refreshtokens` DISABLE KEYS */;
INSERT INTO `refreshtokens` VALUES (1,1,'ed2acd4105747c7cd0a7c960b7034a68a3ea6a7a0ce80ad8ab8414374ce1a45ebe782ae5afe8f934ddc7b3cfd8f2079cd1ab44e97b2d418fbbaa6a52f6e9cdb9','2026-12-28 08:31:15.349',1,'2026-12-21 08:31:29.300','::1','2026-12-21 08:31:15.358');
/*!40000 ALTER TABLE `refreshtokens` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `restaurants`
--

DROP TABLE IF EXISTS `restaurants`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `restaurants` (
  `RestaurantId` int NOT NULL AUTO_INCREMENT,
  `Name` varchar(150) NOT NULL,
  `Tagline` varchar(250) DEFAULT NULL,
  `LogoPath` varchar(300) DEFAULT NULL,
  `Address` varchar(300) DEFAULT NULL,
  `City` varchar(100) DEFAULT NULL,
  `State` varchar(100) DEFAULT NULL,
  `PostalCode` varchar(20) DEFAULT NULL,
  `Phone` varchar(25) DEFAULT NULL,
  `Email` varchar(150) DEFAULT NULL,
  `GstNumber` varchar(30) DEFAULT NULL,
  `TaxRatePercent` decimal(5,2) NOT NULL DEFAULT '5.00',
  `CurrencySymbol` varchar(8) NOT NULL DEFAULT '₹',
  `CurrencyCode` varchar(10) NOT NULL DEFAULT 'INR',
  `DietaryMode` tinyint unsigned NOT NULL DEFAULT '1' COMMENT '1=All, 2=PureVeg, 3=VegAndVegan',
  `ShowPrepTime` tinyint(1) NOT NULL DEFAULT '1' COMMENT '1=Show dish prep time to customers, 0=Hide',
  `IsActive` tinyint(1) NOT NULL DEFAULT '1',
  `CreatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `UpdatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`RestaurantId`),
  CONSTRAINT `CHK_Restaurants_TaxRate` CHECK (((`TaxRatePercent` >= 0.00) and (`TaxRatePercent` <= 50.00)))
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `restaurants`
--

LOCK TABLES `restaurants` WRITE;
/*!40000 ALTER TABLE `restaurants` DISABLE KEYS */;
INSERT INTO `restaurants` VALUES (1,'Bite','Freshly Crafted • Served at Your Table','/assets/images/restaurant-logo.svg',NULL,NULL,NULL,NULL,NULL,NULL,NULL,0.00,'₹','INR',1,1,1,'2026-12-21 08:28:40.769','2026-12-21 08:28:40.769');
/*!40000 ALTER TABLE `restaurants` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `restaurantsettings`
--

DROP TABLE IF EXISTS `restaurantsettings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `restaurantsettings` (
  `SettingId` int NOT NULL AUTO_INCREMENT,
  `RestaurantId` int NOT NULL,
  `SettingKey` varchar(80) NOT NULL,
  `SettingValue` varchar(500) NOT NULL,
  `Description` varchar(250) DEFAULT NULL,
  `UpdatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`SettingId`),
  UNIQUE KEY `UQ_RestaurantSettings_Rest_Key` (`RestaurantId`,`SettingKey`),
  CONSTRAINT `FK_RestaurantSettings_Restaurants` FOREIGN KEY (`RestaurantId`) REFERENCES `restaurants` (`RestaurantId`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `restaurantsettings`
--

LOCK TABLES `restaurantsettings` WRITE;
/*!40000 ALTER TABLE `restaurantsettings` DISABLE KEYS */;
INSERT INTO `restaurantsettings` VALUES (1,1,'LiveOrderPollIntervalSeconds','5','Polling interval in seconds for live order refresh','2026-12-21 08:28:40.780'),(2,1,'SoundAlertEnabled','false','Sound alert disabled','2026-12-21 08:28:40.780'),(3,1,'OrderPrefix','ORD','Prefix used when generating customer order numbers','2026-12-21 08:28:40.780'),(4,1,'AllowNewOrders','true','Master toggle to accept new QR orders','2026-12-21 08:28:40.780'),(5,1,'EstimatedPrepMinutes','20','Average order preparation time shown to customers','2026-12-21 08:28:40.780'),(6,1,'RequireCustomerOtp','false','Direct customer ordering without SMS OTP','2026-12-21 08:28:40.780');
/*!40000 ALTER TABLE `restaurantsettings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `restauranttables`
--

DROP TABLE IF EXISTS `restauranttables`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `restauranttables` (
  `TableId` int NOT NULL AUTO_INCREMENT,
  `RestaurantId` int NOT NULL,
  `TableNumber` varchar(20) NOT NULL,
  `TableLabel` varchar(80) NOT NULL,
  `Capacity` int NOT NULL DEFAULT '4',
  `FloorZone` varchar(60) DEFAULT NULL,
  `IsActive` tinyint(1) NOT NULL DEFAULT '1',
  `IsDeleted` tinyint(1) NOT NULL DEFAULT '0',
  `CreatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `UpdatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`TableId`),
  UNIQUE KEY `UQ_RestaurantTables_Rest_Num` (`RestaurantId`,`TableNumber`),
  KEY `IX_RestaurantTables_Active` (`RestaurantId`,`IsActive`,`IsDeleted`),
  CONSTRAINT `FK_RestaurantTables_Restaurants` FOREIGN KEY (`RestaurantId`) REFERENCES `restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `CHK_RestaurantTables_Capacity` CHECK (((`Capacity` >= 1) and (`Capacity` <= 100)))
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `restauranttables`
--

LOCK TABLES `restauranttables` WRITE;
/*!40000 ALTER TABLE `restauranttables` DISABLE KEYS */;
INSERT INTO `restauranttables` VALUES (1,1,'T01','Window Table 1',2,'Ground Floor',1,0,'2026-12-21 08:33:51.892','2026-12-21 08:33:51.892'),(2,1,'T02','Center Table 2',4,'Ground Floor',1,0,'2026-12-21 08:33:51.892','2026-12-21 08:33:51.892'),(3,1,'T03','Family Booth 3',6,'Ground Floor',1,0,'2026-12-21 08:33:51.892','2026-12-21 08:33:51.892'),(4,1,'T04','Garden Patio 4',4,'Outdoor',1,0,'2026-12-21 08:33:51.892','2026-12-21 08:33:51.892'),(5,1,'T05','Lounge Table 5',4,'First Floor',1,0,'2026-12-21 08:33:51.892','2026-12-21 08:33:51.892'),(6,1,'T06','Private Corner 6',8,'First Floor',1,0,'2026-12-21 08:33:51.892','2026-12-21 08:33:51.892');
/*!40000 ALTER TABLE `restauranttables` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `roles`
--

DROP TABLE IF EXISTS `roles`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `roles` (
  `RoleId` int NOT NULL AUTO_INCREMENT,
  `RoleName` varchar(50) NOT NULL,
  `Description` varchar(200) DEFAULT NULL,
  `IsActive` tinyint(1) NOT NULL DEFAULT '1',
  `CreatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`RoleId`),
  UNIQUE KEY `UQ_Roles_RoleName` (`RoleName`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `roles`
--

LOCK TABLES `roles` WRITE;
/*!40000 ALTER TABLE `roles` DISABLE KEYS */;
INSERT INTO `roles` VALUES (1,'SuperAdmin','Full system administration including settings and user control',1,'2026-12-21 08:28:40.765'),(2,'Admin','Order management, menu, tables, QR codes and business reports',1,'2026-12-21 08:28:40.765');
/*!40000 ALTER TABLE `roles` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `tableqrcodes`
--

DROP TABLE IF EXISTS `tableqrcodes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `tableqrcodes` (
  `QrCodeId` bigint NOT NULL AUTO_INCREMENT,
  `TableId` int NOT NULL,
  `RestaurantId` int NOT NULL,
  `Version` int NOT NULL,
  `TokenHash` varchar(128) NOT NULL,
  `TokenNonce` varchar(64) NOT NULL,
  `SignedTokenEncrypted` varchar(600) NOT NULL,
  `IsActive` tinyint(1) NOT NULL DEFAULT '1',
  `IssuedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `RevokedAt` datetime(3) DEFAULT NULL,
  `IssuedByAdminUserId` int DEFAULT NULL,
  PRIMARY KEY (`QrCodeId`),
  UNIQUE KEY `UQ_TableQrCodes_TokenHash` (`TokenHash`),
  UNIQUE KEY `UQ_TableQrCodes_Table_Version` (`TableId`,`Version`),
  KEY `IX_TableQrCodes_Table_Active` (`TableId`,`IsActive`),
  KEY `FK_TableQrCodes_Restaurants` (`RestaurantId`),
  KEY `FK_TableQrCodes_AdminUsers` (`IssuedByAdminUserId`),
  CONSTRAINT `FK_TableQrCodes_AdminUsers` FOREIGN KEY (`IssuedByAdminUserId`) REFERENCES `adminusers` (`AdminUserId`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `FK_TableQrCodes_Restaurants` FOREIGN KEY (`RestaurantId`) REFERENCES `restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `FK_TableQrCodes_Tables` FOREIGN KEY (`TableId`) REFERENCES `restauranttables` (`TableId`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `tableqrcodes`
--

LOCK TABLES `tableqrcodes` WRITE;
/*!40000 ALTER TABLE `tableqrcodes` DISABLE KEYS */;
/*!40000 ALTER TABLE `tableqrcodes` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `userroles`
--

DROP TABLE IF EXISTS `userroles`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `userroles` (
  `AdminUserId` int NOT NULL,
  `RoleId` int NOT NULL,
  `AssignedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `IsActive` tinyint(1) NOT NULL DEFAULT '1',
  `RevokedAtUtc` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`AdminUserId`,`RoleId`),
  KEY `IX_UserRoles_RoleId` (`RoleId`),
  CONSTRAINT `FK_UserRoles_AdminUsers` FOREIGN KEY (`AdminUserId`) REFERENCES `adminusers` (`AdminUserId`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `FK_UserRoles_Roles` FOREIGN KEY (`RoleId`) REFERENCES `roles` (`RoleId`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `userroles`
--

LOCK TABLES `userroles` WRITE;
/*!40000 ALTER TABLE `userroles` DISABLE KEYS */;
INSERT INTO `userroles` VALUES (1,1,'2026-12-21 08:28:40.776',1,NULL);
/*!40000 ALTER TABLE `userroles` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Dumping events for database 'FirstTestDB'
--

--
-- Dumping routines for database 'FirstTestDB'
--
/*!50003 DROP PROCEDURE IF EXISTS `sp_AdminOtp_GetLatest` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_AdminOtp_GetLatest`(
    IN p_Email VARCHAR(150),
    IN p_Purpose TINYINT UNSIGNED
)
BEGIN
    SELECT AdminOtpId, RestaurantId, AdminUserId, Email, Purpose, OtpHash,
           SessionBindingHash, ExpiresAtUtc, AttemptCount, MaxAttempts,
           IsConsumed, ConsumedAtUtc, LastSentAtUtc, RequestsInWindow,
           WindowStartedAtUtc, ClientIpAddress, CreatedAt
    FROM AdminOtpVerifications
    WHERE LOWER(Email) = LOWER(TRIM(p_Email))
      AND Purpose = p_Purpose
    ORDER BY AdminOtpId DESC
    LIMIT 1;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_AdminOtp_MarkConsumed` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_AdminOtp_MarkConsumed`(IN p_AdminOtpId BIGINT)
BEGIN
    UPDATE AdminOtpVerifications
    SET IsConsumed = 1,
        ConsumedAtUtc = UTC_TIMESTAMP(3)
    WHERE AdminOtpId = p_AdminOtpId;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_AdminOtp_RecordAttempt` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_AdminOtp_RecordAttempt`(IN p_AdminOtpId BIGINT)
BEGIN
    UPDATE AdminOtpVerifications
    SET AttemptCount = AttemptCount + 1
    WHERE AdminOtpId = p_AdminOtpId;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_AdminOtp_Save` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_AdminOtp_Save`(
    IN p_RestaurantId INT,
    IN p_AdminUserId INT,
    IN p_Email VARCHAR(150),
    IN p_Purpose TINYINT UNSIGNED,
    IN p_OtpHash VARCHAR(128),
    IN p_SessionBindingHash VARCHAR(128),
    IN p_ExpiresAtUtc DATETIME(3),
    IN p_MaxAttempts INT,
    IN p_RequestsInWindow INT,
    IN p_WindowStartedAtUtc DATETIME(3),
    IN p_ClientIpAddress VARCHAR(64),
    OUT p_AdminOtpId BIGINT
)
BEGIN
    INSERT INTO AdminOtpVerifications (
        RestaurantId, AdminUserId, Email, Purpose, OtpHash, SessionBindingHash,
        ExpiresAtUtc, AttemptCount, MaxAttempts, IsConsumed, LastSentAtUtc,
        RequestsInWindow, WindowStartedAtUtc, ClientIpAddress, CreatedAt
    )
    VALUES (
        p_RestaurantId, p_AdminUserId, LOWER(TRIM(p_Email)), p_Purpose, p_OtpHash, p_SessionBindingHash,
        p_ExpiresAtUtc, 0, p_MaxAttempts, 0, UTC_TIMESTAMP(3),
        p_RequestsInWindow, p_WindowStartedAtUtc, p_ClientIpAddress, UTC_TIMESTAMP(3)
    );
    SET p_AdminOtpId = LAST_INSERT_ID();
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Admin_Authenticate` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Admin_Authenticate`(IN p_UsernameOrEmail VARCHAR(150))
BEGIN
    SELECT u.AdminUserId, u.RestaurantId, u.Username, u.Email, u.FullName, u.PasswordHash,
           u.FailedLoginAttempts, u.LockoutEndUtc, u.LastLoginAt, u.IsActive, u.IsDeleted,
           u.CreatedAt, u.UpdatedAt,
           COALESCE(r.RoleName, 'Admin') AS RoleName
    FROM AdminUsers u
    LEFT JOIN UserRoles ur ON ur.AdminUserId = u.AdminUserId AND ur.IsActive = 1
    LEFT JOIN Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1
    WHERE (u.Username = p_UsernameOrEmail OR u.Email = p_UsernameOrEmail)
      AND u.IsDeleted = 0
    ORDER BY CASE WHEN r.RoleName = 'SuperAdmin' THEN 0 ELSE 1 END
    LIMIT 1;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Admin_Create` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Admin_Create`(
    IN p_RestaurantId INT,
    IN p_Username VARCHAR(80),
    IN p_Email VARCHAR(150),
    IN p_FullName VARCHAR(120),
    IN p_PasswordHash VARCHAR(350),
    IN p_RoleName VARCHAR(50),
    OUT p_NewAdminUserId INT
)
BEGIN
    DECLARE v_RoleId INT DEFAULT NULL;

    SELECT RoleId INTO v_RoleId FROM Roles WHERE RoleName = p_RoleName AND IsActive = 1 LIMIT 1;
    IF v_RoleId IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID_ROLE';
    END IF;

    INSERT INTO AdminUsers (
        RestaurantId, Username, Email, FullName, PasswordHash,
        FailedLoginAttempts, IsActive, IsDeleted, CreatedAt, UpdatedAt
    )
    VALUES (
        p_RestaurantId, LOWER(TRIM(p_Username)), LOWER(TRIM(p_Email)), TRIM(p_FullName),
        p_PasswordHash, 0, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)
    );
    SET p_NewAdminUserId = LAST_INSERT_ID();

    INSERT INTO UserRoles (AdminUserId, RoleId, AssignedAt)
    VALUES (p_NewAdminUserId, v_RoleId, UTC_TIMESTAMP(3));
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Admin_GetAllByRestaurant` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Admin_GetAllByRestaurant`(IN p_RestaurantId INT)
BEGIN
    SELECT u.AdminUserId, u.RestaurantId, u.Username, u.Email, u.FullName,
           COALESCE(r.RoleName, 'Admin') AS RoleName,
           u.FailedLoginAttempts, u.LockoutEndUtc, u.LastLoginAt,
           u.IsActive, u.CreatedAt, u.UpdatedAt
    FROM AdminUsers u
    LEFT JOIN UserRoles ur ON ur.AdminUserId = u.AdminUserId AND ur.IsActive = 1
    LEFT JOIN Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1
    WHERE u.RestaurantId = p_RestaurantId
      AND u.IsDeleted = 0
    ORDER BY CASE WHEN r.RoleName = 'SuperAdmin' THEN 0 ELSE 1 END, u.FullName;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Admin_GetByEmail` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Admin_GetByEmail`(IN p_Email VARCHAR(150))
BEGIN
    SELECT u.AdminUserId, u.RestaurantId, u.Username, u.Email, u.FullName, u.PasswordHash,
           u.FailedLoginAttempts, u.LockoutEndUtc, u.LastLoginAt, u.IsActive, u.IsDeleted,
           u.CreatedAt, u.UpdatedAt,
           COALESCE(r.RoleName, 'Admin') AS RoleName
    FROM AdminUsers u
    LEFT JOIN UserRoles ur ON ur.AdminUserId = u.AdminUserId AND ur.IsActive = 1
    LEFT JOIN Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1
    WHERE LOWER(u.Email) = LOWER(p_Email)
      AND u.IsDeleted = 0
    ORDER BY CASE WHEN r.RoleName = 'SuperAdmin' THEN 0 ELSE 1 END
    LIMIT 1;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Admin_GetById` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Admin_GetById`(IN p_AdminUserId INT)
BEGIN
    SELECT u.AdminUserId, u.RestaurantId, u.Username, u.Email, u.FullName, u.PasswordHash,
           u.FailedLoginAttempts, u.LockoutEndUtc, u.LastLoginAt, u.IsActive, u.IsDeleted,
           u.CreatedAt, u.UpdatedAt,
           COALESCE(r.RoleName, 'Admin') AS RoleName
    FROM AdminUsers u
    LEFT JOIN UserRoles ur ON ur.AdminUserId = u.AdminUserId AND ur.IsActive = 1
    LEFT JOIN Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1
    WHERE u.AdminUserId = p_AdminUserId AND u.IsDeleted = 0
    ORDER BY CASE WHEN r.RoleName = 'SuperAdmin' THEN 0 ELSE 1 END
    LIMIT 1;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Admin_RecordFailedLogin` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Admin_RecordFailedLogin`(
    IN p_AdminUserId INT,
    IN p_MaxAttempts INT,
    IN p_LockoutMinutes INT
)
BEGIN
    UPDATE AdminUsers
    SET FailedLoginAttempts = FailedLoginAttempts + 1,
        LockoutEndUtc = CASE
            WHEN FailedLoginAttempts + 1 >= p_MaxAttempts
                THEN DATE_ADD(UTC_TIMESTAMP(3), INTERVAL p_LockoutMinutes MINUTE)
            ELSE LockoutEndUtc
        END,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE AdminUserId = p_AdminUserId;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Admin_ResetLoginFailures` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Admin_ResetLoginFailures`(IN p_AdminUserId INT)
BEGIN
    UPDATE AdminUsers
    SET FailedLoginAttempts = 0,
        LockoutEndUtc = NULL,
        LastLoginAt = UTC_TIMESTAMP(3),
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE AdminUserId = p_AdminUserId;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Admin_RevokeAllRefreshTokens` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Admin_RevokeAllRefreshTokens`(IN p_AdminUserId INT)
BEGIN
    UPDATE RefreshTokens
    SET IsRevoked = 1, RevokedAtUtc = UTC_TIMESTAMP(3)
    WHERE AdminUserId = p_AdminUserId AND IsRevoked = 0;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Admin_SetActive` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Admin_SetActive`(
    IN p_RestaurantId INT,
    IN p_AdminUserId INT,
    IN p_IsActive TINYINT(1)
)
BEGIN
    UPDATE AdminUsers
    SET IsActive = p_IsActive,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND AdminUserId = p_AdminUserId
      AND IsDeleted = 0;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Admin_SoftDelete` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Admin_SoftDelete`(
    IN p_RestaurantId INT,
    IN p_AdminUserId INT
)
BEGIN
    UPDATE AdminUsers
    SET IsDeleted = 1,
        IsActive = 0,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND AdminUserId = p_AdminUserId
      AND IsDeleted = 0;

    UPDATE RefreshTokens
    SET IsRevoked = 1, RevokedAtUtc = UTC_TIMESTAMP(3)
    WHERE AdminUserId = p_AdminUserId AND IsRevoked = 0;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Admin_UnlockAccount` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Admin_UnlockAccount`(
    IN p_RestaurantId INT,
    IN p_AdminUserId INT
)
BEGIN
    UPDATE AdminUsers
    SET FailedLoginAttempts = 0,
        LockoutEndUtc = NULL,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND AdminUserId = p_AdminUserId
      AND IsDeleted = 0;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Admin_UpdateBySuperAdmin` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Admin_UpdateBySuperAdmin`(
    IN p_RestaurantId INT,
    IN p_AdminUserId INT,
    IN p_FullName VARCHAR(120),
    IN p_Email VARCHAR(150),
    IN p_RoleName VARCHAR(50),
    IN p_IsActive TINYINT(1)
)
BEGIN
    DECLARE v_RoleId INT DEFAULT NULL;

    SELECT RoleId INTO v_RoleId FROM Roles WHERE RoleName = p_RoleName AND IsActive = 1 LIMIT 1;
    IF v_RoleId IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID_ROLE';
    END IF;

    UPDATE AdminUsers
    SET FullName = TRIM(p_FullName),
        Email = LOWER(TRIM(p_Email)),
        IsActive = p_IsActive,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND AdminUserId = p_AdminUserId
      AND IsDeleted = 0;

    
    UPDATE UserRoles
    SET IsActive = 0, RevokedAtUtc = UTC_TIMESTAMP(3)
    WHERE AdminUserId = p_AdminUserId AND RoleId <> v_RoleId AND IsActive = 1;

    
    INSERT INTO UserRoles (AdminUserId, RoleId, AssignedAt, IsActive, RevokedAtUtc)
    VALUES (p_AdminUserId, v_RoleId, UTC_TIMESTAMP(3), 1, NULL)
    ON DUPLICATE KEY UPDATE
        IsActive = 1,
        RevokedAtUtc = NULL,
        AssignedAt = UTC_TIMESTAMP(3);
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Admin_UpdatePasswordHash` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Admin_UpdatePasswordHash`(
    IN p_AdminUserId INT,
    IN p_PasswordHash VARCHAR(350)
)
BEGIN
    UPDATE AdminUsers
    SET PasswordHash = p_PasswordHash,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE AdminUserId = p_AdminUserId;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Admin_UpdateProfile` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Admin_UpdateProfile`(
    IN p_RestaurantId INT,
    IN p_AdminUserId INT,
    IN p_FullName VARCHAR(120),
    IN p_Email VARCHAR(150)
)
BEGIN
    UPDATE AdminUsers
    SET FullName = TRIM(p_FullName),
        Email = LOWER(TRIM(p_Email)),
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND AdminUserId = p_AdminUserId
      AND IsDeleted = 0;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_AuditLog_GetPaged` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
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

    
    SELECT COUNT(*) AS TotalCount
    FROM AuditLogs a
    LEFT JOIN AdminUsers u ON u.AdminUserId = a.AdminUserId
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
           OR COALESCE(u.Username, '') LIKE CONCAT('%', p_SearchTerm, '%'));

    
    SELECT a.AuditLogId, a.RestaurantId, a.AdminUserId,
           COALESCE(u.FullName, CASE WHEN a.ActorType = 'Customer' THEN 'Customer (QR Guest)' ELSE 'System / Unknown' END) AS ActorName,
           COALESCE(u.Username, '-') AS ActorUsername,
           a.ActorType, a.Action, a.EntityType, a.EntityId,
           a.CorrelationId, a.IpAddress, a.DetailsJson, a.CreatedAt
    FROM AuditLogs a
    LEFT JOIN AdminUsers u ON u.AdminUserId = a.AdminUserId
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
           OR COALESCE(u.Username, '') LIKE CONCAT('%', p_SearchTerm, '%'))
    ORDER BY a.CreatedAt DESC, a.AuditLogId DESC
    LIMIT p_PageSize OFFSET v_Offset;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_AuditLog_Insert` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_AuditLog_Insert`(
    IN p_RestaurantId INT,
    IN p_AdminUserId INT,
    IN p_ActorType VARCHAR(30),
    IN p_Action VARCHAR(100),
    IN p_EntityType VARCHAR(60),
    IN p_EntityId VARCHAR(64),
    IN p_CorrelationId VARCHAR(64),
    IN p_IpAddress VARCHAR(64),
    IN p_DetailsJson JSON
)
BEGIN
    INSERT INTO AuditLogs (
        RestaurantId, AdminUserId, ActorType, Action, EntityType,
        EntityId, CorrelationId, IpAddress, DetailsJson, CreatedAt
    )
    VALUES (
        p_RestaurantId, p_AdminUserId, p_ActorType, p_Action, p_EntityType,
        p_EntityId, p_CorrelationId, p_IpAddress, p_DetailsJson, UTC_TIMESTAMP(3)
    );
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Category_Create` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Category_Create`(
    IN p_RestaurantId INT,
    IN p_CategoryName VARCHAR(100),
    IN p_Description VARCHAR(300),
    IN p_DisplayOrder INT,
    IN p_IsActive TINYINT(1),
    OUT p_NewCategoryId INT
)
BEGIN
    INSERT INTO FoodCategories (RestaurantId, CategoryName, Description, DisplayOrder, IsActive, IsDeleted, CreatedAt, UpdatedAt)
    VALUES (p_RestaurantId, p_CategoryName, p_Description, p_DisplayOrder, p_IsActive, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3));
    SET p_NewCategoryId = LAST_INSERT_ID();
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Category_GetAll` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Category_GetAll`(
    IN p_RestaurantId INT,
    IN p_IncludeInactive TINYINT(1)
)
BEGIN
    SELECT c.CategoryId, c.RestaurantId, c.CategoryName, c.Description, c.DisplayOrder,
           c.IsActive, c.IsDeleted, c.CreatedAt, c.UpdatedAt,
           (SELECT COUNT(*) FROM FoodItems fi
            WHERE fi.CategoryId = c.CategoryId AND fi.IsDeleted = 0) AS ItemCount
    FROM FoodCategories c
    WHERE c.RestaurantId = p_RestaurantId
      AND c.IsDeleted = 0
      AND (p_IncludeInactive = 1 OR c.IsActive = 1)
    ORDER BY c.DisplayOrder, c.CategoryName;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Category_GetById` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Category_GetById`(
    IN p_RestaurantId INT,
    IN p_CategoryId INT
)
BEGIN
    SELECT c.CategoryId, c.RestaurantId, c.CategoryName, c.Description, c.DisplayOrder,
           c.IsActive, c.IsDeleted, c.CreatedAt, c.UpdatedAt,
           (SELECT COUNT(*) FROM FoodItems fi
            WHERE fi.CategoryId = c.CategoryId AND fi.IsDeleted = 0) AS ItemCount
    FROM FoodCategories c
    WHERE c.RestaurantId = p_RestaurantId
      AND c.CategoryId = p_CategoryId
      AND c.IsDeleted = 0
    LIMIT 1;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Category_SetActive` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Category_SetActive`(
    IN p_RestaurantId INT,
    IN p_CategoryId INT,
    IN p_IsActive TINYINT(1)
)
BEGIN
    UPDATE FoodCategories
    SET IsActive = p_IsActive,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND CategoryId = p_CategoryId
      AND IsDeleted = 0;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Category_SoftDelete` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Category_SoftDelete`(
    IN p_RestaurantId INT,
    IN p_CategoryId INT,
    OUT p_Deleted TINYINT(1)
)
BEGIN
    DECLARE v_Count INT DEFAULT 0;
    SELECT COUNT(*) INTO v_Count
    FROM FoodItems
    WHERE RestaurantId = p_RestaurantId AND CategoryId = p_CategoryId AND IsDeleted = 0;

    IF v_Count > 0 THEN
        SET p_Deleted = 0;
    ELSE
        UPDATE FoodCategories
        SET IsDeleted = 1, IsActive = 0, UpdatedAt = UTC_TIMESTAMP(3)
        WHERE RestaurantId = p_RestaurantId AND CategoryId = p_CategoryId AND IsDeleted = 0;
        SET p_Deleted = 1;
    END IF;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Category_Update` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Category_Update`(
    IN p_RestaurantId INT,
    IN p_CategoryId INT,
    IN p_CategoryName VARCHAR(100),
    IN p_Description VARCHAR(300),
    IN p_DisplayOrder INT,
    IN p_IsActive TINYINT(1)
)
BEGIN
    UPDATE FoodCategories
    SET CategoryName = p_CategoryName,
        Description = p_Description,
        DisplayOrder = p_DisplayOrder,
        IsActive = p_IsActive,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND CategoryId = p_CategoryId
      AND IsDeleted = 0;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Customer_CreateOrGet` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Customer_CreateOrGet`(
    IN p_RestaurantId INT,
    IN p_CustomerName VARCHAR(120),
    IN p_MobileNumber VARCHAR(20),
    IN p_Email VARCHAR(150),
    OUT p_CustomerId BIGINT
)
BEGIN
    DECLARE v_ExistingId BIGINT DEFAULT NULL;

    SELECT CustomerId INTO v_ExistingId
    FROM Customers
    WHERE RestaurantId = p_RestaurantId AND MobileNumber = p_MobileNumber
    LIMIT 1;

    IF v_ExistingId IS NULL THEN
        INSERT INTO Customers (RestaurantId, CustomerName, MobileNumber, Email, CreatedAt, UpdatedAt)
        VALUES (p_RestaurantId, p_CustomerName, p_MobileNumber, NULLIF(p_Email, ''), UTC_TIMESTAMP(3), UTC_TIMESTAMP(3));
        SET p_CustomerId = LAST_INSERT_ID();
    ELSE
        UPDATE Customers
        SET CustomerName = p_CustomerName,
            Email = COALESCE(NULLIF(p_Email, ''), Email),
            UpdatedAt = UTC_TIMESTAMP(3)
        WHERE CustomerId = v_ExistingId;
        SET p_CustomerId = v_ExistingId;
    END IF;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Dashboard_GetSummary` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Dashboard_GetSummary`(
    IN p_RestaurantId INT,
    IN p_TodayStartUtc DATETIME(3),
    IN p_TodayEndUtc DATETIME(3)
)
BEGIN
    
    SELECT
        COUNT(CASE WHEN o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc THEN 1 END) AS TotalOrdersToday,
        COALESCE(SUM(CASE WHEN o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc AND o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenueToday,
        COALESCE(SUM(CASE WHEN o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc AND o.Status IN (1,2,3,4) THEN o.GrandTotal ELSE 0.00 END), 0.00) AS PendingPipelineRevenueToday,
        COUNT(CASE WHEN o.Status = 1 THEN 1 END) AS PendingOrders,
        COUNT(CASE WHEN o.Status = 2 THEN 1 END) AS AcceptedOrders,
        COUNT(CASE WHEN o.Status = 3 THEN 1 END) AS PreparingOrders,
        COUNT(CASE WHEN o.Status = 4 THEN 1 END) AS ReadyOrders,
        COUNT(CASE WHEN o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc AND o.Status = 5 THEN 1 END) AS CompletedOrdersToday,
        COUNT(CASE WHEN o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc AND o.Status = 6 THEN 1 END) AS CancelledOrdersToday,
        (SELECT COUNT(*) FROM FoodItems fi WHERE fi.RestaurantId = p_RestaurantId AND fi.IsDeleted = 0 AND fi.IsActive = 1) AS TotalFoodItems,
        (SELECT COUNT(*) FROM RestaurantTables rt WHERE rt.RestaurantId = p_RestaurantId AND rt.IsDeleted = 0 AND rt.IsActive = 1) AS ActiveTables,
        (SELECT MAX(OrderId) FROM Orders WHERE RestaurantId = p_RestaurantId) AS LatestOrderId
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId;

    
    SELECT HOUR(o.OrderedAt) AS HourOfDay, COUNT(*) AS OrderCount,
           COALESCE(SUM(CASE WHEN o.Status <> 6 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS Revenue
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc
    GROUP BY HOUR(o.OrderedAt)
    ORDER BY HourOfDay;

    
    SELECT DATE(o.OrderedAt) AS OrderDate,
           COUNT(*) AS OrderCount,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue,
           COALESCE(SUM(CASE WHEN o.Status = 6 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CancelledAmount
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= DATE_SUB(p_TodayStartUtc, INTERVAL 6 DAY)
    GROUP BY DATE(o.OrderedAt)
    ORDER BY OrderDate;

    
    SELECT o.Status, COUNT(*) AS StatusCount
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc
    GROUP BY o.Status
    ORDER BY o.Status;

    
    SELECT oi.FoodItemId, oi.ItemNameSnapshot AS ItemName,
           SUM(oi.Quantity) AS TotalQuantity,
           SUM(oi.LineTotal) AS TotalRevenue
    FROM OrderItems oi
    INNER JOIN Orders o ON o.OrderId = oi.OrderId
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc
      AND o.Status <> 6
    GROUP BY oi.FoodItemId, oi.ItemNameSnapshot
    ORDER BY TotalQuantity DESC, TotalRevenue DESC
    LIMIT 8;

    
    SELECT DATE_FORMAT(o.OrderedAt, '%Y-%m') AS YearMonthLabel,
           COUNT(*) AS OrderCount,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= DATE_SUB(p_TodayStartUtc, INTERVAL 11 MONTH)
    GROUP BY DATE_FORMAT(o.OrderedAt, '%Y-%m')
    ORDER BY YearMonthLabel;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_FoodItem_Create` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_FoodItem_Create`(
    IN p_RestaurantId INT,
    IN p_CategoryId INT,
    IN p_ItemName VARCHAR(150),
    IN p_Description VARCHAR(500),
    IN p_Price DECIMAL(12,2),
    IN p_FoodType TINYINT UNSIGNED,
    IN p_ImagePath VARCHAR(300),
    IN p_PreparationMinutes INT,
    IN p_IsAvailable TINYINT(1),
    IN p_IsFeatured TINYINT(1),
    IN p_DisplayOrder INT,
    IN p_IsActive TINYINT(1),
    OUT p_NewFoodItemId INT
)
BEGIN
    INSERT INTO FoodItems (
        RestaurantId, CategoryId, ItemName, Description, Price, FoodType,
        ImagePath, PreparationMinutes, IsAvailable, IsFeatured, DisplayOrder,
        IsActive, IsDeleted, CreatedAt, UpdatedAt
    )
    VALUES (
        p_RestaurantId, p_CategoryId, p_ItemName, p_Description, p_Price, p_FoodType,
        p_ImagePath, p_PreparationMinutes, p_IsAvailable, p_IsFeatured, p_DisplayOrder,
        p_IsActive, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)
    );
    SET p_NewFoodItemId = LAST_INSERT_ID();
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_FoodItem_GetAll` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_FoodItem_GetAll`(
    IN p_RestaurantId INT,
    IN p_CategoryId INT,
    IN p_IncludeInactive TINYINT(1),
    IN p_SearchTerm VARCHAR(100),
    IN p_PageNumber INT,
    IN p_PageSize INT
)
BEGIN
    DECLARE v_Offset INT;
    SET v_Offset = (GREATEST(p_PageNumber, 1) - 1) * GREATEST(p_PageSize, 1);

    SELECT COUNT(*) AS TotalCount
    FROM FoodItems fi
    INNER JOIN FoodCategories c ON c.CategoryId = fi.CategoryId
    WHERE fi.RestaurantId = p_RestaurantId
      AND fi.IsDeleted = 0
      AND (p_CategoryId IS NULL OR fi.CategoryId = p_CategoryId)
      AND (p_IncludeInactive = 1 OR fi.IsActive = 1)
      AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
           OR fi.ItemName LIKE CONCAT('%', p_SearchTerm, '%')
           OR fi.Description LIKE CONCAT('%', p_SearchTerm, '%'));

    SELECT fi.FoodItemId, fi.RestaurantId, fi.CategoryId, c.CategoryName,
           fi.ItemName, fi.Description, fi.Price, fi.FoodType, fi.ImagePath,
           fi.PreparationMinutes, fi.IsAvailable, fi.IsFeatured, fi.DisplayOrder,
           fi.IsActive, fi.IsDeleted, fi.CreatedAt, fi.UpdatedAt
    FROM FoodItems fi
    INNER JOIN FoodCategories c ON c.CategoryId = fi.CategoryId
    WHERE fi.RestaurantId = p_RestaurantId
      AND fi.IsDeleted = 0
      AND (p_CategoryId IS NULL OR fi.CategoryId = p_CategoryId)
      AND (p_IncludeInactive = 1 OR fi.IsActive = 1)
      AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
           OR fi.ItemName LIKE CONCAT('%', p_SearchTerm, '%')
           OR fi.Description LIKE CONCAT('%', p_SearchTerm, '%'))
    ORDER BY c.DisplayOrder, fi.DisplayOrder, fi.ItemName
    LIMIT p_PageSize OFFSET v_Offset;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_FoodItem_GetById` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_FoodItem_GetById`(
    IN p_RestaurantId INT,
    IN p_FoodItemId INT
)
BEGIN
    SELECT fi.FoodItemId, fi.RestaurantId, fi.CategoryId, c.CategoryName,
           fi.ItemName, fi.Description, fi.Price, fi.FoodType, fi.ImagePath,
           fi.PreparationMinutes, fi.IsAvailable, fi.IsFeatured, fi.DisplayOrder,
           fi.IsActive, fi.IsDeleted, fi.CreatedAt, fi.UpdatedAt
    FROM FoodItems fi
    INNER JOIN FoodCategories c ON c.CategoryId = fi.CategoryId
    WHERE fi.RestaurantId = p_RestaurantId
      AND fi.FoodItemId = p_FoodItemId
      AND fi.IsDeleted = 0
    LIMIT 1;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_FoodItem_GetPublicMenu` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_FoodItem_GetPublicMenu`(IN p_RestaurantId INT)
BEGIN
    DECLARE v_DietaryMode TINYINT UNSIGNED DEFAULT 1;
    SELECT COALESCE(DietaryMode, 1) INTO v_DietaryMode
    FROM Restaurants WHERE RestaurantId = p_RestaurantId LIMIT 1;

    
    SELECT c.CategoryId, c.RestaurantId, c.CategoryName, c.Description, c.DisplayOrder
    FROM FoodCategories c
    WHERE c.RestaurantId = p_RestaurantId AND c.IsActive = 1 AND c.IsDeleted = 0
    ORDER BY c.DisplayOrder, c.CategoryName;

    
    SELECT fi.FoodItemId, fi.RestaurantId, fi.CategoryId, c.CategoryName,
           fi.ItemName, fi.Description, fi.Price, fi.FoodType, fi.ImagePath,
           fi.PreparationMinutes, fi.IsAvailable, fi.IsFeatured, fi.DisplayOrder
    FROM FoodItems fi
    INNER JOIN FoodCategories c ON c.CategoryId = fi.CategoryId AND c.IsActive = 1 AND c.IsDeleted = 0
    WHERE fi.RestaurantId = p_RestaurantId
      AND fi.IsActive = 1
      AND fi.IsDeleted = 0
      AND (
            v_DietaryMode = 1
            OR (v_DietaryMode = 2 AND fi.FoodType = 1)
            OR (v_DietaryMode = 3 AND fi.FoodType IN (1, 4))
          )
    ORDER BY c.DisplayOrder, fi.DisplayOrder, fi.ItemName;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_FoodItem_SetAvailability` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_FoodItem_SetAvailability`(
    IN p_RestaurantId INT,
    IN p_FoodItemId INT,
    IN p_IsAvailable TINYINT(1)
)
BEGIN
    UPDATE FoodItems
    SET IsAvailable = p_IsAvailable, UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId AND FoodItemId = p_FoodItemId AND IsDeleted = 0;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_FoodItem_SoftDelete` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_FoodItem_SoftDelete`(
    IN p_RestaurantId INT,
    IN p_FoodItemId INT
)
BEGIN
    UPDATE FoodItems
    SET IsDeleted = 1, IsActive = 0, IsAvailable = 0, UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId AND FoodItemId = p_FoodItemId AND IsDeleted = 0;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_FoodItem_Update` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_FoodItem_Update`(
    IN p_RestaurantId INT,
    IN p_FoodItemId INT,
    IN p_CategoryId INT,
    IN p_ItemName VARCHAR(150),
    IN p_Description VARCHAR(500),
    IN p_Price DECIMAL(12,2),
    IN p_FoodType TINYINT UNSIGNED,
    IN p_ImagePath VARCHAR(300),
    IN p_PreparationMinutes INT,
    IN p_IsAvailable TINYINT(1),
    IN p_IsFeatured TINYINT(1),
    IN p_DisplayOrder INT,
    IN p_IsActive TINYINT(1)
)
BEGIN
    UPDATE FoodItems
    SET CategoryId = p_CategoryId,
        ItemName = p_ItemName,
        Description = p_Description,
        Price = p_Price,
        FoodType = p_FoodType,
        ImagePath = COALESCE(p_ImagePath, ImagePath),
        PreparationMinutes = p_PreparationMinutes,
        IsAvailable = p_IsAvailable,
        IsFeatured = p_IsFeatured,
        DisplayOrder = p_DisplayOrder,
        IsActive = p_IsActive,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND FoodItemId = p_FoodItemId
      AND IsDeleted = 0;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_AddItem` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_AddItem`(
    IN p_OrderId BIGINT,
    IN p_RestaurantId INT,
    IN p_FoodItemId INT,
    IN p_Quantity INT
)
BEGIN
    DECLARE v_ItemName VARCHAR(150);
    DECLARE v_FoodType TINYINT UNSIGNED;
    DECLARE v_Price DECIMAL(12,2);
    DECLARE v_IsAvailable TINYINT(1);
    DECLARE v_IsActive TINYINT(1);
    DECLARE v_LineTotal DECIMAL(12,2);

    SELECT ItemName, FoodType, Price, IsAvailable, IsActive
    INTO v_ItemName, v_FoodType, v_Price, v_IsAvailable, v_IsActive
    FROM FoodItems
    WHERE FoodItemId = p_FoodItemId
      AND RestaurantId = p_RestaurantId
      AND IsDeleted = 0
    FOR UPDATE;

    IF v_ItemName IS NULL OR v_IsActive = 0 OR v_IsAvailable = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'ITEM_UNAVAILABLE';
    END IF;

    SET v_LineTotal = ROUND(v_Price * p_Quantity, 2);

    INSERT INTO OrderItems (OrderId, FoodItemId, ItemNameSnapshot, FoodTypeSnapshot, UnitPriceSnapshot, Quantity, LineTotal)
    VALUES (p_OrderId, p_FoodItemId, v_ItemName, v_FoodType, v_Price, p_Quantity, v_LineTotal);
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_Create` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_Create`(
    IN p_OrderNumber VARCHAR(32),
    IN p_RestaurantId INT,
    IN p_TableId INT,
    IN p_CustomerId BIGINT,
    IN p_TaxRatePercent DECIMAL(5,2),
    IN p_SpecialInstructions VARCHAR(500),
    OUT p_OrderId BIGINT
)
BEGIN
    INSERT INTO Orders (
        OrderNumber, RestaurantId, TableId, CustomerId, Status,
        SubtotalAmount, TaxRatePercent, TaxAmount, GrandTotal,
        SpecialInstructions, OrderedAt, CreatedAt, UpdatedAt
    )
    VALUES (
        p_OrderNumber, p_RestaurantId, p_TableId, p_CustomerId, 1,
        0.00, p_TaxRatePercent, 0.00, 0.00,
        NULLIF(p_SpecialInstructions, ''), UTC_TIMESTAMP(3), UTC_TIMESTAMP(3), UTC_TIMESTAMP(3)
    );
    SET p_OrderId = LAST_INSERT_ID();

    INSERT INTO OrderStatusHistory (OrderId, PreviousStatus, NewStatus, ChangedByAdminUserId, Remarks, ChangedAt)
    VALUES (p_OrderId, NULL, 1, NULL, 'Order placed by customer via QR menu', UTC_TIMESTAMP(3));
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_GetById` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_GetById`(
    IN p_RestaurantId INT,
    IN p_OrderId BIGINT
)
BEGIN
    SELECT o.OrderId, o.OrderNumber, o.RestaurantId, o.TableId,
           t.TableNumber, t.TableLabel,
           o.CustomerId, c.CustomerName, c.MobileNumber AS CustomerMobile, c.Email AS CustomerEmail,
           o.Status, o.SubtotalAmount, o.TaxRatePercent, o.TaxAmount, o.GrandTotal,
           o.SpecialInstructions, o.CancelReason, o.OrderedAt, o.AcceptedAt,
           o.PreparingAt, o.ReadyAt, o.CompletedAt, o.CancelledAt, o.CreatedAt, o.UpdatedAt
    FROM Orders o
    INNER JOIN RestaurantTables t ON t.TableId = o.TableId
    INNER JOIN Customers c ON c.CustomerId = o.CustomerId
    WHERE o.RestaurantId = p_RestaurantId AND o.OrderId = p_OrderId
    LIMIT 1;

    SELECT OrderItemId, OrderId, FoodItemId, ItemNameSnapshot, FoodTypeSnapshot,
           UnitPriceSnapshot, Quantity, LineTotal
    FROM OrderItems
    WHERE OrderId = p_OrderId
    ORDER BY OrderItemId;

    SELECT h.HistoryId, h.OrderId, h.PreviousStatus, h.NewStatus,
           h.ChangedByAdminUserId, COALESCE(u.FullName, 'Customer') AS ChangedByName,
           h.Remarks, h.ChangedAt
    FROM OrderStatusHistory h
    LEFT JOIN AdminUsers u ON u.AdminUserId = h.ChangedByAdminUserId
    WHERE h.OrderId = p_OrderId
    ORDER BY h.ChangedAt ASC;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_GetByNumber` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_GetByNumber`(
    IN p_RestaurantId INT,
    IN p_OrderNumber VARCHAR(32)
)
BEGIN
    DECLARE v_OrderId BIGINT DEFAULT NULL;
    SELECT OrderId INTO v_OrderId
    FROM Orders
    WHERE RestaurantId = p_RestaurantId AND OrderNumber = p_OrderNumber
    LIMIT 1;

    IF v_OrderId IS NOT NULL THEN
        CALL sp_Order_GetById(p_RestaurantId, v_OrderId);
    END IF;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_GetByStatus` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_GetByStatus`(
    IN p_RestaurantId INT,
    IN p_Status TINYINT UNSIGNED,
    IN p_SearchTerm VARCHAR(100),
    IN p_PageNumber INT,
    IN p_PageSize INT
)
BEGIN
    DECLARE v_Offset INT;
    SET v_Offset = (GREATEST(p_PageNumber, 1) - 1) * GREATEST(p_PageSize, 1);

    SELECT COUNT(*) AS TotalCount
    FROM Orders o
    INNER JOIN RestaurantTables t ON t.TableId = o.TableId
    INNER JOIN Customers c ON c.CustomerId = o.CustomerId
    WHERE o.RestaurantId = p_RestaurantId
      AND (p_Status IS NULL OR o.Status = p_Status)
      AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
           OR o.OrderNumber LIKE CONCAT('%', p_SearchTerm, '%')
           OR t.TableNumber LIKE CONCAT('%', p_SearchTerm, '%')
           OR c.CustomerName LIKE CONCAT('%', p_SearchTerm, '%')
           OR c.MobileNumber LIKE CONCAT('%', p_SearchTerm, '%'));

    SELECT o.OrderId, o.OrderNumber, o.RestaurantId, o.TableId,
           t.TableNumber, t.TableLabel,
           o.CustomerId, c.CustomerName, c.MobileNumber AS CustomerMobile, c.Email AS CustomerEmail,
           o.Status, o.SubtotalAmount, o.TaxRatePercent, o.TaxAmount, o.GrandTotal,
           o.SpecialInstructions, o.CancelReason, o.OrderedAt, o.AcceptedAt,
           o.PreparingAt, o.ReadyAt, o.CompletedAt, o.CancelledAt, o.CreatedAt, o.UpdatedAt
    FROM Orders o
    INNER JOIN RestaurantTables t ON t.TableId = o.TableId
    INNER JOIN Customers c ON c.CustomerId = o.CustomerId
    WHERE o.RestaurantId = p_RestaurantId
      AND (p_Status IS NULL OR o.Status = p_Status)
      AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
           OR o.OrderNumber LIKE CONCAT('%', p_SearchTerm, '%')
           OR t.TableNumber LIKE CONCAT('%', p_SearchTerm, '%')
           OR c.CustomerName LIKE CONCAT('%', p_SearchTerm, '%')
           OR c.MobileNumber LIKE CONCAT('%', p_SearchTerm, '%'))
    ORDER BY o.OrderedAt DESC
    LIMIT p_PageSize OFFSET v_Offset;

    
    SELECT oi.OrderItemId, oi.OrderId, oi.FoodItemId, oi.ItemNameSnapshot,
           oi.FoodTypeSnapshot, oi.UnitPriceSnapshot, oi.Quantity, oi.LineTotal
    FROM OrderItems oi
    INNER JOIN (
        SELECT o.OrderId
        FROM Orders o
        INNER JOIN RestaurantTables t ON t.TableId = o.TableId
        INNER JOIN Customers c ON c.CustomerId = o.CustomerId
        WHERE o.RestaurantId = p_RestaurantId
          AND (p_Status IS NULL OR o.Status = p_Status)
          AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
               OR o.OrderNumber LIKE CONCAT('%', p_SearchTerm, '%')
               OR t.TableNumber LIKE CONCAT('%', p_SearchTerm, '%')
               OR c.CustomerName LIKE CONCAT('%', p_SearchTerm, '%')
               OR c.MobileNumber LIKE CONCAT('%', p_SearchTerm, '%'))
        ORDER BY o.OrderedAt DESC
        LIMIT p_PageSize OFFSET v_Offset
    ) paged ON paged.OrderId = oi.OrderId
    ORDER BY oi.OrderItemId;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_GetCancelledReport` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_GetCancelledReport`(
    IN p_RestaurantId INT,
    IN p_FromDate DATE,
    IN p_ToDate DATE
)
BEGIN
    SELECT o.OrderId, o.OrderNumber, t.TableNumber, c.CustomerName, c.MobileNumber,
           o.GrandTotal AS CancelledAmount, o.CancelReason, o.OrderedAt, o.CancelledAt
    FROM Orders o
    INNER JOIN RestaurantTables t ON t.TableId = o.TableId
    INNER JOIN Customers c ON c.CustomerId = o.CustomerId
    WHERE o.RestaurantId = p_RestaurantId
      AND o.Status = 6
      AND DATE(o.OrderedAt) BETWEEN p_FromDate AND p_ToDate
    ORDER BY o.CancelledAt DESC, o.OrderedAt DESC;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_GetCategoryWiseReport` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_GetCategoryWiseReport`(
    IN p_RestaurantId INT,
    IN p_FromDate DATE,
    IN p_ToDate DATE
)
BEGIN
    SELECT c.CategoryId, c.CategoryName,
           COUNT(DISTINCT o.OrderId) AS OrderCount,
           COALESCE(SUM(CASE WHEN o.Status <> 6 THEN oi.Quantity ELSE 0 END), 0) AS TotalQuantity,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN oi.LineTotal ELSE 0.00 END), 0.00) AS CompletedSales,
           COALESCE(SUM(CASE WHEN o.Status IN (1,2,3,4) THEN oi.LineTotal ELSE 0.00 END), 0.00) AS PendingSales
    FROM FoodCategories c
    LEFT JOIN FoodItems fi ON fi.CategoryId = c.CategoryId
    LEFT JOIN OrderItems oi ON oi.FoodItemId = fi.FoodItemId
    LEFT JOIN Orders o ON o.OrderId = oi.OrderId
                      AND DATE(o.OrderedAt) BETWEEN p_FromDate AND p_ToDate
    WHERE c.RestaurantId = p_RestaurantId AND c.IsDeleted = 0
    GROUP BY c.CategoryId, c.CategoryName
    ORDER BY CompletedSales DESC, c.CategoryName;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_GetCustomerWiseReport` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_GetCustomerWiseReport`(
    IN p_RestaurantId INT,
    IN p_FromDate DATE,
    IN p_ToDate DATE
)
BEGIN
    SELECT c.CustomerId, c.CustomerName, c.MobileNumber, c.Email,
           COUNT(o.OrderId) AS TotalOrders,
           COUNT(CASE WHEN o.Status = 5 THEN 1 END) AS CompletedOrders,
           COUNT(CASE WHEN o.Status = 6 THEN 1 END) AS CancelledOrders,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS TotalSpentCompleted,
           MAX(o.OrderedAt) AS LastOrderAt
    FROM Customers c
    INNER JOIN Orders o ON o.CustomerId = c.CustomerId
    WHERE c.RestaurantId = p_RestaurantId
      AND DATE(o.OrderedAt) BETWEEN p_FromDate AND p_ToDate
    GROUP BY c.CustomerId, c.CustomerName, c.MobileNumber, c.Email
    ORDER BY TotalSpentCompleted DESC, TotalOrders DESC;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_GetDailyReport` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_GetDailyReport`(
    IN p_RestaurantId INT,
    IN p_ReportDate DATE
)
BEGIN
    SELECT o.OrderId, o.OrderNumber, t.TableNumber, c.CustomerName, c.MobileNumber,
           o.Status, o.SubtotalAmount, o.TaxAmount, o.GrandTotal, o.OrderedAt
    FROM Orders o
    INNER JOIN RestaurantTables t ON t.TableId = o.TableId
    INNER JOIN Customers c ON c.CustomerId = o.CustomerId
    WHERE o.RestaurantId = p_RestaurantId
      AND DATE(o.OrderedAt) = p_ReportDate
    ORDER BY o.OrderedAt DESC;

    SELECT
        COUNT(*) AS TotalOrders,
        COUNT(CASE WHEN Status = 5 THEN 1 END) AS CompletedOrders,
        COUNT(CASE WHEN Status = 6 THEN 1 END) AS CancelledOrders,
        COUNT(CASE WHEN Status IN (1,2,3,4) THEN 1 END) AS ActiveOrders,
        COALESCE(SUM(CASE WHEN Status = 5 THEN GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue,
        COALESCE(SUM(CASE WHEN Status = 6 THEN GrandTotal ELSE 0.00 END), 0.00) AS CancelledValue,
        COALESCE(SUM(CASE WHEN Status IN (1,2,3,4) THEN GrandTotal ELSE 0.00 END), 0.00) AS PendingValue,
        COALESCE(SUM(CASE WHEN Status = 5 THEN TaxAmount ELSE 0.00 END), 0.00) AS TaxCollected
    FROM Orders
    WHERE RestaurantId = p_RestaurantId
      AND DATE(OrderedAt) = p_ReportDate;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_GetDailyRevenueReport` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_GetDailyRevenueReport`(
    IN p_RestaurantId INT,
    IN p_FromDate DATE,
    IN p_ToDate DATE
)
BEGIN
    CALL sp_Order_GetDateWiseReport(p_RestaurantId, p_FromDate, p_ToDate);
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_GetDateWiseReport` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_GetDateWiseReport`(
    IN p_RestaurantId INT,
    IN p_FromDate DATE,
    IN p_ToDate DATE
)
BEGIN
    SELECT DATE(o.OrderedAt) AS ReportDate,
           COUNT(*) AS TotalOrders,
           COUNT(CASE WHEN o.Status = 5 THEN 1 END) AS CompletedOrders,
           COUNT(CASE WHEN o.Status = 6 THEN 1 END) AS CancelledOrders,
           COUNT(CASE WHEN o.Status IN (1,2,3,4) THEN 1 END) AS PendingOrders,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.SubtotalAmount ELSE 0.00 END), 0.00) AS CompletedSubtotal,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.TaxAmount ELSE 0.00 END), 0.00) AS CompletedTax,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue,
           COALESCE(SUM(CASE WHEN o.Status = 6 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CancelledAmount
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND DATE(o.OrderedAt) BETWEEN p_FromDate AND p_ToDate
    GROUP BY DATE(o.OrderedAt)
    ORDER BY ReportDate DESC;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_GetFoodItemWiseReport` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_GetFoodItemWiseReport`(
    IN p_RestaurantId INT,
    IN p_FromDate DATE,
    IN p_ToDate DATE
)
BEGIN
    SELECT oi.FoodItemId, oi.ItemNameSnapshot AS ItemName, c.CategoryName,
           oi.FoodTypeSnapshot AS FoodType,
           SUM(CASE WHEN o.Status <> 6 THEN oi.Quantity ELSE 0 END) AS QuantitySold,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN oi.LineTotal ELSE 0.00 END), 0.00) AS CompletedSales,
           COALESCE(SUM(CASE WHEN o.Status IN (1,2,3,4) THEN oi.LineTotal ELSE 0.00 END), 0.00) AS PendingSales,
           SUM(CASE WHEN o.Status = 6 THEN oi.Quantity ELSE 0 END) AS CancelledQuantity
    FROM OrderItems oi
    INNER JOIN Orders o ON o.OrderId = oi.OrderId
    INNER JOIN FoodItems fi ON fi.FoodItemId = oi.FoodItemId
    INNER JOIN FoodCategories c ON c.CategoryId = fi.CategoryId
    WHERE o.RestaurantId = p_RestaurantId
      AND DATE(o.OrderedAt) BETWEEN p_FromDate AND p_ToDate
    GROUP BY oi.FoodItemId, oi.ItemNameSnapshot, c.CategoryName, oi.FoodTypeSnapshot
    ORDER BY CompletedSales DESC, QuantitySold DESC;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_GetMonthlyReport` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_GetMonthlyReport`(
    IN p_RestaurantId INT,
    IN p_Year INT
)
BEGIN
    SELECT YEAR(o.OrderedAt) AS ReportYear,
           MONTH(o.OrderedAt) AS ReportMonth,
           DATE_FORMAT(o.OrderedAt, '%Y-%m') AS PeriodLabel,
           COUNT(*) AS TotalOrders,
           COUNT(CASE WHEN o.Status = 5 THEN 1 END) AS CompletedOrders,
           COUNT(CASE WHEN o.Status = 6 THEN 1 END) AS CancelledOrders,
           COUNT(CASE WHEN o.Status IN (1,2,3,4) THEN 1 END) AS PendingOrders,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.SubtotalAmount ELSE 0.00 END), 0.00) AS CompletedSubtotal,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.TaxAmount ELSE 0.00 END), 0.00) AS CompletedTax,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue,
           COALESCE(SUM(CASE WHEN o.Status = 6 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CancelledAmount
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND YEAR(o.OrderedAt) = p_Year
    GROUP BY YEAR(o.OrderedAt), MONTH(o.OrderedAt), DATE_FORMAT(o.OrderedAt, '%Y-%m')
    ORDER BY ReportMonth ASC;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_GetTableWiseReport` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_GetTableWiseReport`(
    IN p_RestaurantId INT,
    IN p_FromDate DATE,
    IN p_ToDate DATE
)
BEGIN
    SELECT t.TableId, t.TableNumber, t.TableLabel,
           COUNT(o.OrderId) AS TotalOrders,
           COUNT(CASE WHEN o.Status = 5 THEN 1 END) AS CompletedOrders,
           COUNT(CASE WHEN o.Status = 6 THEN 1 END) AS CancelledOrders,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue,
           COALESCE(SUM(CASE WHEN o.Status IN (1,2,3,4) THEN o.GrandTotal ELSE 0.00 END), 0.00) AS PendingRevenue
    FROM RestaurantTables t
    LEFT JOIN Orders o ON o.TableId = t.TableId
                      AND DATE(o.OrderedAt) BETWEEN p_FromDate AND p_ToDate
    WHERE t.RestaurantId = p_RestaurantId AND t.IsDeleted = 0
    GROUP BY t.TableId, t.TableNumber, t.TableLabel
    ORDER BY CompletedRevenue DESC, t.TableNumber;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_GetYearlyReport` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_GetYearlyReport`(IN p_RestaurantId INT)
BEGIN
    SELECT YEAR(o.OrderedAt) AS ReportYear,
           COUNT(*) AS TotalOrders,
           COUNT(CASE WHEN o.Status = 5 THEN 1 END) AS CompletedOrders,
           COUNT(CASE WHEN o.Status = 6 THEN 1 END) AS CancelledOrders,
           COUNT(CASE WHEN o.Status IN (1,2,3,4) THEN 1 END) AS PendingOrders,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.SubtotalAmount ELSE 0.00 END), 0.00) AS CompletedSubtotal,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.TaxAmount ELSE 0.00 END), 0.00) AS CompletedTax,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue,
           COALESCE(SUM(CASE WHEN o.Status = 6 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CancelledAmount
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
    GROUP BY YEAR(o.OrderedAt)
    ORDER BY ReportYear DESC;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_RecalculateTotals` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_RecalculateTotals`(
    IN p_OrderId BIGINT,
    OUT p_Subtotal DECIMAL(12,2),
    OUT p_TaxAmount DECIMAL(12,2),
    OUT p_GrandTotal DECIMAL(12,2)
)
BEGIN
    DECLARE v_TaxRate DECIMAL(5,2) DEFAULT 0.00;

    SELECT TaxRatePercent INTO v_TaxRate FROM Orders WHERE OrderId = p_OrderId FOR UPDATE;
    SELECT COALESCE(SUM(LineTotal), 0.00) INTO p_Subtotal FROM OrderItems WHERE OrderId = p_OrderId;

    SET p_TaxAmount = ROUND(p_Subtotal * v_TaxRate / 100.00, 2);
    SET p_GrandTotal = ROUND(p_Subtotal + p_TaxAmount, 2);

    UPDATE Orders
    SET SubtotalAmount = p_Subtotal,
        TaxAmount = p_TaxAmount,
        GrandTotal = p_GrandTotal,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE OrderId = p_OrderId;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Order_UpdateStatus` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Order_UpdateStatus`(
    IN p_RestaurantId INT,
    IN p_OrderId BIGINT,
    IN p_ExpectedCurrentStatus TINYINT UNSIGNED,
    IN p_NewStatus TINYINT UNSIGNED,
    IN p_AdminUserId INT,
    IN p_Remarks VARCHAR(300),
    OUT p_Updated TINYINT(1)
)
BEGIN
    DECLARE v_CurrentStatus TINYINT UNSIGNED DEFAULT NULL;

    SELECT Status INTO v_CurrentStatus
    FROM Orders
    WHERE RestaurantId = p_RestaurantId AND OrderId = p_OrderId
    FOR UPDATE;

    IF v_CurrentStatus IS NULL OR v_CurrentStatus <> p_ExpectedCurrentStatus THEN
        SET p_Updated = 0;
    ELSE
        UPDATE Orders
        SET Status = p_NewStatus,
            AcceptedAt  = CASE WHEN p_NewStatus = 2 THEN UTC_TIMESTAMP(3) ELSE AcceptedAt END,
            PreparingAt = CASE WHEN p_NewStatus = 3 THEN UTC_TIMESTAMP(3) ELSE PreparingAt END,
            ReadyAt     = CASE WHEN p_NewStatus = 4 THEN UTC_TIMESTAMP(3) ELSE ReadyAt END,
            CompletedAt = CASE WHEN p_NewStatus = 5 THEN UTC_TIMESTAMP(3) ELSE CompletedAt END,
            CancelledAt = CASE WHEN p_NewStatus = 6 THEN UTC_TIMESTAMP(3) ELSE CancelledAt END,
            CancelReason = CASE WHEN p_NewStatus = 6 THEN NULLIF(p_Remarks, '') ELSE CancelReason END,
            UpdatedAt = UTC_TIMESTAMP(3)
        WHERE OrderId = p_OrderId;

        INSERT INTO OrderStatusHistory (OrderId, PreviousStatus, NewStatus, ChangedByAdminUserId, Remarks, ChangedAt)
        VALUES (p_OrderId, v_CurrentStatus, p_NewStatus, p_AdminUserId, NULLIF(p_Remarks, ''), UTC_TIMESTAMP(3));

        SET p_Updated = 1;
    END IF;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_RefreshToken_GetByHash` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_RefreshToken_GetByHash`(IN p_TokenHash VARCHAR(128))
BEGIN
    SELECT rt.RefreshTokenId, rt.AdminUserId, rt.TokenHash, rt.ExpiresAtUtc, rt.IsRevoked,
           rt.RevokedAtUtc, u.RestaurantId, u.Username, u.FullName, u.IsActive,
           COALESCE(r.RoleName, 'Admin') AS RoleName
    FROM RefreshTokens rt
    INNER JOIN AdminUsers u ON u.AdminUserId = rt.AdminUserId AND u.IsDeleted = 0
    LEFT JOIN UserRoles ur ON ur.AdminUserId = u.AdminUserId AND ur.IsActive = 1
    LEFT JOIN Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1
    WHERE rt.TokenHash = p_TokenHash
    ORDER BY CASE WHEN r.RoleName = 'SuperAdmin' THEN 0 ELSE 1 END
    LIMIT 1;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_RefreshToken_Revoke` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_RefreshToken_Revoke`(IN p_TokenHash VARCHAR(128))
BEGIN
    UPDATE RefreshTokens
    SET IsRevoked = 1, RevokedAtUtc = UTC_TIMESTAMP(3)
    WHERE TokenHash = p_TokenHash;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_RefreshToken_Save` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_RefreshToken_Save`(
    IN p_AdminUserId INT,
    IN p_TokenHash VARCHAR(128),
    IN p_ExpiresAtUtc DATETIME(3),
    IN p_CreatedByIp VARCHAR(64)
)
BEGIN
    INSERT INTO RefreshTokens (AdminUserId, TokenHash, ExpiresAtUtc, IsRevoked, CreatedByIp, CreatedAt)
    VALUES (p_AdminUserId, p_TokenHash, p_ExpiresAtUtc, 0, p_CreatedByIp, UTC_TIMESTAMP(3));
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Restaurant_GetById` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Restaurant_GetById`(IN p_RestaurantId INT)
BEGIN
    SELECT RestaurantId, Name, Tagline, LogoPath, Address, City, State, PostalCode,
           Phone, Email, GstNumber, TaxRatePercent, CurrencySymbol, CurrencyCode,
           DietaryMode, ShowPrepTime, IsActive, CreatedAt, UpdatedAt
    FROM Restaurants
    WHERE RestaurantId = p_RestaurantId AND IsActive = 1
    LIMIT 1;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Restaurant_UpdateBranding` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Restaurant_UpdateBranding`(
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Setting_GetAll` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Setting_GetAll`(IN p_RestaurantId INT)
BEGIN
    SELECT SettingId, RestaurantId, SettingKey, SettingValue, Description, UpdatedAt
    FROM RestaurantSettings
    WHERE RestaurantId = p_RestaurantId
    ORDER BY SettingKey;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Setting_Upsert` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Setting_Upsert`(
    IN p_RestaurantId INT,
    IN p_SettingKey VARCHAR(80),
    IN p_SettingValue VARCHAR(500),
    IN p_Description VARCHAR(250)
)
BEGIN
    INSERT INTO RestaurantSettings (RestaurantId, SettingKey, SettingValue, Description, UpdatedAt)
    VALUES (p_RestaurantId, p_SettingKey, p_SettingValue, p_Description, UTC_TIMESTAMP(3))
    ON DUPLICATE KEY UPDATE
        SettingValue = VALUES(SettingValue),
        Description = COALESCE(VALUES(Description), Description),
        UpdatedAt = UTC_TIMESTAMP(3);
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_TableQr_SaveAndRotate` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_TableQr_SaveAndRotate`(
    IN p_RestaurantId INT,
    IN p_TableId INT,
    IN p_TokenHash VARCHAR(128),
    IN p_TokenNonce VARCHAR(64),
    IN p_SignedTokenEncrypted VARCHAR(600),
    IN p_IssuedByAdminUserId INT,
    OUT p_NewVersion INT
)
BEGIN
    DECLARE v_MaxVer INT DEFAULT 0;

    SELECT COALESCE(MAX(Version), 0) INTO v_MaxVer
    FROM TableQrCodes
    WHERE TableId = p_TableId;

    UPDATE TableQrCodes
    SET IsActive = 0,
        RevokedAt = UTC_TIMESTAMP(3)
    WHERE TableId = p_TableId AND IsActive = 1;

    SET p_NewVersion = v_MaxVer + 1;

    INSERT INTO TableQrCodes (
        TableId, RestaurantId, Version, TokenHash, TokenNonce,
        SignedTokenEncrypted, IsActive, IssuedAt, IssuedByAdminUserId
    )
    VALUES (
        p_TableId, p_RestaurantId, p_NewVersion, p_TokenHash, p_TokenNonce,
        p_SignedTokenEncrypted, 1, UTC_TIMESTAMP(3), p_IssuedByAdminUserId
    );
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Table_Create` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Table_Create`(
    IN p_RestaurantId INT,
    IN p_TableNumber VARCHAR(20),
    IN p_TableLabel VARCHAR(80),
    IN p_Capacity INT,
    IN p_FloorZone VARCHAR(60),
    OUT p_NewTableId INT
)
BEGIN
    INSERT INTO RestaurantTables (RestaurantId, TableNumber, TableLabel, Capacity, FloorZone, IsActive, IsDeleted, CreatedAt, UpdatedAt)
    VALUES (p_RestaurantId, p_TableNumber, p_TableLabel, p_Capacity, p_FloorZone, 1, 0, UTC_TIMESTAMP(3), UTC_TIMESTAMP(3));
    SET p_NewTableId = LAST_INSERT_ID();
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Table_GetAll` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Table_GetAll`(
    IN p_RestaurantId INT,
    IN p_IncludeInactive TINYINT(1)
)
BEGIN
    SELECT t.TableId, t.RestaurantId, t.TableNumber, t.TableLabel, t.Capacity,
           t.FloorZone, t.IsActive, t.IsDeleted, t.CreatedAt, t.UpdatedAt,
           qr.Version AS ActiveQrVersion,
           qr.IssuedAt AS QrIssuedAt,
           qr.SignedTokenEncrypted,
           (SELECT COUNT(*) FROM Orders o
            WHERE o.TableId = t.TableId
              AND o.Status IN (1, 2, 3, 4)) AS ActiveOrderCount
    FROM RestaurantTables t
    LEFT JOIN TableQrCodes qr ON qr.TableId = t.TableId AND qr.IsActive = 1
    WHERE t.RestaurantId = p_RestaurantId
      AND t.IsDeleted = 0
      AND (p_IncludeInactive = 1 OR t.IsActive = 1)
    ORDER BY t.TableNumber;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Table_GetById` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Table_GetById`(
    IN p_RestaurantId INT,
    IN p_TableId INT
)
BEGIN
    SELECT t.TableId, t.RestaurantId, t.TableNumber, t.TableLabel, t.Capacity,
           t.FloorZone, t.IsActive, t.IsDeleted, t.CreatedAt, t.UpdatedAt,
           qr.Version AS ActiveQrVersion,
           qr.IssuedAt AS QrIssuedAt,
           qr.SignedTokenEncrypted,
           (SELECT COUNT(*) FROM Orders o
            WHERE o.TableId = t.TableId
              AND o.Status IN (1, 2, 3, 4)) AS ActiveOrderCount
    FROM RestaurantTables t
    LEFT JOIN TableQrCodes qr ON qr.TableId = t.TableId AND qr.IsActive = 1
    WHERE t.RestaurantId = p_RestaurantId
      AND t.TableId = p_TableId
      AND t.IsDeleted = 0
    LIMIT 1;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Table_GetByQrTokenHash` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Table_GetByQrTokenHash`(IN p_TokenHash VARCHAR(128))
BEGIN
    SELECT t.TableId, t.RestaurantId, t.TableNumber, t.TableLabel, t.Capacity,
           t.FloorZone, t.IsActive AS TableIsActive,
           qr.QrCodeId, qr.Version, qr.TokenNonce, qr.IsActive AS QrIsActive,
           r.Name AS RestaurantName, r.Tagline, r.LogoPath, r.TaxRatePercent,
           r.CurrencySymbol, r.CurrencyCode, r.IsActive AS RestaurantIsActive
    FROM TableQrCodes qr
    INNER JOIN RestaurantTables t ON t.TableId = qr.TableId AND t.IsDeleted = 0
    INNER JOIN Restaurants r ON r.RestaurantId = t.RestaurantId
    WHERE qr.TokenHash = p_TokenHash
      AND qr.IsActive = 1
    LIMIT 1;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Table_GetOrderHistory` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Table_GetOrderHistory`(
    IN p_RestaurantId INT,
    IN p_TableId INT,
    IN p_Limit INT
)
BEGIN
    SELECT o.OrderId, o.OrderNumber, o.Status, o.SubtotalAmount, o.TaxAmount, o.GrandTotal,
           o.OrderedAt, c.CustomerName, c.MobileNumber AS CustomerMobile
    FROM Orders o
    INNER JOIN Customers c ON c.CustomerId = o.CustomerId
    WHERE o.RestaurantId = p_RestaurantId
      AND o.TableId = p_TableId
    ORDER BY o.OrderedAt DESC
    LIMIT p_Limit;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Table_SetActive` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Table_SetActive`(
    IN p_RestaurantId INT,
    IN p_TableId INT,
    IN p_IsActive TINYINT(1)
)
BEGIN
    UPDATE RestaurantTables
    SET IsActive = p_IsActive,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND TableId = p_TableId
      AND IsDeleted = 0;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Table_SoftDelete` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Table_SoftDelete`(
    IN p_RestaurantId INT,
    IN p_TableId INT
)
BEGIN
    UPDATE RestaurantTables
    SET IsDeleted = 1, IsActive = 0, UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId AND TableId = p_TableId AND IsDeleted = 0;

    UPDATE TableQrCodes
    SET IsActive = 0, RevokedAt = UTC_TIMESTAMP(3)
    WHERE TableId = p_TableId AND IsActive = 1;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_Table_Update` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_Table_Update`(
    IN p_RestaurantId INT,
    IN p_TableId INT,
    IN p_TableNumber VARCHAR(20),
    IN p_TableLabel VARCHAR(80),
    IN p_Capacity INT,
    IN p_FloorZone VARCHAR(60),
    IN p_IsActive TINYINT(1)
)
BEGIN
    UPDATE RestaurantTables
    SET TableNumber = p_TableNumber,
        TableLabel = p_TableLabel,
        Capacity = p_Capacity,
        FloorZone = p_FloorZone,
        IsActive = p_IsActive,
        UpdatedAt = UTC_TIMESTAMP(3)
    WHERE RestaurantId = p_RestaurantId
      AND TableId = p_TableId
      AND IsDeleted = 0;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-21 14:09:43
