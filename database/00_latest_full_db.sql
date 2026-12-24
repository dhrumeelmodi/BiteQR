-- MySQL dump 10.13  Distrib 8.4.9, for Win64 (x86_64)
--
-- Host: localhost    Database: FirstTestDB
-- ------------------------------------------------------
-- Server version	8.4.9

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
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `adminusers`
--

LOCK TABLES `adminusers` WRITE;
/*!40000 ALTER TABLE `adminusers` DISABLE KEYS */;
INSERT INTO `adminusers` VALUES (1,1,'superadmin','superadmin@bite.local','Super Admin','PBKDF2$SHA512$210000$dYAyEUoyFAKZG1XXv+zpuA==$4k6HuAzZwB9WLPvAhKpGAeTv8kj2L4y8agkzbvAoLAg=',0,NULL,'2026-12-24 12:35:41.055',1,0,'2026-12-21 09:17:51.553','2026-12-24 12:35:41.055'),(2,1,'staffuser','stafftest@gmail.com','staff','PBKDF2$SHA512$210000$+KHkjSxSOx4gNDjOZ01DBQ==$5Kq+xadhzr1nsKOqGy95nnyvlv0tRNdjvMOy4N/p9X8=',0,NULL,'2026-12-21 12:38:31.540',1,0,'2026-12-21 12:26:45.159','2026-12-21 12:38:31.540');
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
) ENGINE=InnoDB AUTO_INCREMENT=128 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `auditlogs`
--

LOCK TABLES `auditlogs` WRITE;
/*!40000 ALTER TABLE `auditlogs` DISABLE KEYS */;
INSERT INTO `auditlogs` VALUES (1,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000130-000d-f600-b63f-84710c7967bb','::1',NULL,'2026-12-23 05:22:47.078'),(2,1,1,'Admin','TABLE_DELETED','RestaurantTable','1',NULL,NULL,'{\"tableNumber\": \"T01\"}','2026-12-23 05:23:11.728'),(3,1,1,'Admin','TABLE_DELETED','RestaurantTable','2',NULL,NULL,'{\"tableNumber\": \"T02\"}','2026-12-23 05:23:13.122'),(4,1,1,'Admin','TABLE_DELETED','RestaurantTable','4',NULL,NULL,'{\"tableNumber\": \"T04\"}','2026-12-23 05:23:14.525'),(5,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000064-0008-fc00-b63f-84710c7967bb','::1',NULL,'2026-12-23 05:26:37.662'),(6,1,1,'Admin','QR_REGENERATED','TableQrCode','9',NULL,NULL,NULL,'2026-12-23 05:26:55.225'),(7,1,1,'Admin','TABLE_CREATED','RestaurantTable','9',NULL,NULL,NULL,'2026-12-23 05:26:55.228'),(8,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000090-000b-ff00-b63f-84710c7967bb','::1',NULL,'2026-12-23 05:57:45.551'),(9,1,1,'Admin','RESTAURANT_BRANDING_UPDATED','Restaurant','1','40000038-000e-f800-b63f-84710c7967bb',NULL,'{\"name\": \"Bite\", \"dietaryMode\": \"VegAndVegan\", \"logoChanged\": true, \"currencyCode\": \"INR\", \"showPrepTime\": false, \"taxRatePercent\": 5}','2026-12-23 05:59:12.652'),(10,1,NULL,'Customer','ORDER_CREATED','Order','ORD-20261223-WN9FY9','40000140-000d-fe00-b63f-84710c7967bb','::1','{\"grandTotal\": 546.0, \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerEmail\": null, \"customerMobile\": \"653269568555\"}','2026-12-23 06:00:32.665'),(11,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000048-0009-f700-b63f-84710c7967bb','::1',NULL,'2026-12-23 06:03:36.452'),(12,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000124-000d-fb00-b63f-84710c7967bb','::1',NULL,'2026-12-23 06:28:28.199'),(13,1,1,'Admin','QR_REGENERATED','TableQrCode','9',NULL,NULL,NULL,'2026-12-23 06:28:35.576'),(14,1,NULL,'Customer','ORDER_CREATED','Order','ORD-20261223-7RUE8Z','400000e6-0009-f900-b63f-84710c7967bb','::1','{\"grandTotal\": 546.0, \"tableNumber\": \"T01\", \"customerName\": \"dd\", \"customerEmail\": \"cdssddscdsc@ok.cm\", \"customerMobile\": \"8462323231\"}','2026-12-23 06:29:21.922'),(15,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000068-0009-f700-b63f-84710c7967bb','::1',NULL,'2026-12-23 06:29:55.668'),(16,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-7RUE8Z','40000111-000b-f600-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Accepted\", \"tableNumber\": \"T01\", \"customerName\": \"dd\", \"customerMobile\": \"8462323231\"}','2026-12-23 06:31:25.685'),(17,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-WN9FY9','40000113-000b-f600-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Accepted\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerMobile\": \"6532695685\"}','2026-12-23 06:31:26.681'),(18,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-7RUE8Z','400000ea-000d-fc00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Preparing\", \"tableNumber\": \"T01\", \"customerName\": \"dd\", \"customerMobile\": \"8462323231\"}','2026-12-23 06:31:30.394'),(19,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-WN9FY9','4000008a-000c-f500-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Preparing\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerMobile\": \"6532695685\"}','2026-12-23 06:31:31.453'),(20,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-7RUE8Z','4000017e-000d-fe00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Ready\", \"tableNumber\": \"T01\", \"customerName\": \"dd\", \"customerMobile\": \"8462323231\"}','2026-12-23 06:31:33.507'),(21,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-7RUE8Z','4000011d-000b-f600-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Completed\", \"tableNumber\": \"T01\", \"customerName\": \"dd\", \"customerMobile\": \"8462323231\"}','2026-12-23 06:31:34.659'),(22,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-WN9FY9','400000ff-0007-ec00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Ready\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerMobile\": \"6532695685\"}','2026-12-23 06:31:35.459'),(23,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-WN9FY9','400000ac-0005-ff00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Completed\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerMobile\": \"6532695685\"}','2026-12-23 06:31:36.025'),(24,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','400000fa-000d-fc00-b63f-84710c7967bb','::1',NULL,'2026-12-23 06:38:11.385'),(25,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000181-000d-f600-b63f-84710c7967bb','::1',NULL,'2026-12-23 06:45:09.603'),(26,1,1,'Admin','RESTAURANT_BRANDING_UPDATED','Restaurant','1','40000130-000d-fc00-b63f-84710c7967bb',NULL,'{\"name\": \"Bite\", \"dietaryMode\": \"VegAndVegan\", \"logoChanged\": true, \"currencyCode\": \"INR\", \"showPrepTime\": false, \"taxRatePercent\": 5}','2026-12-23 06:47:14.756'),(27,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000151-0007-f800-b63f-84710c7967bb','::1',NULL,'2026-12-23 06:58:14.598'),(28,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000159-0009-f900-b63f-84710c7967bb','::1',NULL,'2026-12-23 06:58:55.776'),(29,1,1,'Admin','QR_REGENERATED','TableQrCode','9',NULL,NULL,NULL,'2026-12-23 06:59:01.148'),(30,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','4000010f-000f-fd00-b63f-84710c7967bb','::1',NULL,'2026-12-23 07:19:03.948'),(31,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','0HNR0OL4I6SFG:0000006F','10.43.34.141',NULL,'2026-12-23 07:23:51.625'),(32,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','400001c2-000d-fe00-b63f-84710c7967bb','::1',NULL,'2026-12-23 07:27:55.826'),(33,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','400001d2-000d-fe00-b63f-84710c7967bb','::1',NULL,'2026-12-23 09:27:35.323'),(34,1,1,'Admin','QR_REGENERATED','TableQrCode','9',NULL,NULL,NULL,'2026-12-23 09:27:41.230'),(35,1,NULL,'Customer','ORDER_CREATED','Order','ORD-20261223-2RJLJY','40000153-000b-f200-b63f-84710c7967bb','::1','{\"grandTotal\": 1732.5, \"tableNumber\": \"T01\", \"customerName\": \"testuser\", \"customerEmail\": null, \"customerMobile\": \"6598556625\"}','2026-12-23 09:28:36.317'),(36,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','0HNR0R1NEK0RC:0000004B','10.43.34.141',NULL,'2026-12-23 09:39:03.503'),(37,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000054-0009-f500-b63f-84710c7967bb','::1',NULL,'2026-12-23 10:25:11.489'),(38,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-2RJLJY','400001cf-0007-ee00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Accepted\", \"tableNumber\": \"T01\", \"customerName\": \"testuser\", \"customerMobile\": \"6598556625\"}','2026-12-23 10:26:41.279'),(39,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-2RJLJY','400000f6-000b-fc00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Preparing\", \"tableNumber\": \"T01\", \"customerName\": \"testuser\", \"customerMobile\": \"6598556625\"}','2026-12-23 10:26:42.329'),(40,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-2RJLJY','40000168-000d-fc00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Ready\", \"tableNumber\": \"T01\", \"customerName\": \"testuser\", \"customerMobile\": \"6598556625\"}','2026-12-23 10:26:42.834'),(41,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-2RJLJY','40000185-0009-fb00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Completed\", \"tableNumber\": \"T01\", \"customerName\": \"testuser\", \"customerMobile\": \"6598556625\"}','2026-12-23 10:26:43.373'),(42,1,1,'Admin','ADMIN_PASSWORD_CHANGED','AdminUser','1','4000011e-000f-f900-b63f-84710c7967bb',NULL,NULL,'2026-12-23 10:28:38.998'),(43,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','4000019f-0007-f800-b63f-84710c7967bb','::1',NULL,'2026-12-23 10:28:57.575'),(44,1,1,'Admin','LOGIN_FAILED_PASSWORD','AdminUser','1','40000068-000c-ff00-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:06:40.951'),(45,1,1,'Admin','LOGIN_FAILED_PASSWORD','AdminUser','1','40000176-000d-fc00-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:06:44.280'),(46,1,1,'Admin','LOGIN_FAILED_PASSWORD','AdminUser','1','400001c6-0009-fa00-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:06:47.076'),(47,1,1,'Admin','LOGIN_FAILED_PASSWORD','AdminUser','1','400001c8-0009-fa00-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:06:52.676'),(48,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','400001e4-0007-ee00-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:11:24.038'),(49,1,1,'Admin','LOGIN_FAILED_PASSWORD','AdminUser','1','4000017f-000f-ff00-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:11:28.311'),(50,1,1,'Admin','LOGIN_FAILED_PASSWORD','AdminUser','1','4000019d-0009-f600-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:11:29.698'),(51,1,1,'Admin','LOGIN_FAILED_PASSWORD','AdminUser','1','400001af-0007-f800-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:11:30.909'),(52,1,1,'Admin','LOGIN_FAILED_PASSWORD','AdminUser','1','40000184-000d-fc00-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:11:32.067'),(53,1,1,'Admin','LOGIN_FAILED_PASSWORD','AdminUser','1','4000018a-000d-fc00-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:11:33.170'),(54,1,1,'Admin','LOGIN_FAILED_PASSWORD','AdminUser','1','400001a1-0009-f600-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:11:38.080'),(55,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','400001b5-0007-f800-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:11:42.269'),(56,1,1,'Admin','LOGIN_FAILED_PASSWORD','AdminUser','1','400001e4-000d-fe00-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:11:45.432'),(57,1,1,'Admin','LOGIN_FAILED_PASSWORD','AdminUser','1','400001e8-000d-fe00-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:11:56.590'),(58,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000195-000d-fc00-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:12:56.199'),(59,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000191-0009-fb00-b63f-84710c7967bb','::1',NULL,'2026-12-23 11:13:01.344'),(60,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','400001a5-0009-f900-b63f-84710c7967bb','::1',NULL,'2026-12-23 12:06:06.192'),(61,NULL,NULL,'Admin','LOGIN_FAILED_UNKNOWN','AdminUser',NULL,'400001aa-0009-f900-b63f-84710c7967bb','::1',NULL,'2026-12-23 12:12:20.078'),(62,NULL,NULL,'Admin','LOGIN_FAILED_UNKNOWN','AdminUser',NULL,'400001ac-0009-f900-b63f-84710c7967bb','::1',NULL,'2026-12-23 12:12:24.319'),(63,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','400001b0-0009-f900-b63f-84710c7967bb','::1',NULL,'2026-12-23 12:12:30.185'),(64,1,1,'Admin','QR_REGENERATED','TableQrCode','9',NULL,NULL,NULL,'2026-12-23 12:15:43.394'),(65,1,NULL,'Customer','ORDER_CREATED','Order','ORD-20261223-AKHV9L','40000165-0007-ed00-b63f-84710c7967bb','::1','{\"grandTotal\": 546.0, \"tableNumber\": \"T01\", \"customerName\": \"casa\", \"customerEmail\": \"acnk@2csaknc.com\", \"customerMobile\": \"9856956897\"}','2026-12-23 12:16:12.900'),(66,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','4000000a-000f-fa00-b63f-84710c7967bb','::1',NULL,'2026-12-23 12:22:44.316'),(67,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000069-000a-fd00-b63f-84710c7967bb','::1',NULL,'2026-12-23 12:26:47.340'),(68,1,NULL,'Customer','ORDER_CREATED','Order','ORD-20261223-LRC66U','400000af-0007-f600-b63f-84710c7967bb','::1','{\"grandTotal\": 2730.0, \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerEmail\": null, \"customerMobile\": \"6515318554\"}','2026-12-23 12:29:28.006'),(69,1,NULL,'Customer','ORDER_CREATED','Order','ORD-20261223-LG62EQ','4000002b-0007-f900-b63f-84710c7967bb','::1','{\"grandTotal\": 546.0, \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerEmail\": null, \"customerMobile\": \"6515318554\"}','2026-12-23 12:29:50.473'),(70,1,NULL,'Customer','ORDER_CREATED','Order','ORD-20261223-8QGSNL','4000011c-000d-f400-b63f-84710c7967bb','::1','{\"grandTotal\": 577.5, \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerEmail\": null, \"customerMobile\": \"6515318554\"}','2026-12-23 12:30:04.375'),(71,1,NULL,'Customer','ORDER_CREATED','Order','ORD-20261223-GG74G8','400001a6-0007-f700-b63f-84710c7967bb','::1','{\"grandTotal\": 1312.5, \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerEmail\": null, \"customerMobile\": \"6515318554\"}','2026-12-23 12:30:16.690'),(72,1,NULL,'Customer','ORDER_CREATED','Order','ORD-20261223-9KH3TQ','40000076-0009-fc00-b63f-84710c7967bb','::1','{\"grandTotal\": 577.5, \"tableNumber\": \"T01\", \"customerName\": \"ccsdrg\", \"customerEmail\": null, \"customerMobile\": \"6515318534\"}','2026-12-23 12:30:44.022'),(73,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','400001b3-0007-f400-b63f-84710c7967bb','::1',NULL,'2026-12-23 12:35:47.725'),(74,1,1,'Admin','LOGIN_FAILED_PASSWORD','AdminUser','1','4000002a-000d-fe00-b63f-84710c7967bb','::1',NULL,'2026-12-24 09:47:12.124'),(75,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','4000001a-0007-fe00-b63f-84710c7967bb','::1',NULL,'2026-12-24 09:47:18.322'),(76,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','4000000c-0007-fb00-b63f-84710c7967bb','::1',NULL,'2026-12-24 09:55:32.014'),(77,1,1,'Admin','QR_REGENERATED','TableQrCode','9',NULL,NULL,NULL,'2026-12-24 09:55:42.273'),(78,1,NULL,'Customer','ORDER_CREATED','Order','ORD-20261224-FCYRRY','40000028-000b-fe00-b63f-84710c7967bb','::1','{\"grandTotal\": 367.5, \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerEmail\": null, \"customerMobile\": \"8461431212\"}','2026-12-24 09:56:09.061'),(79,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261224-FCYRRY','40000018-0007-fb00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Accepted\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerMobile\": \"8461431212\"}','2026-12-24 09:56:36.014'),(80,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261224-FCYRRY','40000010-000b-f800-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Preparing\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerMobile\": \"8461431212\"}','2026-12-24 09:56:36.751'),(81,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261224-FCYRRY','4000001a-0007-fb00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Ready\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerMobile\": \"8461431212\"}','2026-12-24 09:56:37.339'),(82,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261224-FCYRRY','4000000e-000d-fc00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Completed\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerMobile\": \"8461431212\"}','2026-12-24 09:56:37.944'),(83,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-9KH3TQ','40000014-000b-f800-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Accepted\", \"tableNumber\": \"T01\", \"customerName\": \"ccsdrg\", \"customerMobile\": \"6515318534\"}','2026-12-24 09:56:38.687'),(84,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-9KH3TQ','40000022-0007-fb00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Preparing\", \"tableNumber\": \"T01\", \"customerName\": \"ccsdrg\", \"customerMobile\": \"6515318534\"}','2026-12-24 09:56:39.361'),(85,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-9KH3TQ','40000024-0007-fb00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Ready\", \"tableNumber\": \"T01\", \"customerName\": \"ccsdrg\", \"customerMobile\": \"6515318534\"}','2026-12-24 09:56:39.956'),(86,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-9KH3TQ','40000010-000d-fc00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Completed\", \"tableNumber\": \"T01\", \"customerName\": \"ccsdrg\", \"customerMobile\": \"6515318534\"}','2026-12-24 09:56:40.569'),(87,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-GG74G8','40000016-000f-fd00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Accepted\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:56:41.361'),(88,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-GG74G8','40000018-000f-fd00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Preparing\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:56:42.920'),(89,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-GG74G8','40000028-0007-fb00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Ready\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:56:43.626'),(90,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-GG74G8','4000001a-0009-f600-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Completed\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:56:44.316'),(91,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-8QGSNL','40000006-0006-f300-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Accepted\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:56:45.018'),(92,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-8QGSNL','4000002e-0007-fb00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Preparing\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:56:45.720'),(93,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-8QGSNL','4000000f-000c-fa00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Ready\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:56:46.263'),(94,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-8QGSNL','40000032-0007-fb00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Completed\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:56:46.948'),(95,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-LG62EQ','40000012-000d-fc00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Accepted\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:56:47.600'),(96,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-LG62EQ','40000038-0007-fb00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Preparing\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:56:49.129'),(97,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-LG62EQ','4000003c-0007-fb00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Ready\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:56:50.400'),(98,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-LG62EQ','4000001c-000b-f800-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Completed\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:56:51.281'),(99,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-LRC66U','4000001c-0009-f600-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Accepted\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:56:57.084'),(100,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-LRC66U','4000000a-0004-fd00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Preparing\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:57:35.016'),(101,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-LRC66U','4000000e-000a-f600-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Ready\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:57:38.882'),(102,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-LRC66U','4000001a-000f-fd00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Completed\", \"tableNumber\": \"T01\", \"customerName\": \"ccsd\", \"customerMobile\": \"6515318554\"}','2026-12-24 09:58:16.786'),(103,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-AKHV9L','40000014-0007-fc00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Accepted\", \"tableNumber\": \"T01\", \"customerName\": \"casa\", \"customerMobile\": \"9856956897\"}','2026-12-24 09:58:17.427'),(104,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261223-AKHV9L','40000016-0007-fc00-b63f-84710c7967bb',NULL,'{\"remarks\": \"Cancelled by admin\", \"newStatus\": \"Cancelled\", \"tableNumber\": \"T01\", \"customerName\": \"casa\", \"customerMobile\": \"9856956897\"}','2026-12-24 09:58:20.772'),(105,1,NULL,'Customer','ORDER_CREATED','Order','ORD-20261224-L65AFU','4000002a-0009-f600-b63f-84710c7967bb','::1','{\"grandTotal\": 546.0, \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerEmail\": null, \"customerMobile\": \"8461431212\"}','2026-12-24 10:00:02.232'),(106,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000008-0006-f100-b63f-84710c7967bb','::1',NULL,'2026-12-24 10:14:27.084'),(107,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261224-L65AFU','4000003c-000d-fe00-b63f-84710c7967bb',NULL,'{\"remarks\": \"Cancelled by admin\", \"newStatus\": \"Cancelled\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerMobile\": \"8461431212\"}','2026-12-24 10:15:09.289'),(108,1,1,'Admin','QR_REGENERATED','TableQrCode','9',NULL,NULL,NULL,'2026-12-24 10:15:14.913'),(109,1,NULL,'Customer','ORDER_CREATED','Order','ORD-20261224-NX4VBM','4000002f-000a-fa00-b63f-84710c7967bb','::1','{\"grandTotal\": 546.0, \"tableNumber\": \"T01\", \"customerName\": \"dhrumil\", \"customerEmail\": null, \"customerMobile\": \"6566236655\"}','2026-12-24 10:15:40.355'),(110,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261224-NX4VBM','40000011-0007-fa00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Accepted\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumil\", \"customerMobile\": \"6566236655\"}','2026-12-24 10:16:27.436'),(111,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261224-NX4VBM','40000013-0007-fa00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Preparing\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumil\", \"customerMobile\": \"6566236655\"}','2026-12-24 10:16:28.410'),(112,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261224-NX4VBM','40000017-0007-fa00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Ready\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumil\", \"customerMobile\": \"6566236655\"}','2026-12-24 10:16:28.906'),(113,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261224-NX4VBM','40000026-000a-f600-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Completed\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumil\", \"customerMobile\": \"6566236655\"}','2026-12-24 10:16:29.977'),(114,1,1,'Admin','RESTAURANT_BRANDING_UPDATED','Restaurant','1','40000020-000d-fc00-b63f-84710c7967bb',NULL,'{\"name\": \"Bite\", \"dietaryMode\": \"VegAndVegan\", \"logoChanged\": true, \"currencyCode\": \"INR\", \"showPrepTime\": false, \"taxRatePercent\": 5, \"enableCustomerReceiptPrint\": false}','2026-12-24 10:16:42.253'),(115,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000061-000d-fd00-b63f-84710c7967bb','::1',NULL,'2026-12-24 10:34:29.481'),(116,1,1,'Admin','QR_REGENERATED','TableQrCode','9',NULL,NULL,NULL,'2026-12-24 10:34:44.901'),(117,1,NULL,'Customer','ORDER_CREATED','Order','ORD-20261224-BMQJSR','4000005a-000b-fe00-b63f-84710c7967bb','::1','{\"grandTotal\": 546.0, \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerEmail\": null, \"customerMobile\": \"6566236666\"}','2026-12-24 10:34:58.478'),(118,1,1,'Admin','RESTAURANT_BRANDING_UPDATED','Restaurant','1','40000077-000d-fd00-b63f-84710c7967bb',NULL,'{\"name\": \"(unchanged)\", \"dietaryMode\": \"VegAndVegan\", \"logoChanged\": true, \"currencyCode\": \"INR\", \"showPrepTime\": false, \"taxRatePercent\": 5, \"enableCustomerReceiptPrint\": true}','2026-12-24 10:35:04.662'),(119,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','4000001c-000d-fb00-b63f-84710c7967bb','::1',NULL,'2026-12-24 11:12:32.438'),(120,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','40000033-000b-fd00-b63f-84710c7967bb','::1',NULL,'2026-12-24 12:23:42.339'),(121,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','4000002d-0007-fd00-b63f-84710c7967bb','::1',NULL,'2026-12-24 12:27:03.211'),(122,1,NULL,'Customer','ORDER_CREATED','Order','ORD-20261224-88G2J5','4000009f-000b-f800-b63f-84710c7967bb','::1','{\"grandTotal\": 399.0, \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerEmail\": null, \"customerMobile\": \"8460050036\"}','2026-12-24 12:31:19.244'),(123,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261224-88G2J5','4000004e-0009-fe00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Accepted\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerMobile\": \"8460050036\"}','2026-12-24 12:32:15.235'),(124,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261224-88G2J5','40000036-0007-f900-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Preparing\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerMobile\": \"8460050036\"}','2026-12-24 12:32:19.210'),(125,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261224-88G2J5','4000005e-000f-fe00-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Ready\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerMobile\": \"8460050036\"}','2026-12-24 12:32:26.488'),(126,1,1,'Admin','ORDER_STATUS_UPDATED','Order','ORD-20261224-88G2J5','4000003a-0007-f900-b63f-84710c7967bb',NULL,'{\"remarks\": null, \"newStatus\": \"Completed\", \"tableNumber\": \"T01\", \"customerName\": \"dhrumeel\", \"customerMobile\": \"8460050036\"}','2026-12-24 12:32:31.760'),(127,1,1,'Admin','LOGIN_SUCCESS','AdminUser','1','4000005c-0009-fd00-b63f-84710c7967bb','::1',NULL,'2026-12-24 12:35:41.059');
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
  CONSTRAINT `FK_Customers_Restaurants` FOREIGN KEY (`RestaurantId`) REFERENCES `restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `CHK_Customers_Mobile_10Digit` CHECK (regexp_like(`MobileNumber`,_utf8mb4'^[6-9][0-9]{9}$')),
  CONSTRAINT `CHK_Customers_Name_NoDigits` CHECK (((char_length(trim(`CustomerName`)) >= 2) and regexp_like(`CustomerName`,_utf8mb4'^[A-Za-z][A-Za-z .\'-]{1,119}$')))
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `customers`
--

LOCK TABLES `customers` WRITE;
/*!40000 ALTER TABLE `customers` DISABLE KEYS */;
INSERT INTO `customers` VALUES (1,1,'dhrumeel','6532695685',NULL,'2026-12-23 06:00:32.646','2026-12-23 11:36:58.590'),(2,1,'dd','8462323231','cdssddscdsc@ok.cm','2026-12-23 06:29:21.904','2026-12-23 06:29:21.904'),(3,1,'testuser','6598556625',NULL,'2026-12-23 09:28:36.296','2026-12-23 09:28:36.296'),(4,1,'casa','9856956897','acnk@2csaknc.com','2026-12-23 12:16:12.879','2026-12-23 12:16:12.879'),(5,1,'ccsd','6515318554',NULL,'2026-12-23 12:29:27.973','2026-12-23 12:30:16.614'),(6,1,'ccsdrg','6515318534',NULL,'2026-12-23 12:30:43.981','2026-12-23 12:30:43.981'),(7,1,'dhrumeel','8461431212',NULL,'2026-12-24 09:56:09.013','2026-12-24 10:00:02.194'),(8,1,'dhrumil','6566236655',NULL,'2026-12-24 10:15:40.342','2026-12-24 10:15:40.342'),(9,1,'dhrumeel','6566236666',NULL,'2026-12-24 10:34:58.452','2026-12-24 10:34:58.452'),(10,1,'dhrumeel','8460050036',NULL,'2026-12-24 12:31:19.221','2026-12-24 12:31:19.221');
/*!40000 ALTER TABLE `customers` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `errorlogs`
--

DROP TABLE IF EXISTS `errorlogs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `errorlogs` (
  `ErrorLogId` bigint NOT NULL AUTO_INCREMENT,
  `CorrelationId` varchar(64) DEFAULT NULL,
  `SourceApp` varchar(30) NOT NULL DEFAULT 'Bite.API',
  `Environment` varchar(30) DEFAULT NULL,
  `Severity` varchar(20) NOT NULL DEFAULT 'Error',
  `ErrorCode` varchar(50) DEFAULT NULL,
  `RestaurantId` int DEFAULT NULL,
  `AdminUserId` int DEFAULT NULL,
  `Username` varchar(100) DEFAULT NULL,
  `HttpMethod` varchar(10) DEFAULT NULL,
  `RequestPath` varchar(500) DEFAULT NULL,
  `QueryString` varchar(500) DEFAULT NULL,
  `StatusCode` int DEFAULT NULL,
  `ControllerName` varchar(100) DEFAULT NULL,
  `ActionName` varchar(100) DEFAULT NULL,
  `ExceptionType` varchar(250) NOT NULL,
  `Message` varchar(2000) NOT NULL,
  `InnerExceptionType` varchar(250) DEFAULT NULL,
  `InnerExceptionMessage` varchar(2000) DEFAULT NULL,
  `StackTrace` longtext,
  `RequestBody` text,
  `HeadersJson` text,
  `IpAddress` varchar(64) DEFAULT NULL,
  `UserAgent` varchar(500) DEFAULT NULL,
  `MachineName` varchar(100) DEFAULT NULL,
  `AdditionalDataJson` json DEFAULT NULL,
  `CreatedAt` datetime(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`ErrorLogId`),
  KEY `IX_ErrorLogs_CreatedAt` (`CreatedAt`),
  KEY `IX_ErrorLogs_CorrelationId` (`CorrelationId`),
  KEY `IX_ErrorLogs_SourceApp_Severity` (`SourceApp`,`Severity`),
  KEY `IX_ErrorLogs_RestaurantId` (`RestaurantId`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `errorlogs`
--

LOCK TABLES `errorlogs` WRITE;
/*!40000 ALTER TABLE `errorlogs` DISABLE KEYS */;
INSERT INTO `errorlogs` VALUES (1,'40000027-000b-fd00-b63f-84710c7967bb','Bite.API','Development','Error','INTERNAL_ERROR',1,1,'superadmin','POST','/api/v1/tables/create',NULL,500,'Tables','Create','MySqlConnector.MySqlException','Duplicate entry \'1-T01\' for key \'restauranttables.UQ_RestaurantTables_Rest_Num\'',NULL,NULL,'MySqlConnector.MySqlException (0x80004005): Duplicate entry \'1-T01\' for key \'restauranttables.UQ_RestaurantTables_Rest_Num\'\r\n   at MySqlConnector.Core.ServerSession.ReceiveReplyAsync(IOBehavior ioBehavior, CancellationToken cancellationToken) in /_/src/MySqlConnector/Core/ServerSession.cs:line 1203\r\n   at MySqlConnector.Core.ResultSet.ReadResultSetHeaderAsync(IOBehavior ioBehavior) in /_/src/MySqlConnector/Core/ResultSet.cs:line 37\r\n   at MySqlConnector.MySqlDataReader.ActivateResultSet(CancellationToken cancellationToken) in /_/src/MySqlConnector/MySqlDataReader.cs:line 133\r\n   at MySqlConnector.MySqlDataReader.InitAsync(CommandListPosition commandListPosition, ICommandPayloadCreator payloadCreator, IDictionary`2 cachedProcedures, IMySqlCommand command, CommandBehavior behavior, Activity activity, IOBehavior ioBehavior, CancellationToken cancellationToken) in /_/src/MySqlConnector/MySqlDataReader.cs:line 492\r\n   at MySqlConnector.Core.CommandExecutor.ExecuteReaderAsync(CommandListPosition commandListPosition, ICommandPayloadCreator payloadCreator, CommandBehavior behavior, Activity activity, IOBehavior ioBehavior, CancellationToken cancellationToken) in /_/src/MySqlConnector/Core/CommandExecutor.cs:line 58\r\n   at MySqlConnector.MySqlCommand.ExecuteNonQueryAsync(IOBehavior ioBehavior, CancellationToken cancellationToken) in /_/src/MySqlConnector/MySqlCommand.cs:line 307\r\n   at Bite.API.Data.SecureDatabaseExecutor.ExecuteNonQueryAsync(String storedProcedure, IReadOnlyList`1 parameters, CancellationToken cancellationToken) in D:\\New folder\\BiteQR\\src\\Bite.API\\Data\\SecureDatabaseExecutor.cs:line 44\r\n   at Bite.API.Data.SecureDatabaseExecutor.ExecuteNonQueryAsync(String storedProcedure, IReadOnlyList`1 parameters, CancellationToken cancellationToken) in D:\\New folder\\BiteQR\\src\\Bite.API\\Data\\SecureDatabaseExecutor.cs:line 45\r\n   at Bite.API.Data.SecureDatabaseExecutor.ExecuteNonQueryAsync(String storedProcedure, IReadOnlyList`1 parameters, CancellationToken cancellationToken) in D:\\New folder\\BiteQR\\src\\Bite.API\\Data\\SecureDatabaseExecutor.cs:line 45\r\n   at Bite.Application.Services.TableService.CreateAsync(TableCreateRequestDto request, CancellationToken cancellationToken) in D:\\New folder\\BiteQR\\src\\Bite.Application\\Services\\RestaurantAndTableServices.cs:line 417\r\n   at Bite.API.Controllers.V1.TablesController.Create(TableCreateRequestDto request, CancellationToken ct) in D:\\New folder\\BiteQR\\src\\Bite.API\\Controllers\\V1\\ApiControllers.cs:line 161\r\n   at Microsoft.AspNetCore.Mvc.Infrastructure.ActionMethodExecutor.TaskOfIActionResultExecutor.Execute(ActionContext actionContext, IActionResultTypeMapper mapper, ObjectMethodExecutor executor, Object controller, Object[] arguments)\r\n   at Microsoft.AspNetCore.Mvc.Infrastructure.ControllerActionInvoker.<InvokeActionMethodAsync>g__Awaited|12_0(ControllerActionInvoker invoker, ValueTask`1 actionResultValueTask)\r\n   at Microsoft.AspNetCore.Mvc.Infrastructure.ControllerActionInvoker.<InvokeNextActionFilterAsync>g__Awaited|10_0(ControllerActionInvoker invoker, Task lastTask, State next, Scope scope, Object state, Boolean isCompleted)\r\n   at Microsoft.AspNetCore.Mvc.Infrastructure.ControllerActionInvoker.Rethrow(ActionExecutedContextSealed context)\r\n   at Microsoft.AspNetCore.Mvc.Infrastructure.ControllerActionInvoker.Next(State& next, Scope& scope, Object& state, Boolean& isCompleted)\r\n   at Microsoft.AspNetCore.Mvc.Infrastructure.ControllerActionInvoker.<InvokeInnerFilterAsync>g__Awaited|13_0(ControllerActionInvoker invoker, Task lastTask, State next, Scope scope, Object state, Boolean isCompleted)\r\n   at Microsoft.AspNetCore.Mvc.Infrastructure.ResourceInvoker.<InvokeFilterPipelineAsync>g__Awaited|20_0(ResourceInvoker invoker, Task lastTask, State next, Scope scope, Object state, Boolean isCompleted)\r\n   at Microsoft.AspNetCore.Mvc.Infrastructure.ResourceInvoker.<InvokeAsync>g__Awaited|17_0(ResourceInvoker invoker, Task task, IDisposable scope)\r\n   at Microsoft.AspNetCore.Mvc.Infrastructure.ResourceInvoker.<InvokeAsync>g__Awaited|17_0(ResourceInvoker invoker, Task task, IDisposable scope)\r\n   at Microsoft.AspNetCore.Authorization.AuthorizationMiddleware.Invoke(HttpContext context)\r\n   at Microsoft.AspNetCore.Authentication.AuthenticationMiddleware.Invoke(HttpContext context)\r\n   at Bite.API.Middleware.ServiceRequestAuthMiddleware.InvokeAsync(HttpContext context, IOptions`1 encryptionOptions, IHmacSigner hmacSigner, IAesGcmProtector aesProtector) in D:\\New folder\\BiteQR\\src\\Bite.API\\Middleware\\ApiMiddlewares.cs:line 343\r\n   at Swashbuckle.AspNetCore.SwaggerUI.SwaggerUIMiddleware.Invoke(HttpContext httpContext)\r\n   at Swashbuckle.AspNetCore.Swagger.SwaggerMiddleware.Invoke(HttpContext httpContext, ISwaggerProvider swaggerProvider)\r\n   at Bite.API.Middleware.GlobalExceptionMiddleware.InvokeAsync(HttpContext context, IErrorLogService errorLogService) in D:\\New folder\\BiteQR\\src\\Bite.API\\Middleware\\ApiMiddlewares.cs:line 85','{\"restaurantId\":1,\"tableNumber\":\"T01\",\"tableLabel\":\"Window Side\",\"capacity\":6,\"floorZone\":\"Ground Floor\",\"adminUserId\":null}','{\"Accept\":\"application/json\",\"Content-Type\":\"application/json; charset=utf-8\",\"Content-Length\":\"124\",\"Host\":\"localhost:44399\",\"X-Correlation-Id\":\"40000027-000b-fd00-b63f-84710c7967bb\"}','::1',NULL,'DHRUMEEL','{\"scheme\": \"https\", \"endpoint\": \"Bite.API.Controllers.V1.TablesController.Create (Bite.API)\", \"protocol\": \"HTTP/1.1\"}','2026-12-23 05:24:28.669');
/*!40000 ALTER TABLE `errorlogs` ENABLE KEYS */;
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
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `foodcategories`
--

LOCK TABLES `foodcategories` WRITE;
/*!40000 ALTER TABLE `foodcategories` DISABLE KEYS */;
INSERT INTO `foodcategories` VALUES (1,1,'Fondue','Warm, velvety dipping pots served with toasted artisan bites and fresh accompaniments.',1,1,0,'2026-12-23 05:18:20.861','2026-12-23 05:18:20.861'),(2,1,'Side by Side','Crisp sharing plates, loaded fries, and warm dips made for the table.',2,1,0,'2026-12-23 05:18:20.861','2026-12-23 05:18:20.861'),(3,1,'Oriental','Wok-tossed noodles, crispy starters, and fragrant Asian curries.',3,1,0,'2026-12-23 05:18:20.861','2026-12-23 05:18:20.861'),(4,1,'Bread Affairs','Toasts, sandwiches, and croissants. Choose White Jumbo/Panini or Sourdough (+₹50).',4,1,0,'2026-12-23 05:18:20.861','2026-12-23 05:18:20.861'),(5,1,'Bowls','Wholesome, layered comfort bowls packed with grains, greens, and bold house sauces.',5,1,0,'2026-12-23 05:18:20.861','2026-12-23 05:18:20.861'),(6,1,'Signature Mocktails','House-crafted mojitos, chilled iced teas, thick shakes, and popping bubble teas.',6,1,0,'2026-12-23 05:18:20.861','2026-12-23 05:18:20.861');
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
  `VideoPath` varchar(300) DEFAULT NULL,
  `PreparationMinutes` int NOT NULL DEFAULT '15',
  `IsAvailable` tinyint(1) NOT NULL DEFAULT '1',
  `IsFeatured` tinyint(1) NOT NULL DEFAULT '0',
  `SupportsJain` tinyint(1) NOT NULL DEFAULT '0',
  `OptionGroupName` varchar(80) DEFAULT NULL,
  `CustomOptionsJson` varchar(2000) DEFAULT NULL,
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
) ENGINE=InnoDB AUTO_INCREMENT=53 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `fooditems`
--

LOCK TABLES `fooditems` WRITE;
/*!40000 ALTER TABLE `fooditems` DISABLE KEYS */;
INSERT INTO `fooditems` VALUES (1,1,1,'4 Cheese Fondue','Silky blend of cheddar, mozzarella, parmesan, and gouda served warm with toasted bread cubes and sautéed veggies.',520.00,1,'/assets/images/food-main.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',16,1,1,1,NULL,NULL,0,1,0,'2026-12-23 05:18:20.868','2026-12-23 09:40:23.935'),(2,1,1,'Chocolate Fondue','Rich melted Belgian-style dark & milk chocolate pot served with fresh seasonal fruits, marshmallows, and brownie bites.',550.00,1,'/assets/images/food-dessert.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',14,1,1,0,NULL,NULL,2,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(3,1,1,'Basil Pesto Fondue','Creamy cheese fondue folded with fresh house basil pesto, paired with warm garlic-free herb bread bites and roasted veggies.',520.00,1,'/assets/images/food-main.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',16,1,0,1,NULL,NULL,3,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(4,1,2,'Peri Peri Fries','Golden skin-on potato fries tossed in smoky, zesty peri peri seasoning.',250.00,1,'/assets/images/food-starter.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',10,1,0,0,NULL,NULL,1,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(5,1,2,'Butter Garlic Fries','Crisp fries glazed with herb butter and golden roasted garlic.',250.00,1,'/assets/images/food-starter.svg',NULL,10,1,0,0,NULL,NULL,2,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(6,1,2,'Cheesy Loaded Fries','Crispy fries smothered in molten cheddar sauce, jalapeños, and cracked pepper.',280.00,1,'/assets/images/food-starter.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',12,1,1,0,NULL,NULL,3,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(7,1,2,'Quesadilla','Toasted flour tortilla stuffed with spiced veggies, sweet corn, and melted cheese. Served with salsa and sour cream.',300.00,1,'/assets/images/food-starter.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',14,1,0,1,NULL,NULL,4,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(8,1,2,'Cheese Corn Balls','Crisp golden bites filled with sweet corn, creamy melted cheese, and garden herbs.',320.00,1,'/assets/images/food-starter.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',14,1,0,1,NULL,NULL,5,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(9,1,2,'Overloaded Nachos','Crunchy tortilla chips layered with warm cheese sauce, black beans, jalapeños, olives, salsa, and sour cream.',350.00,1,'/assets/images/food-starter.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',12,1,1,1,NULL,NULL,6,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(10,1,2,'Loaded Mushroom Balls','Savory button mushroom and herbed cheese croquettes, crumb-fried till crisp.',350.00,1,'/assets/images/food-starter.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',15,1,0,0,NULL,NULL,7,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(11,1,2,'Chip and Dip Platter','House-baked tortilla and pita chips paired with chunky tomato salsa, herbed cheese dip, and sour cream.',350.00,1,'/assets/images/food-starter.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',10,1,0,1,NULL,NULL,8,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(12,1,3,'Veg. Hakka Noodles','Classic wok-tossed noodles with crisp bell peppers, cabbage, and light soy seasoning.',320.00,1,'/assets/images/food-main.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',14,1,0,1,NULL,NULL,1,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(13,1,3,'Chilli Garlic Noodles','Fiery wok-tossed noodles finished with burnt garlic, red chilli flakes, and spring greens.',350.00,1,'/assets/images/food-main.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',14,1,0,0,NULL,NULL,2,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(14,1,3,'Manchurian Noodles','Smoky stir-fried noodles tossed with crispy vegetable Manchurian balls in savory dark sauce.',350.00,1,'/assets/images/food-main.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',16,1,0,1,NULL,NULL,3,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(15,1,3,'Paneer Chilli','Crispy cottage cheese cubes tossed with crunchy peppers in a bold, tangy Indo-Chinese glaze.',380.00,1,'/assets/images/food-main.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',15,1,1,1,NULL,NULL,4,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(16,1,3,'Veg. Manchurian','Crispy vegetable dumplings simmered in a rich, glossy ginger-soy sauce.',350.00,1,'/assets/images/food-main.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',15,1,0,1,NULL,NULL,5,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(17,1,3,'Crispy Chilli Baby Corn','Golden battered baby corn tossed with sweet chilli, cracked pepper, and sesame.',350.00,1,'/assets/images/food-starter.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',14,1,0,1,NULL,NULL,6,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(18,1,3,'Thai Curry (Red / Green)','Fragrant coconut curry simmered with exotic vegetables and sweet basil, served with steamed jasmine rice. Choose Red or Green.',420.00,1,'/assets/images/food-main.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',18,1,1,1,'Choose Curry Base','[{\"label\":\"Red Curry\",\"extraPrice\":0,\"description\":\"Rich & mildly spiced coconut red curry\"},{\"label\":\"Green Curry\",\"extraPrice\":0,\"description\":\"Aromatic sweet-basil & herb coconut green curry\"}]',7,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.442'),(19,1,4,'Bruschetta Pomodoro','Toasted bread topped with ripe vine tomatoes, fresh basil, olive oil, and aged balsamic drizzle.',250.00,1,'/assets/images/food-bread.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',10,1,0,1,'Choose Bread','[{\"label\":\"White Jumbo / Panini\",\"extraPrice\":0,\"description\":\"Classic cafe loaf or grilled panini\"},{\"label\":\"Sourdough Bread\",\"extraPrice\":50,\"description\":\"Naturally fermented crusty artisan sourdough\"}]',1,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.447'),(20,1,4,'Cheesy Garlic Toast','Oven-toasted slices brushed with roasted garlic butter and baked golden with melted mozzarella.',280.00,1,'/assets/images/food-bread.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',10,1,0,0,'Choose Bread','[{\"label\":\"White Jumbo / Panini\",\"extraPrice\":0,\"description\":\"Classic cafe loaf or grilled panini\"},{\"label\":\"Sourdough Bread\",\"extraPrice\":50,\"description\":\"Naturally fermented crusty artisan sourdough\"}]',2,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.447'),(21,1,4,'Tandoori Paneer Sandwich','Smoky char-grilled tandoori paneer, crunchy peppers, and mint mayo layered inside toasted bread.',330.00,1,'/assets/images/food-bread.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',14,1,0,1,'Choose Bread','[{\"label\":\"White Jumbo / Panini\",\"extraPrice\":0,\"description\":\"Classic cafe loaf or grilled panini\"},{\"label\":\"Sourdough Bread\",\"extraPrice\":50,\"description\":\"Naturally fermented crusty artisan sourdough\"}]',3,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.447'),(22,1,4,'Basil Pesto Croissant Sandwich','Flaky butter croissant filled with house basil pesto, fresh mozzarella, tomato, and crisp greens.',350.00,1,'/assets/images/food-bread.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',12,1,1,1,'Choose Bread','[{\"label\":\"Classic Croissant\",\"extraPrice\":0,\"description\":\"Flaky house butter croissant\"},{\"label\":\"Sourdough Bread\",\"extraPrice\":50,\"description\":\"Naturally fermented crusty artisan sourdough\"}]',4,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.447'),(23,1,4,'Avocado Tomatina Toast','Smashed creamy avocado over warm toast crowned with cherry tomato confit, sea salt, and microgreens.',350.00,1,'/assets/images/food-bread.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',10,1,1,1,'Choose Bread','[{\"label\":\"White Jumbo / Panini\",\"extraPrice\":0,\"description\":\"Classic cafe loaf or grilled panini\"},{\"label\":\"Sourdough Bread\",\"extraPrice\":50,\"description\":\"Naturally fermented crusty artisan sourdough\"}]',5,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.447'),(24,1,4,'Guac Toastie','Zesty lime guacamole layered with crisp greens, sweet corn, and flaky chilli sea salt.',350.00,1,'/assets/images/food-bread.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',10,1,0,1,'Choose Bread','[{\"label\":\"White Jumbo / Panini\",\"extraPrice\":0,\"description\":\"Classic cafe loaf or grilled panini\"},{\"label\":\"Sourdough Bread\",\"extraPrice\":50,\"description\":\"Naturally fermented crusty artisan sourdough\"}]',6,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.447'),(25,1,4,'Cheesy Chilli Toast','Crisp toast topped with bubbling cheddar-mozzarella blend and finely diced green chillies.',280.00,1,'/assets/images/food-bread.svg',NULL,10,1,0,1,'Choose Bread','[{\"label\":\"White Jumbo / Panini\",\"extraPrice\":0,\"description\":\"Classic cafe loaf or grilled panini\"},{\"label\":\"Sourdough Bread\",\"extraPrice\":50,\"description\":\"Naturally fermented crusty artisan sourdough\"}]',7,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.447'),(26,1,4,'Veg Club Sandwich','Triple-decker toasted classic packed with crunchy veggies, cheese slice, and creamy house dressing.',300.00,1,'/assets/images/food-bread.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',14,1,0,1,'Choose Bread','[{\"label\":\"White Jumbo / Panini\",\"extraPrice\":0,\"description\":\"Classic cafe loaf or grilled panini\"},{\"label\":\"Sourdough Bread\",\"extraPrice\":50,\"description\":\"Naturally fermented crusty artisan sourdough\"}]',8,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.447'),(27,1,4,'Creamy Mushroom Sandwich','Thyme-sautéed button mushrooms folded in rich creamy sauce and melted cheese, grilled golden.',330.00,1,'/assets/images/food-bread.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',14,1,0,0,'Choose Bread','[{\"label\":\"White Jumbo / Panini\",\"extraPrice\":0,\"description\":\"Classic cafe loaf or grilled panini\"},{\"label\":\"Sourdough Bread\",\"extraPrice\":50,\"description\":\"Naturally fermented crusty artisan sourdough\"}]',9,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.447'),(28,1,4,'Mediterranean Sandwich','Grilled zucchini, roasted bell peppers, olives, feta, and herb spread on warm toasted bread.',350.00,1,'/assets/images/food-bread.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',14,1,0,1,'Choose Bread','[{\"label\":\"White Jumbo / Panini\",\"extraPrice\":0,\"description\":\"Classic cafe loaf or grilled panini\"},{\"label\":\"Sourdough Bread\",\"extraPrice\":50,\"description\":\"Naturally fermented crusty artisan sourdough\"}]',10,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.447'),(29,1,4,'Sourdough Bread Upgrade','Artisan sourdough bread upgrade add-on for Bread Affairs toasts and sandwiches (+₹50 per serving).',50.00,1,'/assets/images/food-bread.svg',NULL,0,1,0,0,NULL,NULL,99,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(30,1,5,'Peri Peri Bowl','Herb rice topped with smoky peri peri veggies, grilled paneer, crunchy slaw, and creamy peri peri drizzle.',380.00,1,'/assets/images/food-main.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',16,1,0,1,NULL,NULL,1,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(31,1,5,'Mexican Bowl','Cilantro-lime rice loaded with spiced beans, charred corn, fresh salsa, cheese, and sour cream.',380.00,1,'/assets/images/food-main.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',16,1,0,1,NULL,NULL,2,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(32,1,5,'Buddha Bowl','Nourishing mix of warm grains, roasted seasonal vegetables, crisp greens, seeds, and tahini-lemon dressing.',400.00,1,'/assets/images/food-main.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',16,1,1,1,NULL,NULL,3,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(33,1,5,'Hummus Platter','Silky whipped classic hummus drizzled with olive oil, served with warm pita, olives, and crisp crudités.',450.00,1,'/assets/images/food-starter.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',12,1,1,0,NULL,NULL,4,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(34,1,5,'Burrito Bowl','Seasoned Mexican rice, fajita peppers, kidney beans, melted cheese, crisp tortilla strips, and salsa.',380.00,1,'/assets/images/food-main.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',16,1,0,1,NULL,NULL,5,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(35,1,5,'Hum Pum Paneer Bowl','Signature smoky cottage cheese cooked in velvety tomato-herb gravy over fragrant seasoned rice.',400.00,1,'/assets/images/food-main.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',18,1,0,1,NULL,NULL,6,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(36,1,5,'Mexican Hot Pot','Sizzling layered bowl of spiced Mexican rice, beans, molten cheese, roasted veggies, and crisp nachos.',400.00,1,'/assets/images/food-main.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',18,1,0,1,NULL,NULL,7,1,0,'2026-12-23 05:18:20.868','2026-12-23 11:02:53.438'),(37,1,6,'Mint Mojito','Mojito · Muddled garden mint leaves, fresh lime juice, raw sugar, and sparkling fizz over crushed ice.',200.00,1,'/assets/images/food-drink.svg',NULL,5,1,0,0,NULL,NULL,1,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(38,1,6,'Watermelon Mojito','Mojito · Chilled fresh watermelon muddled with crisp mint, zesty lime, and sparkling soda.',220.00,1,'/assets/images/food-drink.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',6,1,0,0,NULL,NULL,2,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(39,1,6,'Cranberry Mojito','Mojito · Bright cranberry cooler layered with fresh mint sprigs, lime, and crushed ice.',220.00,1,'/assets/images/food-drink.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',6,1,0,0,NULL,NULL,3,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(40,1,6,'Litchi Lemon Mojito','Mojito · Sweet floral litchi paired with crisp lemon juice, garden mint, and bubbly fizz.',230.00,1,'/assets/images/food-drink.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',6,1,0,0,NULL,NULL,4,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(41,1,6,'Chilli Guava Mojito','Mojito · Refreshing pink guava with fresh mint, lime, and a lively spiced chilli-salt rim.',230.00,1,'/assets/images/food-drink.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',6,1,1,0,NULL,NULL,5,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(42,1,6,'Lemon Iced Tea','Iced Tea · Classic cold-brewed black tea infused with zesty fresh lemon and light sweetness.',200.00,1,'/assets/images/food-drink.svg',NULL,5,1,0,0,NULL,NULL,6,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(43,1,6,'Peach Iced Tea','Iced Tea · Smooth chilled black tea delicately sweetened with ripe juicy peach.',200.00,1,'/assets/images/food-drink.svg',NULL,5,1,0,0,NULL,NULL,7,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(44,1,6,'Chocolate Chip Shake','Thick Shake · Creamy chocolate milkshake blended generously with crunchy dark choco chips.',220.00,1,'/assets/images/food-drink.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',7,1,0,0,NULL,NULL,8,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(45,1,6,'Oreo Shake','Thick Shake · Smooth vanilla-chocolate shake loaded with crushed Oreo cookies and drizzle.',220.00,1,'/assets/images/food-drink.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',7,1,0,0,NULL,NULL,9,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(46,1,6,'Kit Kat Shake','Thick Shake · Rich malted chocolate shake whipped with crisp wafer Kit Kat bars.',230.00,1,'/assets/images/food-drink.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',7,1,0,0,NULL,NULL,10,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(47,1,6,'Blueberry Shake','Thick Shake · Velvety cream shake swirled with sweet-tart wild blueberry compote.',230.00,1,'/assets/images/food-drink.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',7,1,0,0,NULL,NULL,11,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(48,1,6,'Nutella Shake','Thick Shake · Decadent roasted hazelnut-cocoa Nutella blended silky with cold cream and milk.',260.00,1,'/assets/images/food-drink.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',8,1,0,0,NULL,NULL,12,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(49,1,6,'Choco Brownie Shake','Thick Shake · Indulgent dark chocolate shake spun thick with fudgy warm-baked brownie chunks.',250.00,1,'/assets/images/food-drink.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',8,1,0,0,NULL,NULL,13,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(50,1,6,'Biscoff Shake','Thick Shake · Caramelised Lotus Biscoff cookie butter whipped rich with cold cream and biscuit crumble.',260.00,1,'/assets/images/food-drink.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',8,1,1,0,NULL,NULL,14,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(51,1,6,'Berry Blast Bubble Tea','Bubble Tea · Chilled mixed-berry milk tea packed with juicy popping fruit boba pearls.',250.00,1,'/assets/images/food-drink.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',7,1,1,0,NULL,NULL,15,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868'),(52,1,6,'Cranberry Bubble Tea','Bubble Tea · Crisp, refreshing cranberry iced brew topped with sweet popping boba pearls.',250.00,1,'/assets/images/food-drink.svg','/uploads/food-videos/vid_20261222_70106003bfc65252f2e09364.mp4',7,1,0,0,NULL,NULL,16,1,0,'2026-12-23 05:18:20.868','2026-12-23 05:18:20.868');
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
) ENGINE=InnoDB AUTO_INCREMENT=15 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `orderitems`
--

LOCK TABLES `orderitems` WRITE;
/*!40000 ALTER TABLE `orderitems` DISABLE KEYS */;
INSERT INTO `orderitems` VALUES (1,1,1,'4 Cheese Fondue',1,520.00,1,520.00),(2,2,1,'4 Cheese Fondue',1,520.00,1,520.00),(3,3,2,'Chocolate Fondue',1,550.00,3,1650.00),(4,4,1,'4 Cheese Fondue',1,520.00,1,520.00),(5,5,1,'4 Cheese Fondue',1,520.00,5,2600.00),(6,6,1,'4 Cheese Fondue',1,520.00,1,520.00),(7,7,2,'Chocolate Fondue',1,550.00,1,550.00),(8,8,4,'Peri Peri Fries',1,250.00,5,1250.00),(9,9,2,'Chocolate Fondue',1,550.00,1,550.00),(10,10,14,'Manchurian Noodles',1,350.00,1,350.00),(11,11,1,'4 Cheese Fondue',1,520.00,1,520.00),(12,12,1,'4 Cheese Fondue',1,520.00,1,520.00),(13,13,1,'4 Cheese Fondue',1,520.00,1,520.00),(14,14,34,'Burrito Bowl',1,380.00,1,380.00);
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
) ENGINE=InnoDB AUTO_INCREMENT=15 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `orders`
--

LOCK TABLES `orders` WRITE;
/*!40000 ALTER TABLE `orders` DISABLE KEYS */;
INSERT INTO `orders` VALUES (1,'ORD-20261223-WN9FY9',1,9,1,5,1,520.00,5.00,26.00,546.00,NULL,NULL,'2026-12-23 06:00:32.650','2026-12-23 06:31:26.629','2026-12-23 06:31:31.406','2026-12-23 06:31:35.411','2026-12-23 06:31:35.980',NULL,'2026-12-23 06:00:32.650','2026-12-23 06:31:35.980'),(2,'ORD-20261223-7RUE8Z',1,9,2,5,1,520.00,5.00,26.00,546.00,NULL,NULL,'2026-12-23 06:29:21.907','2026-12-23 06:31:25.679','2026-12-23 06:31:30.388','2026-12-23 06:31:33.500','2026-12-23 06:31:34.612',NULL,'2026-12-23 06:29:21.907','2026-12-23 06:31:34.612'),(3,'ORD-20261223-2RJLJY',1,9,3,5,1,1650.00,5.00,82.50,1732.50,'Chocolate Fondue: Extra chocolate dip, Extra brownie bites, Serve warm, Extra fresh fruits',NULL,'2026-12-23 09:28:36.300','2026-12-23 10:26:41.238','2026-12-23 10:26:42.322','2026-12-23 10:26:42.787','2026-12-23 10:26:43.330',NULL,'2026-12-23 09:28:36.300','2026-12-23 10:26:43.330'),(4,'ORD-20261223-AKHV9L',1,9,4,6,1,520.00,5.00,26.00,546.00,'4 Cheese Fondue: Jain','Cancelled by admin','2026-12-23 12:16:12.882','2026-12-24 09:58:17.422',NULL,NULL,NULL,'2026-12-24 09:58:20.724','2026-12-23 12:16:12.882','2026-12-24 09:58:20.724'),(5,'ORD-20261223-LRC66U',1,9,5,5,1,2600.00,5.00,130.00,2730.00,NULL,NULL,'2026-12-23 12:29:27.977','2026-12-24 09:56:57.077','2026-12-24 09:57:34.968','2026-12-24 09:57:38.878','2026-12-24 09:58:16.728',NULL,'2026-12-23 12:29:27.977','2026-12-24 09:58:16.728'),(6,'ORD-20261223-LG62EQ',1,9,5,5,1,520.00,5.00,26.00,546.00,NULL,NULL,'2026-12-23 12:29:50.468','2026-12-24 09:56:47.594','2026-12-24 09:56:49.083','2026-12-24 09:56:50.323','2026-12-24 09:56:51.234',NULL,'2026-12-23 12:29:50.468','2026-12-24 09:56:51.234'),(7,'ORD-20261223-8QGSNL',1,9,5,5,1,550.00,5.00,27.50,577.50,NULL,NULL,'2026-12-23 12:30:04.367','2026-12-24 09:56:44.972','2026-12-24 09:56:45.673','2026-12-24 09:56:46.178','2026-12-24 09:56:46.922',NULL,'2026-12-23 12:30:04.367','2026-12-24 09:56:46.922'),(8,'ORD-20261223-GG74G8',1,9,5,5,1,1250.00,5.00,62.50,1312.50,NULL,NULL,'2026-12-23 12:30:16.685','2026-12-24 09:56:41.348','2026-12-24 09:56:42.866','2026-12-24 09:56:43.579','2026-12-24 09:56:44.306',NULL,'2026-12-23 12:30:16.685','2026-12-24 09:56:44.306'),(9,'ORD-20261223-9KH3TQ',1,9,6,5,1,550.00,5.00,27.50,577.50,'Chocolate Fondue: quick',NULL,'2026-12-23 12:30:44.018','2026-12-24 09:56:38.682','2026-12-24 09:56:39.356','2026-12-24 09:56:39.922','2026-12-24 09:56:40.533',NULL,'2026-12-23 12:30:44.018','2026-12-24 09:56:40.533'),(10,'ORD-20261224-FCYRRY',1,9,7,5,1,350.00,5.00,17.50,367.50,NULL,NULL,'2026-12-24 09:56:09.019','2026-12-24 09:56:36.005','2026-12-24 09:56:36.747','2026-12-24 09:56:37.292','2026-12-24 09:56:37.940',NULL,'2026-12-24 09:56:09.019','2026-12-24 09:56:37.940'),(11,'ORD-20261224-L65AFU',1,9,7,6,1,520.00,5.00,26.00,546.00,NULL,'Cancelled by admin','2026-12-24 10:00:02.226',NULL,NULL,NULL,NULL,'2026-12-24 10:15:09.275','2026-12-24 10:00:02.226','2026-12-24 10:15:09.275'),(12,'ORD-20261224-NX4VBM',1,9,8,5,1,520.00,5.00,26.00,546.00,NULL,NULL,'2026-12-24 10:15:40.344','2026-12-24 10:16:27.399','2026-12-24 10:16:28.363','2026-12-24 10:16:28.900','2026-12-24 10:16:29.930',NULL,'2026-12-24 10:15:40.344','2026-12-24 10:16:29.930'),(13,'ORD-20261224-BMQJSR',1,9,9,1,1,520.00,5.00,26.00,546.00,NULL,NULL,'2026-12-24 10:34:58.457',NULL,NULL,NULL,NULL,NULL,'2026-12-24 10:34:58.457','2026-12-24 10:34:58.465'),(14,'ORD-20261224-88G2J5',1,9,10,5,1,380.00,5.00,19.00,399.00,NULL,NULL,'2026-12-24 12:31:19.225','2026-12-24 12:32:15.179','2026-12-24 12:32:19.161','2026-12-24 12:32:26.440','2026-12-24 12:32:31.713',NULL,'2026-12-24 12:31:19.225','2026-12-24 12:32:31.713');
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
) ENGINE=InnoDB AUTO_INCREMENT=62 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `orderstatushistory`
--

LOCK TABLES `orderstatushistory` WRITE;
/*!40000 ALTER TABLE `orderstatushistory` DISABLE KEYS */;
INSERT INTO `orderstatushistory` VALUES (1,1,NULL,1,NULL,'Order placed by customer via QR menu','2026-12-23 06:00:32.650'),(2,2,NULL,1,NULL,'Order placed by customer via QR menu','2026-12-23 06:29:21.907'),(3,2,1,2,1,NULL,'2026-12-23 06:31:25.680'),(4,1,1,2,1,NULL,'2026-12-23 06:31:26.677'),(5,2,2,3,1,NULL,'2026-12-23 06:31:30.388'),(6,1,2,3,1,NULL,'2026-12-23 06:31:31.449'),(7,2,3,4,1,NULL,'2026-12-23 06:31:33.501'),(8,2,4,5,1,NULL,'2026-12-23 06:31:34.655'),(9,1,3,4,1,NULL,'2026-12-23 06:31:35.454'),(10,1,4,5,1,NULL,'2026-12-23 06:31:36.021'),(11,3,NULL,1,NULL,'Order placed by customer via QR menu','2026-12-23 09:28:36.300'),(12,3,1,2,1,NULL,'2026-12-23 10:26:41.239'),(13,3,2,3,1,NULL,'2026-12-23 10:26:42.322'),(14,3,3,4,1,NULL,'2026-12-23 10:26:42.829'),(15,3,4,5,1,NULL,'2026-12-23 10:26:43.369'),(16,4,NULL,1,NULL,'Order placed by customer via QR menu','2026-12-23 12:16:12.884'),(17,5,NULL,1,NULL,'Order placed by customer via QR menu','2026-12-23 12:29:27.977'),(18,6,NULL,1,NULL,'Order placed by customer via QR menu','2026-12-23 12:29:50.468'),(19,7,NULL,1,NULL,'Order placed by customer via QR menu','2026-12-23 12:30:04.367'),(20,8,NULL,1,NULL,'Order placed by customer via QR menu','2026-12-23 12:30:16.685'),(21,9,NULL,1,NULL,'Order placed by customer via QR menu','2026-12-23 12:30:44.018'),(22,10,NULL,1,NULL,'Order placed by customer via QR menu','2026-12-24 09:56:09.021'),(23,10,1,2,1,NULL,'2026-12-24 09:56:36.006'),(24,10,2,3,1,NULL,'2026-12-24 09:56:36.748'),(25,10,3,4,1,NULL,'2026-12-24 09:56:37.334'),(26,10,4,5,1,NULL,'2026-12-24 09:56:37.940'),(27,9,1,2,1,NULL,'2026-12-24 09:56:38.683'),(28,9,2,3,1,NULL,'2026-12-24 09:56:39.356'),(29,9,3,4,1,NULL,'2026-12-24 09:56:39.950'),(30,9,4,5,1,NULL,'2026-12-24 09:56:40.565'),(31,8,1,2,1,NULL,'2026-12-24 09:56:41.349'),(32,8,2,3,1,NULL,'2026-12-24 09:56:42.909'),(33,8,3,4,1,NULL,'2026-12-24 09:56:43.621'),(34,8,4,5,1,NULL,'2026-12-24 09:56:44.311'),(35,7,1,2,1,NULL,'2026-12-24 09:56:45.014'),(36,7,2,3,1,NULL,'2026-12-24 09:56:45.716'),(37,7,3,4,1,NULL,'2026-12-24 09:56:46.258'),(38,7,4,5,1,NULL,'2026-12-24 09:56:46.943'),(39,6,1,2,1,NULL,'2026-12-24 09:56:47.595'),(40,6,2,3,1,NULL,'2026-12-24 09:56:49.126'),(41,6,3,4,1,NULL,'2026-12-24 09:56:50.396'),(42,6,4,5,1,NULL,'2026-12-24 09:56:51.276'),(43,5,1,2,1,NULL,'2026-12-24 09:56:57.078'),(44,5,2,3,1,NULL,'2026-12-24 09:57:35.011'),(45,5,3,4,1,NULL,'2026-12-24 09:57:38.878'),(46,5,4,5,1,NULL,'2026-12-24 09:58:16.780'),(47,4,1,2,1,NULL,'2026-12-24 09:58:17.423'),(48,4,2,6,1,'Cancelled by admin','2026-12-24 09:58:20.766'),(49,11,NULL,1,NULL,'Order placed by customer via QR menu','2026-12-24 10:00:02.226'),(50,11,1,6,1,'Cancelled by admin','2026-12-24 10:15:09.276'),(51,12,NULL,1,NULL,'Order placed by customer via QR menu','2026-12-24 10:15:40.345'),(52,12,1,2,1,NULL,'2026-12-24 10:16:27.431'),(53,12,2,3,1,NULL,'2026-12-24 10:16:28.363'),(54,12,3,4,1,NULL,'2026-12-24 10:16:28.901'),(55,12,4,5,1,NULL,'2026-12-24 10:16:29.972'),(56,13,NULL,1,NULL,'Order placed by customer via QR menu','2026-12-24 10:34:58.462'),(57,14,NULL,1,NULL,'Order placed by customer via QR menu','2026-12-24 12:31:19.225'),(58,14,1,2,1,NULL,'2026-12-24 12:32:15.224'),(59,14,2,3,1,NULL,'2026-12-24 12:32:19.203'),(60,14,3,4,1,NULL,'2026-12-24 12:32:26.482'),(61,14,4,5,1,NULL,'2026-12-24 12:32:31.755');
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
) ENGINE=InnoDB AUTO_INCREMENT=73 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `refreshtokens`
--

LOCK TABLES `refreshtokens` WRITE;
/*!40000 ALTER TABLE `refreshtokens` DISABLE KEYS */;
INSERT INTO `refreshtokens` VALUES (1,1,'7ded976d3aa92cf6a589b8f3f64b0310aa59d44b903683e7664e06b8353896ffb34b23ee2b60c6dd5b41e0524abdbfaefadd4fefbacc93ae77e9938552b20ed0','2026-12-28 09:23:43.490',1,'2026-12-21 09:23:58.382','::1','2026-12-21 09:23:43.494'),(2,1,'e0904598a3a7e9a5da52f19d0f96145ce11e342ac210098b0c7560a5718f0bcb0f5045d2a0f799eeb22de4657c062f17c723c495b522f9ed3bc9148cf5a45388','2026-12-28 09:31:03.496',1,'2026-12-21 09:31:22.195','::1','2026-12-21 09:31:03.499'),(3,1,'7cc67206d23bd8cc635d718b24d507c611432ff774b128141fc0ab26bb4a1a2c8853edb83e9172f7980080431f66d52d00dcc1f29ff6138d336edb84ef30705f','2026-12-28 09:31:37.291',1,'2026-12-21 09:33:24.150','::1','2026-12-21 09:31:37.291'),(4,1,'cd90f1ee1abd4be0103aa181665bb00712a040522fe522480132bd2aa3d392a913bd5f68015bd4627db9c168f7b0d445a9a637c3b5d8ef934bc6f6a9bbc18b69','2026-12-28 09:39:39.774',1,'2026-12-21 09:47:04.088','::1','2026-12-21 09:39:39.778'),(5,1,'c2b4c5538ba97311a7511d7499eff68001ab1ec1671f45c15abda633faf71e4cb9d6116e4554f8e7023ae4e6ea72481a1f7fb758ee497b38ceaec2534e8cfb68','2026-12-28 09:52:15.187',1,'2026-12-23 10:28:38.995','::1','2026-12-21 09:52:15.191'),(6,1,'46bf66394a9a6c437f178fc1f3f29c8387a145c2128623b52cb3e0d50f3bfa4ebebfc4a52577b0186a3b2cb1de2930d5d28137551f8fe4770d57c6634af93308','2026-12-28 09:59:53.301',1,'2026-12-23 10:28:38.995','127.0.0.1','2026-12-21 09:59:53.304'),(7,1,'99748a5ebfe4f775d471a7497c2de259ded81e541c76674b107cf9f32b5d1464d701fcdd8bcebed2542ec5339290b6b789a2dbea557bfa863b6ff30bb9d9eff8','2026-12-28 10:00:34.121',1,'2026-12-23 10:28:38.995','127.0.0.1','2026-12-21 10:00:34.121'),(8,1,'ec48df3d617bb776e8d7dc6443d9c73c098b1627fae022e58ae344fe331d08a19907acaf6add9146cb1226b467e088d502053aec053026a72dbc9d94280fd994','2026-12-28 10:00:52.649',1,'2026-12-23 10:28:38.995','127.0.0.1','2026-12-21 10:00:52.649'),(9,1,'ca377a401fa899490fc25794ee55b68f4c695454a13a64ee0d677226954ad6e65d2fd986b6b9a84098d44425db64cab34bdc67bb2e76bd3e632a4b789e667c03','2026-12-28 10:38:04.184',1,'2026-12-21 10:38:11.771','127.0.0.1','2026-12-21 10:38:04.188'),(10,1,'2ced073c6d18a698d3c1a456532e245f375b54100be8a1a05b40e3e2d22d67c84756cddb0d5b817cd748610e9e5e25255451e90353d9a0448a35dc0ca5460a5b','2026-12-28 10:45:22.187',1,'2026-12-21 10:45:31.673','49.200.183.34','2026-12-21 10:45:22.189'),(11,1,'d56d56590210ed4af40187dd884937eb8a51ad3b52f0cfee6b224df520469cf573d64cf3ea1e2f7cab0b9c52b67d136a4f482883cf8e9b6b81b44572c2383d43','2026-12-28 10:47:33.046',1,'2026-12-21 10:48:22.004','2409:40c1:6425:99af:21fa:5506:64d4:499f','2026-12-21 10:47:33.046'),(12,1,'e463cc23fff0f4026303b0309025a25efd850f61bc1a99f7da9e13208142329b62b099c6bf514f6d67ce946c0ff1cf96e56e583ac7f9735fcab029dd5caf5915','2026-12-28 12:02:41.114',1,'2026-12-23 10:28:38.995','::1','2026-12-21 12:02:41.118'),(13,1,'d94922ad83cb8c8ecdea6d649c1cd89c74863d9d263ff5cad0903bfa0c0443d8cb16f30c9bc049f5c6a63e5561a231b257a204da4f636fe4c38346341429f2e1','2026-12-28 12:24:04.670',1,'2026-12-23 10:28:38.995','::1','2026-12-21 12:24:04.674'),(14,2,'0fc51086a54b4703715fb26fb13d6491b5d49d4522d38c8fbb546e2112bca70ccb95ef8b9fbb0912aa20a287970d33e88a5ae78a7d46fdd995152a5764a483ba','2026-12-28 12:38:31.585',1,'2026-12-21 12:38:57.589','::1','2026-12-21 12:38:31.590'),(15,1,'50995b3ef6d4fe97f8f350016b32c3e9764070dac1de7c5f5b1bba03dd7e2c14f91d5eb6e5310aba821bef8876801ddfc271de6c924c5cf234d8f098bc3236b8','2026-12-28 12:38:59.806',1,'2026-12-21 12:39:24.687','::1','2026-12-21 12:38:59.806'),(16,1,'b665729b87cc6bed791f84733095427139d9448cf1fd73ca3555154727d301dc1449d986fbaa8bd34d2722a70a3b0d2cb84404a11ef19b0a85146a48d8bccc62','2026-12-28 12:41:56.155',1,'2026-12-21 12:41:59.384','::1','2026-12-21 12:41:56.159'),(17,1,'7c35235822c4e3f47106c4999dfe9a4681e563660359ff343a405eb1e0eaf2615d5777707fc9ad828d9fdbd950cd7f7d0d84d1c9e2b0e613e7f9ef1816e82769','2026-12-28 13:01:49.761',1,'2026-12-21 13:05:42.620','2409:40c1:6425:99af:21fa:5506:64d4:499f','2026-12-21 13:01:49.763'),(18,1,'01661e5836288f79d90c3d6afca20ae0f332f4b093f59a1f1d7928fc46d905c316002b40c97124c8c9394fc10ff69d5bcbb9426930c3426fe7a8882780435df4','2026-12-28 13:07:34.569',1,'2026-12-21 13:08:02.578','2409:40c1:6425:99af:21fa:5506:64d4:499f','2026-12-21 13:07:34.568'),(19,1,'ecde92a10873fac3f5042d8cef8414815f80f7051920773f74e9446cfe42695be23606789f4d977216dbaa5f3e19b405c8480fac813fd87024c143e9bfcd1c43','2026-12-28 13:27:21.094',1,'2026-12-23 10:28:38.995','2409:40c1:5446:6ee:29aa:92cf:e1f2:43ca','2026-12-21 13:27:21.094'),(20,1,'d3641c58ce175d011f959a0d569f394278812d6c5f20ee650aeb66a13bad489438e72cfc9a10cd04e90e73217b79df24c29ea50aab8968c6d33ec27593fbc3c4','2026-12-28 13:30:42.657',1,'2026-12-21 13:38:50.128','2409:40c1:18:9708:3d5d:d8d4:da65:938d','2026-12-21 13:30:42.657'),(21,1,'1e37e6e9616b69ed7606785c934cb04e0ab0451ad987f2245701ff3bbd3154d811bf7eaae213de8d3a4c1d50f6bc523fa768b98e6e00951619f43a144ffbdac2','2026-12-28 16:34:22.539',1,'2026-12-23 10:28:38.995','2409:40c1:5446:6ee:29aa:92cf:e1f2:43ca','2026-12-21 16:34:22.538'),(22,1,'97671a3bf61127f12a11d3ca049b73d4d11496cd2333c6b37824ad700a934b0418c8f201624517e258f7c171dee72542b120a1b206aeadd36f5563c56b139bf1','2026-12-28 16:36:11.673',1,'2026-12-23 10:28:38.995','2405:201:2004:4815:41f1:dafa:c25c:c8b','2026-12-21 16:36:11.673'),(23,1,'0a3b694d5d09da23853ff46424678c9b8288cd4db82ac2f0f8e75c9f44f0332871ed0214b3da2a670ea53196bf711d0f32462a05e0662a4c7e0b7d1cb819607d','2026-12-28 17:11:40.102',1,'2026-12-23 10:28:38.995','2405:201:2004:4815:41f1:dafa:c25c:c8b','2026-12-21 17:11:40.102'),(24,1,'3d37f3e1fbf7023819fa7f85a2512b0cdf6ba46af69fbdf239a0f127c33a8b843ec4fd04e8dd227f8a80176a630780468b12017e34bd95f44c579c171703584b','2026-12-29 06:09:03.696',1,'2026-12-22 06:09:48.473','::1','2026-12-22 06:09:03.700'),(25,1,'1f7f44f6254d6cfb77654be559a1809442858afc58e0905dd0de20d2865d1540f557c80cf3dd639883d4bc44069b7c50c0864bfce9e80512da0118bad1953f9e','2026-12-29 06:46:37.334',1,'2026-12-22 06:47:45.289','::1','2026-12-22 06:46:37.338'),(26,1,'97f347f5b56eb41bb6bd6cd8a11160b2667569ffe177c8f872450b033c545ba21177243f5e84ece74891e993a50d7f606db7ff3444ddb36f3227bdb98d90eaee','2026-12-29 07:06:24.742',1,'2026-12-23 10:28:38.995','::1','2026-12-22 07:06:24.748'),(27,1,'f801239ae7063a205322ddd45ac337f2a087f1f1d59b48194f833c5604a5a6f83269b9fd94edceb963a1c0d7a6e1738ecf6aef2486b2d15ba83c523bdd5498a2','2026-12-29 07:13:10.886',1,'2026-12-22 07:14:20.937','::1','2026-12-22 07:13:10.891'),(28,1,'1bbb565edff1e4056811ea91acc05484e5be64ae8ca6e4e31ba93b595509e198124647a34fc64dadf2c110ada57708870a943a95f5838f8de3d4111d723b75f5','2026-12-29 07:14:23.259',1,'2026-12-22 07:15:21.349','::1','2026-12-22 07:14:23.259'),(29,1,'a5e4839f5b381f0ada389ac4ddd9983aa29883f0bbfd8f950c239dfc3fc839be9dbeb8e08054394037a8e388789ef137a2c100a42a23dac1f4f05f806891c26a','2026-12-29 10:07:29.015',1,'2026-12-22 10:07:47.895','::1','2026-12-22 10:07:29.020'),(30,1,'e5e671a11620cdcbc0c391c67e8495d01cf1703ebe68028fa678867bc6f2b78197eb810c4699a8efed9644a714a5e9adddae1a249905dc8b6972a4367d8ba2c4','2026-12-29 11:56:54.630',1,'2026-12-22 11:57:57.880','202.179.156.2','2026-12-22 11:56:54.634'),(31,1,'26fab0c3a9501fdbffa7f4b17e1454a154579e5a7fb654413d6d365bc9943580c70746551ea1b8dbf137c99334ed127d55d84b16e1268382bd215e65ee7c8c20','2026-12-29 12:00:18.348',1,'2026-12-22 12:04:13.153','::1','2026-12-22 12:00:18.351'),(32,1,'9dc0e3c5f6b4acd6f3c3e966109e16b5770555729589cbcecc2e872676fbc8885e465b632ea2284e59bd680f93995ce2f5a2c72399babd109fdc0c3dd3f0981c','2026-12-29 12:09:44.619',1,'2026-12-22 12:11:21.686','::1','2026-12-22 12:09:44.623'),(33,1,'18316d5847f2ef7ae8770a2c53138e1f397d96fd57e7891ab51fbb894849132abbdfefa58b6b4fda1dde01449603921732a96bb29dfb1c9597d9723d110d1d2a','2026-12-29 12:26:11.246',1,'2026-12-22 12:30:30.945','::1','2026-12-22 12:26:11.251'),(34,1,'b394e06fdf0e3455c1a6bd02ed1295ee990435df77b654b1aac0eaa2b8513ada3de5e584fba9dd24f6235c4f054886fdbe577cb1f8c77809694423ca3a18a175','2026-12-29 13:03:34.220',1,'2026-12-23 10:28:38.995','202.179.156.2','2026-12-22 13:03:34.222'),(35,1,'a33cc7970e36db2720915da1333fc507a219cadec38ec5c3f2d806117ae0b6d6f5adcffcad77920b77f4b54bdac2ed3eafec4756d8725ff500368a7ffe96dc03','2026-12-29 13:10:38.891',1,'2026-12-23 10:28:38.995','2409:40c1:5405:4c6a:34f5:5402:48e3:fcb0','2026-12-22 13:10:38.890'),(36,1,'d1dc22e4dc2a635dc5e104ad019ea4fedc27d6fb314323e1d98d9fd232d4e3364575f53990f46ae7fe6b8e524b2aa96d91bdc58eb354fe58116410ef9401c41f','2026-12-29 13:15:14.247',1,'2026-12-23 10:28:38.995','2409:40c1:5405:4c6a:34f5:5402:48e3:fcb0','2026-12-22 13:15:14.247'),(37,1,'35394f4b32b5d70d4ed5d0705a62007ddd73baea43138d1a8949bb2fd5064b24a4b29313be35ce42ab6d6e9259a8e5c3138ec3fbce4d15a22db88eb82b66d83f','2026-12-29 13:47:51.353',1,'2026-12-22 13:50:14.252','2409:40c1:5405:4c6a:34f5:5402:48e3:fcb0','2026-12-22 13:47:51.353'),(38,1,'7dfee4f39202050fc4e7f7cabbd72b7ad75a0d6ec569a7a25921a74aa721a6d5104def61720c0937a7220d74d53559ab865a6c6e116216faec7560742987ebd4','2026-12-29 15:53:50.689',1,'2026-12-22 15:54:22.284','2409:40c1:5492:5f42:4c43:adaa:7027:d3be','2026-12-22 15:53:50.689'),(39,1,'3f754631e4b7cb5455fe79cb33b0ccd4e184233ce8949010489fbbe2434361c87431df12a747e58f4a56bd58ef0af4bb45b1f230b6ca284068964846bea7c6ca','2026-12-30 05:22:47.069',1,'2026-12-23 10:28:38.995','::1','2026-12-23 05:22:47.073'),(40,1,'3f4be92915e7b3bb2bfa84e7a04be6e9735da9c97a91b95028f262fe39a000ce1644586d9495e8ef2833b4513948b18608b4d24a25ea50c22f027420dd77dd13','2026-12-30 05:26:37.654',1,'2026-12-23 05:31:55.257','::1','2026-12-23 05:26:37.658'),(41,1,'e3bcbdbb91e7ce5100957c0b9f123ce21383ce55a811d976ba6ccd66eb218e87b123e1f37fea52b7809e86dba171b30213b2ba34d92e28219dbfac0245120bd9','2026-12-30 05:57:45.543',1,'2026-12-23 06:03:13.517','::1','2026-12-23 05:57:45.547'),(42,1,'3a84ec01eb97c77f7a872265058dfc6e70a5524bb00fe44bd13446209d826dcaf85cb7309ad195ce140da256757e4e20eab172eb9ab698123eefe6392ef415f3','2026-12-30 06:03:36.451',1,'2026-12-23 06:04:47.255','::1','2026-12-23 06:03:36.451'),(43,1,'6da6a155f5ae4f242fa7d4fcf437d0bc5ef1680b61b0ef4a1302fb60354595976659c70bf80090a9c495f8c6be41381dc0b880536d09285ddd706872c93c3a7c','2026-12-30 06:28:28.188',1,'2026-12-23 06:29:39.747','::1','2026-12-23 06:28:28.192'),(44,1,'63ed028693efe6d1302144b879343ed19dae0d145328f81287bcc6e3769502e22ef5bc012ef62e3b1261bb5c844f697dc6ceed95e59991e40cf1c4d82587de16','2026-12-30 06:29:55.667',1,'2026-12-23 10:28:38.995','::1','2026-12-23 06:29:55.667'),(45,1,'4f9c60903c4d367018135a2f39ff74057f8aed7b73fcd817d533f05fcb98c7ab61a9412eb7b78d866f6d32dd69f4f48b69c5fad942ce4406051c0740c4a33530','2026-12-30 06:38:11.376',1,'2026-12-23 10:28:38.995','::1','2026-12-23 06:38:11.380'),(46,1,'55de4692f149b153cce53892d7ab89f101ab45a9786f4ffcd1d01a849ba6737041621f1cf2ed4d20c7bb8785bf439365f25848b2eb501324ba6682d738b03ca0','2026-12-30 06:45:09.595',1,'2026-12-23 06:48:54.041','::1','2026-12-23 06:45:09.599'),(47,1,'d38cabb4affe9dcc9970efe64863a15ed35cb53bdd337cff0232561ae03c6ee606bc8b00faadf3bcceb41e238dcc8599237ccae3e8df418bdd2c00b1eac9fb14','2026-12-30 06:58:14.590',1,'2026-12-23 06:58:44.969','::1','2026-12-23 06:58:14.594'),(48,1,'93e70287f43874accc9c1a52bf9175d06f81ff567478da663f10360f51f28ad94ae507d6edb0bf9f8ed2bfaf3254735764d18fce28d07bd6b120c08fec02e7f0','2026-12-30 06:58:55.775',1,'2026-12-23 06:59:17.019','::1','2026-12-23 06:58:55.775'),(49,1,'af7492bdfa72fdf5992c3afc9327fd30746f8eb27bf2ead408f4c07f57120c809d9ac75bd9a0654780a83a8b0e74b267ad834c9c739a84981154445466967016','2026-12-30 07:19:03.938',1,'2026-12-23 07:19:29.027','::1','2026-12-23 07:19:03.943'),(50,1,'f20dad07b20a6e54db1c9c9a0e3050ee58dcf0cea339c3f451c25a63abe532125802227474dc9884ff808c525efd896a58f5078a8c05ad5f8c5af443d17d9b6f','2026-12-30 07:23:51.618',1,'2026-12-23 10:28:38.995','10.43.34.141','2026-12-23 07:23:51.621'),(51,1,'aef5fd9324be1d2deb03e5e0320ee66304f6b4ff1f1cb5cdceee781a871b28461dacfc94e4cb3a2507fdfd12a0818dd2f74fd5867440d4fec641e52c1f4b3371','2026-12-30 07:27:55.824',1,'2026-12-23 07:28:40.149','::1','2026-12-23 07:27:55.824'),(52,1,'76d8d3a28f7ecf03821bbe4e7da42cb0141613f57643dd803d44591a1305040aceec0dcd14bff5488d3a0e2efe6860d69b5620e4584a30d7d2610c3404515706','2026-12-30 09:27:35.314',1,'2026-12-23 10:28:38.995','::1','2026-12-23 09:27:35.318'),(53,1,'1d92e9273f036ad7b0cbe07cf7b06fd65baf71281fa704f731bef3bc2843772a1ae0295bf5fdd4ad0247662d2bcc32a9412f37bc6533f94a458a44870de66eb3','2026-12-30 09:39:03.492',1,'2026-12-23 10:28:38.995','10.43.34.141','2026-12-23 09:39:03.497'),(54,1,'b29f5e7f56c983ad959732ba330134a722e6304d2879db106763973a5e9c03d20f50da588ae41517ea982fc2685efb813507d625e51b418f02417ef09a97351d','2026-12-30 10:25:11.480',1,'2026-12-23 10:28:42.523','::1','2026-12-23 10:25:11.485'),(55,1,'6e2f92171540add39ae28a9f31289a36835d6e044952041f5e503faca1bf58c20723c48408e5b0ece9fdc7b6f873429695778abc901eeddf119a38b63adac534','2026-12-30 10:28:57.573',1,'2026-12-23 10:28:59.232','::1','2026-12-23 10:28:57.573'),(56,1,'bef2b70b3437061ee0085fecd1f92d031c2bee69cbc18328f98e9d187317bac0c6e681cb63ebcb5181f625338a2a982eb2bb833784796b6805a53cb74825b8bc','2026-12-30 11:11:24.028',1,'2026-12-23 11:11:26.672','::1','2026-12-23 11:11:24.033'),(57,1,'bc6b427c019253cb503579db49463cee349ac6338322b900f8e988f2b36089f0bc66584f2b25a00cce485f09eeda4778b8e937584fb32a1e6e1e53df44b55df9','2026-12-30 11:11:42.267',1,'2026-12-23 11:11:43.659','::1','2026-12-23 11:11:42.267'),(58,1,'696ea8cbbde3878ab228be4b61a62de6378d65ad612d61242c5c08930818dc8eafa2040933aa59f2474fec279d58bae5bd9b93994129db68541fffffee629eea','2026-12-30 11:12:56.190',1,'2026-12-23 11:12:57.355','::1','2026-12-23 11:12:56.194'),(59,1,'798bce7ff1ce075d6d6d82f2e591390b5ed846026e41583327b237a05c954a96c70ef9c5a51f542efaa13a89479fe1dbf046999ed1c7213841378520b91581c3','2026-12-30 11:13:01.340',1,'2026-12-23 11:13:05.118','::1','2026-12-23 11:13:01.341'),(60,1,'a6c5015f349b747b70444f14319d716e9d74d4895c69bb9860967a44cd72ede3cb5af85780acf86a844e3629e0145a8699fc60477172d3cc62c5e37c75f47ee1','2026-12-30 12:06:06.184',1,'2026-12-23 12:06:11.724','::1','2026-12-23 12:06:06.188'),(61,1,'e5035aaf8d098df049d4e22c3adfc183d8093fa0e9cb06e78537c1eceabae24f20b771e387f991f6145d099036a58c971f0cb66c8c62dfaffbe981206ad8928b','2026-12-30 12:12:30.179',1,'2026-12-23 12:18:22.777','::1','2026-12-23 12:12:30.182'),(62,1,'7609be1177217be640d454e0b2bbb5743cbe3ebf0eb5fca0af5122ba8fffa2ff7bc3bc5e541d3b60d188f70298ce73282549a26ba5322b4f020a91a971a0a7d5','2026-12-30 12:22:44.306',0,NULL,'::1','2026-12-23 12:22:44.311'),(63,1,'874a6ed431d9053eeb22f1daa0cfdb12b1238422143eec0e85dbc71c6ef858d605beb26138b74b3d79a72fc87a5565e104d84a3ce7dbc40eb80aa5b945ead44b','2026-12-30 12:26:47.331',1,'2026-12-23 12:33:57.401','::1','2026-12-23 12:26:47.335'),(64,1,'732469ad5f35aafc155455b84a0e078401867a6abbc9d18610ceb7c8128fe046f60556c0662cd2d562e910bc121d915ce1e1e4c056a95345035ca945a3824229','2026-12-30 12:35:47.716',1,'2026-12-23 12:36:52.882','::1','2026-12-23 12:35:47.720'),(65,1,'1e4be880aa3c10ae7ff25db1b41dba734d48a5f0f2ef31914c8001193b219f1b8539b56afa0de5a4c4569ded7d1684a2728ce716b87c53f2782398b6484ce1ce','2026-12-31 09:47:18.304',1,'2026-12-24 09:47:25.651','::1','2026-12-24 09:47:18.311'),(66,1,'268cb29e5dc5f19777363313a2943b80df465b37b3cb57fd851940d7668c7ddddc494fc77778679bb132e1de398901c1e9346cf80a8fe422e2816a918048c9a5','2026-12-31 09:55:32.004',1,'2026-12-24 10:01:29.403','::1','2026-12-24 09:55:32.008'),(67,1,'46c87ca71a8b1447281addc835bdf16f3b3eab2b3b179ef81c39a3af1253e71ffd7bcfd50012975fc8ddf997f0a3433a3f25a739cc638ec04c5800382dcb5723','2026-12-31 10:14:27.073',1,'2026-12-24 10:16:59.464','::1','2026-12-24 10:14:27.078'),(68,1,'ca3857901590c92e17acfad4be26a16da9acf7f85fb6bf9c3ba9c4bc3f8b2c36e494c452144ff418ad4868ca49ad6623a0f18297c5b79b2a866276ad2af1c40b','2026-12-31 10:34:29.472',1,'2026-12-24 10:49:46.755','::1','2026-12-24 10:34:29.476'),(69,1,'e2cc7494e9778de6b91d7739294b47818c48efe3862eff00f2178b83fe5f4a80b9404dbc5b3351086d71a81b3e105e189dc43dd219927ee0e556ceee75ea0901','2026-12-31 11:12:32.429',0,NULL,'::1','2026-12-24 11:12:32.433'),(70,1,'c4b02fdf09fabf68fdb0c6e1128065fa803343e322fd5a28662f86cf7ee68d63f48e2af9ff9d94a0d7b100b09378ebb9b5e189c1ae926a8c412e041c8e7c57ea','2026-12-31 12:23:42.324',0,NULL,'::1','2026-12-24 12:23:42.332'),(71,1,'71390d325ef67805f8fd160d4fe646f75316217f7f44a1a981957178540c9de0ca9d3edd94dd6806bfaaf1ce2ec23686cbc41c1cb6740bbdd0db07fa4aa80439','2026-12-31 12:27:03.202',1,'2026-12-24 12:35:17.647','::1','2026-12-24 12:27:03.206'),(72,1,'00d907007f701b074614f6cc5627326f8e0d435c1d90e154a5783873b6377ba6afe91c6937822d5dd4ed5ad37cc7136b8c3868d993072652abb938aa965b5817','2026-12-31 12:35:41.058',1,'2026-12-24 12:36:52.640','::1','2026-12-24 12:35:41.058');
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
  `EnableCustomerReceiptPrint` tinyint(1) NOT NULL DEFAULT '1',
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
INSERT INTO `restaurants` VALUES (1,'The Messy Door Cafe','Freshly Crafted • Served at Your Table','/assets/images/restaurant-logo.svg',NULL,'Gandhinagar','Gujarat','382420',NULL,NULL,NULL,5.00,'₹','INR',3,0,1,1,'2026-12-21 09:17:51.552','2026-12-24 10:35:04.649');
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
INSERT INTO `restaurantsettings` VALUES (1,1,'LiveOrderPollIntervalSeconds','5','Polling interval in seconds for live order refresh','2026-12-21 09:17:51.560'),(2,1,'SoundAlertEnabled','false','Sound alert disabled','2026-12-21 09:17:51.560'),(3,1,'OrderPrefix','ORD','Prefix used when generating customer order numbers','2026-12-21 09:17:51.560'),(4,1,'AllowNewOrders','true','Master toggle to accept new QR orders','2026-12-21 09:17:51.560'),(5,1,'EstimatedPrepMinutes','20','Average order preparation time shown to customers','2026-12-21 09:17:51.560'),(6,1,'RequireCustomerOtp','false','Direct customer ordering without SMS OTP','2026-12-21 09:17:51.560');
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
  `ActiveTableNumber` varchar(20) GENERATED ALWAYS AS (if((`IsDeleted` = 0),`TableNumber`,NULL)) STORED,
  PRIMARY KEY (`TableId`),
  UNIQUE KEY `UQ_RestaurantTables_Rest_Num` (`RestaurantId`,`ActiveTableNumber`),
  KEY `IX_RestaurantTables_Active` (`RestaurantId`,`IsActive`,`IsDeleted`),
  CONSTRAINT `FK_RestaurantTables_Restaurants` FOREIGN KEY (`RestaurantId`) REFERENCES `restaurants` (`RestaurantId`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `CHK_RestaurantTables_Capacity` CHECK (((`Capacity` >= 1) and (`Capacity` <= 100)))
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `restauranttables`
--

LOCK TABLES `restauranttables` WRITE;
/*!40000 ALTER TABLE `restauranttables` DISABLE KEYS */;
INSERT INTO `restauranttables` (`TableId`, `RestaurantId`, `TableNumber`, `TableLabel`, `Capacity`, `FloorZone`, `IsActive`, `IsDeleted`, `CreatedAt`, `UpdatedAt`) VALUES (1,1,'T01','Window Table 1',2,'Ground Floor',0,1,'2026-12-21 09:34:41.697','2026-12-23 05:23:11.721'),(2,1,'T02','Center Table 2',4,'Ground Floor',0,1,'2026-12-21 09:34:41.697','2026-12-23 05:23:13.118'),(3,1,'T03','Family Booth 3',6,'Ground Floor',0,1,'2026-12-21 09:34:41.697','2026-12-22 13:49:35.008'),(4,1,'T04','Garden Patio 4',4,'Outdoor',0,1,'2026-12-21 09:34:41.697','2026-12-23 05:23:14.522'),(5,1,'T05','Lounge Table 5',4,'First Floor',0,1,'2026-12-21 09:34:41.697','2026-12-22 13:49:27.440'),(6,1,'T06','Private Corner 6',8,'First Floor',0,1,'2026-12-21 09:34:41.697','2026-12-22 13:49:30.366'),(9,1,'T01','Windows Side',6,'1st floor',1,0,'2026-12-23 05:26:55.201','2026-12-23 05:26:55.201');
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
INSERT INTO `roles` VALUES (1,'SuperAdmin','Full system administration including settings and user control',1,'2026-12-21 09:17:51.550'),(2,'Admin','Order management, menu, tables, QR codes and business reports',1,'2026-12-21 09:17:51.550');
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
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `tableqrcodes`
--

LOCK TABLES `tableqrcodes` WRITE;
/*!40000 ALTER TABLE `tableqrcodes` DISABLE KEYS */;
INSERT INTO `tableqrcodes` VALUES (1,2,1,1,'2068629d5787910fd6c3ae0173f30b1218ac30d41f0a2b5944caa49548f6b698c0ad8736a974651f59a2dc7b998dd9b07dd032bec33b194612f534dc6ba3f847','L7FKRBiaqAT1ZEIXm9-mMg','v1.u43TYTKotFj+Y2Pd.7h/QyZKCrWAg86gHsh+7DQ==.8Io8aiQopclKXA4wIODTDtgJ5x0Vy/4Ps1jdlZXBHXgjacKFA7sG/2fFuKXVkm4o160MXT5tHSsdiSSipvVUqEAv1E+w6OshHGX6oHaZsiUb3g==',0,'2026-12-21 09:39:52.509','2026-12-22 13:15:28.124',1),(2,1,1,1,'67c0e377540b61fd8769e981e8bc5a677551f412a27ff4373cd1886dff287f8734e645275afd1a5cd11b1d935ac6452e17157414666d12e7c83dbf5d46902682','LBTKO281EgEETIKgzYmdEQ','v1.hykkwMA1MLgoHFYr.3dVBmGGqO7Oc6o43kB38oQ==.6Zajpvxzl0BtGF+DW0TM9E/RfZ/Fr2Gusb98mjpjuKxgLVbXhuOLfkdhFy9TrscUQvmC7WBGnHtimx9oT7GsMK5A0TFgjbXghCRu10LMgIyWpw==',0,'2026-12-21 09:59:59.876','2026-12-21 10:00:34.369',1),(3,1,1,2,'a58285c7245a704e6a137d00699a2d3d352c8a85fb0fe2b8235a48aa034e728a8e298dae84d6bb87e6b7eb2d8c8683ebad9e005af473e64cccc6df01f400c417','SmNxTFnsKWHWLRcp7O2Jcw','v1.H7mKOqnQYrJRlH81.E9rmmzpdZIOK1qRpisStJg==.n9THmssBnx2XxThgdyGdcyfSttIP0Qg/3OYd5dmHx6zXmYaHAQhvcsAF/Q77RizpR7VfVJrQtHkmWQEGuxfvQhUwBi+MWvJ1KYLCAzcJalrNyQ==',0,'2026-12-21 10:00:34.369','2026-12-21 13:03:26.423',1),(4,1,1,3,'48a615565c27e832fb4d1c8767f9620e8051dc3d4c8920cdea041735534ff69685f80d39c19bb007de421e4cf93ff15c281a9679c3542162bcf153d07a9fa70a','A3BcrPStgKJ9912-SJe0uA','v1.UTEzFS8RD2+pEzSX.o/lZpLqVxHgcrdNy/oP8Ag==.KdP5ZFdT811t25oBpW/vTs3jmbQJOMFpUQQx6LY0rhTdUJTX8rLouBHqc20c2eFEmk7U5DTxz6rU23iaFPy1+cK2sOHTCNGP0km5VuiTFp8cWw==',0,'2026-12-21 13:03:26.466','2026-12-22 13:15:24.046',1),(5,1,1,4,'8782f33f4b765f76c800089a4a0f5f63bbdebfdaf3834a7f401fd297dee8204d375f51649f0521a47924edcb7b954cbf0cf62853dfbdabc62a12a1f6d629ec8e','3kb822lVD7WjSDMgskTCtw','v1.cjbqmnivcTxFduR8.76KB9frf4urOkF4YDCHw0A==.14pQ+EqbAy90CB6ukIwdvq8PmCq+U07O3uewwNN7dVtx6KdEz95HAEQfh7lZ+m5TbR8poQP6bzBu4YCjgJDd7e66/fo1tUDzQ4AMbWolTEzPQQ==',0,'2026-12-22 13:15:24.046','2026-12-23 05:23:11.724',1),(6,2,1,2,'4be8c838c57296b0e7fa350c09e5186512bcf66ea89cac79fc3db01d6804add5950a122b4572a5c524d32d204cfe3eae78de46ee5c5682e2639dee08c775b6d5','l4jRTkWJ0lpYMMo902fo5g','v1.9Dl6vktjtfJ88Q5U.EUEowbD+SKBTncxmFjT6NA==.DUpv96WIEgPzFk8gmcDuWGBuPebWCIt+EwcRIIE+h+HRTS4geghWuK70rFi4cvDNEaQbnCFpxti9igURat8u6iCC5Qm0t+8gw8j4pHcXz6yNJw==',0,'2026-12-22 13:15:28.166','2026-12-23 05:23:13.120',1),(7,4,1,1,'7ca3b9dff204aeb9284d70e6c16024c6111e9c2627c2b34bb457667480a152e06a154cc25b968ff6c8de67b1b59727ea12d471f2934adba22ff5b17d58ef52d7','LfDnNEBnaReATQnDWBpIMQ','v1.VLA3kQsqYsZY/hZS.kYbejxXswCgv+U4fFvGsDw==.DUsbtOM+5k9/BHCk8rqM6K5eJpn+DK8E368u7RE36qfnJIg5JPGvv2aDTVB2YhlPSIEqC28v+UyvIyPA25nfjrdHKTzQ8qs4fZ1iucYM72Il0w==',0,'2026-12-22 13:49:21.123','2026-12-23 05:23:14.523',1),(8,9,1,1,'1b041b98bac67c12a4c7516d52907ce06c5585dc5dea95fe3253648f5c62179a7f09cf50ddb8f6ed0ff978d71d1f23e6070ca6b5c09724e8a24a9dd4419cbd9c','9t1eK0o3J9jC0vlmIrtyrA','v1.80c3K/3QMRuhkMwe.Vb0RdOoYCEHK2CB7BP5iag==.jEKNRJ+s3GADfyHpyGpBnY1R8GMq8IGHV6kCY5rAr4Z5xsyQ5NKfXC1QLYBlqdrnaKI+7Vk19BqbUcBtk3edxF3iNm9pvQBJVEqarlU2CiEMaQ==',0,'2026-12-23 05:26:55.221','2026-12-23 06:28:35.569',1),(9,9,1,2,'7ebbf095e1701113cba8ced21f8d9ede15319b7aa7b05c9e1deeecc6f6174297c77e107b1b650d7c803fa9df266157a445fc766748620b9241b961e080a4fe52','ymkEdMIbeffYvfBRwF5wGQ','v1.Z1xpqoD2NKlEaeg9.0A/iNZnYQWyyjV0IYMfXCw==.x62L4HlgbJcFCmGWr8y1Ezj0NoJ/zPy7BvyCMp1k1uAc9MYKXo4CSSaHwfEInOI4JJwyuiFUBvIr3KyslY+53+N40XLW8cD0jUgWycbAXQ/54Q==',0,'2026-12-23 06:28:35.570','2026-12-23 06:59:01.137',1),(10,9,1,3,'abb41438b46cde905531b434aa4ed73240e53bf20ac2ef1227b837d4c8d3228bb052c3cfd39edb9c47543d99575ee782b1e48fb2eb5a7e785bbd07e9180c6258','7MbJX-DIz-LgHSy8J6z-fA','v1.Z6sFGdgSJqgU5PCT.pfd2Xwk2cxK/bgdrYAL73A==.5d0PyagLhQe8XDnfjB6nUXBOWGG0JMz4Q6Djg0b7JGy2XmsFcok2DPpquwnz91goiZM7AEE7KQdKI0v++KgucjBE2461n9aaVKNAVS8f1KVWrQ==',0,'2026-12-23 06:59:01.137','2026-12-23 09:27:41.224',1),(11,9,1,4,'d2d469bbd9494e58ceea16705989b8f0fda4f88006bc134f939b02f15394d1a32e40ffb073f2fbf89bf91537e966235bff32c3562406e224d1318ef46225b6d1','nwDijqT_Iw3bdGZbFbo8jg','v1./19tXA0AHk8hsK4L.M0XDUnpY7zcNEPkZrLcuww==.Umm04rzY2UwF9PCpJ+z0YVF08Wtr8jYx73arp769lA14cVShhBAgPbVuUcYK39oBB+z0IJ4PPZau2mOqrljv3xt+5GC8LdjDPdD2caR87eQQ/Q==',0,'2026-12-23 09:27:41.225','2026-12-23 12:15:43.381',1),(12,9,1,5,'4ea0a99b3f8553876d5243a498eac3097eba679ba25410760c9bec030fb04228eea57965624654a0d1ccfb312c3c9cde55f93030772ceb5ef7b8b3aef1d84e4d','BEQzK3htaCy8zA1g-zFw-Q','v1.dIplL6xLTI3rqWLY.6DquiVRPMk7zuyE+Z0sOLA==.AhbUq2mclqXKmz9DTdJlghqn1yG9j8ko+1qXxsw8iGhZvjfJgf02tkERTqeioyIAc/+YgqSQ+5neWZZ+h0cbAvzro2KzvPnwrrWmpMmruIvjSQ==',0,'2026-12-23 12:15:43.381','2026-12-24 09:55:42.266',1),(13,9,1,6,'2681df84d1ba9f087ba95efbcf46b2f3c488f6a0bba124197dcee38fc78ecec829ff4845fcaad080a582f328bb14e62f706b34b10e2aa87ee05ef5a769612df7','NDE4G-eaoqlI_fIWifnEGA','v1.Rf0hIpnjcJftuK6s.4plSYn41+5UFyP0WE5ebCw==.cd4mTh8/MDt7rX0EaWddy3uMdjaySHtS6PyqubZY7+tW8s4h2/tDWyP0bo7aDRZURaczDNBeinIINL7Dn3fNvnIots27lqK+m1+LuLKbcWUyug==',0,'2026-12-24 09:55:42.266','2026-12-24 10:15:14.909',1),(14,9,1,7,'733b7d1711fbd832fb1c6de130f758017121a735c185f49b2d8ad936174658e4ca70dbc76ef03a453f862faf7a2a70a5f5f220eb0caffeb8c28b6eef8a2ebc5c','O4KoqPb0b1lMCBxwWQpH1w','v1.6VQWIgj7MPTjDGn3.a9nKQlSs5AdRqNSGi4GmwQ==.piaFEEKckQS7q5la35C1XNN6dDYW1kFbFZhwZqW6ff5otYvi/CBcPL1+pMYSZQtBNJ6D+8vl9QGQuVM9zdiK+lPwIlMvjIX0mQ95ckv6bh+Wmg==',0,'2026-12-24 10:15:14.909','2026-12-24 10:34:44.896',1),(15,9,1,8,'ffeab8f7df79d4ccd47f4210ffca9aff26da67addbf38d73c22cb17cc8b5221891e53353792ef29513611e98b8c0d97ac074e94a5d451f2d2a11150aa2f187c0','2enatnTdWlM3rHCpyT5_Ew','v1./U8x5j2s27p2qyHg.izG1SmmicErfACewtStnyA==.N+ZIZNzP0j5EyU1b5QT0In32S5K1+gY2qEug4pBG54WGDqBMQHIVGqQf6D0BvrJiS5fGWK9H3iiK+oXgvbPgfmE2rzLrkf4YOSJWTR8hZy5SDw==',1,'2026-12-24 10:34:44.896',NULL,1);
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
INSERT INTO `userroles` VALUES (1,1,'2026-12-21 09:17:51.555',1,NULL),(2,2,'2026-12-21 12:26:45.161',1,NULL);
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
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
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

    -- Hourly Orders (IST)
    SELECT HOUR(DATE_ADD(o.OrderedAt, INTERVAL 330 MINUTE)) AS HourOfDay,
           COUNT(*) AS OrderCount,
           COALESCE(SUM(CASE WHEN o.Status <> 6 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS Revenue
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc
    GROUP BY HOUR(DATE_ADD(o.OrderedAt, INTERVAL 330 MINUTE))
    ORDER BY HourOfDay;

    -- Daily Revenue Trend (IST)
    SELECT DATE(DATE_ADD(o.OrderedAt, INTERVAL 330 MINUTE)) AS OrderDate,
           COUNT(*) AS OrderCount,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue,
           COALESCE(SUM(CASE WHEN o.Status = 6 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CancelledAmount
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= DATE_SUB(p_TodayStartUtc, INTERVAL 6 DAY)
    GROUP BY DATE(DATE_ADD(o.OrderedAt, INTERVAL 330 MINUTE))
    ORDER BY OrderDate;

    -- Order Status Distribution (Today)
    SELECT o.Status, COUNT(*) AS StatusCount
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc
    GROUP BY o.Status
    ORDER BY o.Status;

    -- Top-Selling Dishes (Today)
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

    -- Monthly Revenue (IST)
    SELECT DATE_FORMAT(DATE_ADD(o.OrderedAt, INTERVAL 330 MINUTE), '%Y-%m') AS YearMonthLabel,
           COUNT(*) AS OrderCount,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= DATE_SUB(p_TodayStartUtc, INTERVAL 11 MONTH)
    GROUP BY DATE_FORMAT(DATE_ADD(o.OrderedAt, INTERVAL 330 MINUTE), '%Y-%m')
    ORDER BY YearMonthLabel;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_ErrorLog_GetById` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_ErrorLog_GetById`(
    IN p_ErrorLogId BIGINT
)
BEGIN
    SELECT e.ErrorLogId, e.CorrelationId, e.SourceApp, e.Environment, e.Severity, e.ErrorCode,
           e.RestaurantId, e.AdminUserId, e.Username,
           e.HttpMethod, e.RequestPath, e.QueryString, e.StatusCode,
           e.ControllerName, e.ActionName,
           e.ExceptionType, e.Message, e.InnerExceptionType, e.InnerExceptionMessage,
           e.StackTrace, e.RequestBody, e.HeadersJson,
           e.IpAddress, e.UserAgent, e.MachineName, e.AdditionalDataJson, e.CreatedAt
    FROM `ErrorLogs` e
    WHERE e.ErrorLogId = p_ErrorLogId
    LIMIT 1;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_ErrorLog_GetPaged` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_ErrorLog_GetPaged`(
    IN p_RestaurantId INT,
    IN p_SourceApp VARCHAR(30),
    IN p_Severity VARCHAR(20),
    IN p_SearchTerm VARCHAR(100),
    IN p_FromDate DATE,
    IN p_ToDate DATE,
    IN p_PageNumber INT,
    IN p_PageSize INT
)
BEGIN
    DECLARE v_Offset INT;
    DECLARE v_SafePageSize INT;
    SET v_SafePageSize = LEAST(GREATEST(COALESCE(p_PageSize, 25), 1), 200);
    SET v_Offset = (GREATEST(COALESCE(p_PageNumber, 1), 1) - 1) * v_SafePageSize;

    -- RS1: Total count
    SELECT COUNT(*) AS TotalCount
    FROM `ErrorLogs` e
    WHERE (p_RestaurantId IS NULL OR e.RestaurantId = p_RestaurantId OR e.RestaurantId IS NULL)
      AND (p_SourceApp IS NULL OR p_SourceApp = '' OR e.SourceApp = p_SourceApp)
      AND (p_Severity IS NULL OR p_Severity = '' OR e.Severity = p_Severity)
      AND (p_FromDate IS NULL OR DATE(e.CreatedAt) >= p_FromDate)
      AND (p_ToDate IS NULL OR DATE(e.CreatedAt) <= p_ToDate)
      AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
           OR COALESCE(e.CorrelationId, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR e.ExceptionType LIKE CONCAT('%', p_SearchTerm, '%')
           OR e.Message LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(e.RequestPath, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(e.Username, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(e.ErrorCode, '') LIKE CONCAT('%', p_SearchTerm, '%'));

    -- RS2: Paged summary rows
    SELECT e.ErrorLogId, e.CorrelationId, e.SourceApp, e.Environment, e.Severity, e.ErrorCode,
           e.RestaurantId, e.AdminUserId, e.Username,
           e.HttpMethod, e.RequestPath, e.QueryString, e.StatusCode,
           e.ControllerName, e.ActionName,
           e.ExceptionType, e.Message, e.InnerExceptionType, e.InnerExceptionMessage,
           e.IpAddress, e.UserAgent, e.MachineName, e.CreatedAt
    FROM `ErrorLogs` e
    WHERE (p_RestaurantId IS NULL OR e.RestaurantId = p_RestaurantId OR e.RestaurantId IS NULL)
      AND (p_SourceApp IS NULL OR p_SourceApp = '' OR e.SourceApp = p_SourceApp)
      AND (p_Severity IS NULL OR p_Severity = '' OR e.Severity = p_Severity)
      AND (p_FromDate IS NULL OR DATE(e.CreatedAt) >= p_FromDate)
      AND (p_ToDate IS NULL OR DATE(e.CreatedAt) <= p_ToDate)
      AND (p_SearchTerm IS NULL OR p_SearchTerm = ''
           OR COALESCE(e.CorrelationId, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR e.ExceptionType LIKE CONCAT('%', p_SearchTerm, '%')
           OR e.Message LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(e.RequestPath, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(e.Username, '') LIKE CONCAT('%', p_SearchTerm, '%')
           OR COALESCE(e.ErrorCode, '') LIKE CONCAT('%', p_SearchTerm, '%'))
    ORDER BY e.CreatedAt DESC, e.ErrorLogId DESC
    LIMIT v_SafePageSize OFFSET v_Offset;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_ErrorLog_Insert` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_ErrorLog_Insert`(
    IN p_CorrelationId VARCHAR(64),
    IN p_SourceApp VARCHAR(30),
    IN p_Environment VARCHAR(30),
    IN p_Severity VARCHAR(20),
    IN p_ErrorCode VARCHAR(50),
    IN p_RestaurantId INT,
    IN p_AdminUserId INT,
    IN p_Username VARCHAR(100),
    IN p_HttpMethod VARCHAR(10),
    IN p_RequestPath VARCHAR(500),
    IN p_QueryString VARCHAR(500),
    IN p_StatusCode INT,
    IN p_ControllerName VARCHAR(100),
    IN p_ActionName VARCHAR(100),
    IN p_ExceptionType VARCHAR(250),
    IN p_Message VARCHAR(2000),
    IN p_InnerExceptionType VARCHAR(250),
    IN p_InnerExceptionMessage VARCHAR(2000),
    IN p_StackTrace LONGTEXT,
    IN p_RequestBody TEXT,
    IN p_HeadersJson TEXT,
    IN p_IpAddress VARCHAR(64),
    IN p_UserAgent VARCHAR(500),
    IN p_MachineName VARCHAR(100),
    IN p_AdditionalDataJson JSON,
    OUT p_NewErrorLogId BIGINT
)
BEGIN
    INSERT INTO `ErrorLogs` (
        `CorrelationId`, `SourceApp`, `Environment`, `Severity`, `ErrorCode`,
        `RestaurantId`, `AdminUserId`, `Username`,
        `HttpMethod`, `RequestPath`, `QueryString`, `StatusCode`,
        `ControllerName`, `ActionName`,
        `ExceptionType`, `Message`, `InnerExceptionType`, `InnerExceptionMessage`,
        `StackTrace`, `RequestBody`, `HeadersJson`,
        `IpAddress`, `UserAgent`, `MachineName`, `AdditionalDataJson`,
        `CreatedAt`
    )
    VALUES (
        LEFT(NULLIF(p_CorrelationId, ''), 64),
        LEFT(COALESCE(NULLIF(p_SourceApp, ''), 'Bite.API'), 30),
        LEFT(NULLIF(p_Environment, ''), 30),
        LEFT(COALESCE(NULLIF(p_Severity, ''), 'Error'), 20),
        LEFT(NULLIF(p_ErrorCode, ''), 50),
        p_RestaurantId,
        p_AdminUserId,
        LEFT(NULLIF(p_Username, ''), 100),
        LEFT(NULLIF(p_HttpMethod, ''), 10),
        LEFT(NULLIF(p_RequestPath, ''), 500),
        LEFT(NULLIF(p_QueryString, ''), 500),
        p_StatusCode,
        LEFT(NULLIF(p_ControllerName, ''), 100),
        LEFT(NULLIF(p_ActionName, ''), 100),
        LEFT(COALESCE(NULLIF(p_ExceptionType, ''), 'System.Exception'), 250),
        LEFT(COALESCE(NULLIF(p_Message, ''), 'Unhandled error'), 2000),
        LEFT(NULLIF(p_InnerExceptionType, ''), 250),
        LEFT(NULLIF(p_InnerExceptionMessage, ''), 2000),
        p_StackTrace,
        p_RequestBody,
        p_HeadersJson,
        LEFT(NULLIF(p_IpAddress, ''), 64),
        LEFT(NULLIF(p_UserAgent, ''), 500),
        LEFT(NULLIF(p_MachineName, ''), 100),
        p_AdditionalDataJson,
        UTC_TIMESTAMP(3)
    );

    SET p_NewErrorLogId = LAST_INSERT_ID();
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
    IN p_VideoPath VARCHAR(300),
    IN p_PreparationMinutes INT,
    IN p_IsAvailable TINYINT(1),
    IN p_IsFeatured TINYINT(1),
    IN p_SupportsJain TINYINT(1),
    IN p_OptionGroupName VARCHAR(80),
    IN p_CustomOptionsJson VARCHAR(2000),
    IN p_DisplayOrder INT,
    IN p_IsActive TINYINT(1),
    OUT p_NewFoodItemId INT
)
BEGIN
    INSERT INTO FoodItems (
        RestaurantId, CategoryId, ItemName, Description, Price, FoodType,
        ImagePath, VideoPath, PreparationMinutes, IsAvailable, IsFeatured,
        SupportsJain, OptionGroupName, CustomOptionsJson, DisplayOrder,
        IsActive, IsDeleted, CreatedAt, UpdatedAt
    )
    VALUES (
        p_RestaurantId, p_CategoryId, p_ItemName, p_Description, p_Price, p_FoodType,
        p_ImagePath, NULLIF(p_VideoPath, ''), p_PreparationMinutes, p_IsAvailable, p_IsFeatured,
        IF(p_SupportsJain = 1, 1, 0), NULLIF(TRIM(p_OptionGroupName), ''), NULLIF(TRIM(p_CustomOptionsJson), ''), p_DisplayOrder,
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
           fi.ItemName, fi.Description, fi.Price, fi.FoodType, fi.ImagePath, fi.VideoPath,
           fi.PreparationMinutes, fi.IsAvailable, fi.IsFeatured,
           fi.SupportsJain, fi.OptionGroupName, fi.CustomOptionsJson,
           fi.DisplayOrder, fi.IsActive, fi.IsDeleted, fi.CreatedAt, fi.UpdatedAt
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
           fi.ItemName, fi.Description, fi.Price, fi.FoodType, fi.ImagePath, fi.VideoPath,
           fi.PreparationMinutes, fi.IsAvailable, fi.IsFeatured,
           fi.SupportsJain, fi.OptionGroupName, fi.CustomOptionsJson,
           fi.DisplayOrder, fi.IsActive, fi.IsDeleted, fi.CreatedAt, fi.UpdatedAt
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
           fi.ItemName, fi.Description, fi.Price, fi.FoodType, fi.ImagePath, fi.VideoPath,
           fi.PreparationMinutes, fi.IsAvailable, fi.IsFeatured,
           fi.SupportsJain, fi.OptionGroupName, fi.CustomOptionsJson, fi.DisplayOrder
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
    IN p_VideoPath VARCHAR(300),
    IN p_PreparationMinutes INT,
    IN p_IsAvailable TINYINT(1),
    IN p_IsFeatured TINYINT(1),
    IN p_SupportsJain TINYINT(1),
    IN p_OptionGroupName VARCHAR(80),
    IN p_CustomOptionsJson VARCHAR(2000),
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
        VideoPath = NULLIF(p_VideoPath, ''),
        PreparationMinutes = p_PreparationMinutes,
        IsAvailable = p_IsAvailable,
        IsFeatured = p_IsFeatured,
        SupportsJain = IF(p_SupportsJain = 1, 1, 0),
        OptionGroupName = NULLIF(TRIM(p_OptionGroupName), ''),
        CustomOptionsJson = NULLIF(TRIM(p_CustomOptionsJson), ''),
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
           DietaryMode, ShowPrepTime, EnableCustomerReceiptPrint, IsActive, CreatedAt, UpdatedAt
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
    IN p_ShowPrepTime TINYINT(1),
    IN p_EnableCustomerReceiptPrint TINYINT(1)
)
BEGIN
    UPDATE `Restaurants`
    SET `Name` = COALESCE(NULLIF(TRIM(p_Name), ''), `Name`),
        `Tagline` = NULLIF(p_Tagline, ''),
        `LogoPath` = COALESCE(NULLIF(p_LogoPath, ''), `LogoPath`),
        `Address` = NULLIF(p_Address, ''),
        `City` = NULLIF(p_City, ''),
        `State` = NULLIF(p_State, ''),
        `PostalCode` = NULLIF(p_PostalCode, ''),
        `Phone` = NULLIF(p_Phone, ''),
        `Email` = NULLIF(p_Email, ''),
        `GstNumber` = NULLIF(p_GstNumber, ''),
        `TaxRatePercent` = p_TaxRatePercent,
        `CurrencySymbol` = COALESCE(NULLIF(p_CurrencySymbol, ''), '₹'),
        `CurrencyCode` = COALESCE(NULLIF(p_CurrencyCode, ''), 'INR'),
        `DietaryMode` = CASE WHEN p_DietaryMode IN (1, 2, 3) THEN p_DietaryMode ELSE 1 END,
        `ShowPrepTime` = IF(p_ShowPrepTime = 1, 1, 0),
        `EnableCustomerReceiptPrint` = IF(p_EnableCustomerReceiptPrint = 1, 1, 0),
        `UpdatedAt` = UTC_TIMESTAMP(3)
    WHERE `RestaurantId` = p_RestaurantId AND `IsActive` = 1;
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

-- Dump completed on 2026-12-24 18:10:36
