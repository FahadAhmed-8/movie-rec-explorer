-- =============================================================
-- 01_setup_db.sql
-- Movie Recommendation Explorer — Snowflake setup
--
-- Run this FIRST in a Snowsight worksheet, while logged in as
-- ACCOUNTADMIN (default for the free trial).
--
-- It creates: a small XSMALL warehouse, MOVIELENS_DB, and the
-- RAW + ANALYTICS schemas.
-- =============================================================

-- Use the default ACCOUNTADMIN role for setup
USE ROLE ACCOUNTADMIN;

-- Create a small warehouse (compute)
CREATE WAREHOUSE IF NOT EXISTS COMPUTE_WH
  WITH WAREHOUSE_SIZE = 'XSMALL'
       AUTO_SUSPEND   = 60
       AUTO_RESUME    = TRUE
       INITIALLY_SUSPENDED = TRUE;

USE WAREHOUSE COMPUTE_WH;

-- Create database and schemas
CREATE DATABASE IF NOT EXISTS MOVIELENS_DB;
USE DATABASE MOVIELENS_DB;

CREATE SCHEMA IF NOT EXISTS RAW;
CREATE SCHEMA IF NOT EXISTS ANALYTICS;

USE SCHEMA RAW;

-- Sanity check
SHOW WAREHOUSES LIKE 'COMPUTE_WH';
SHOW DATABASES  LIKE 'MOVIELENS_DB';
SHOW SCHEMAS    IN DATABASE MOVIELENS_DB;
