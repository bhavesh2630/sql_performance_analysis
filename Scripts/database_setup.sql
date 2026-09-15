-- ============================================================
-- DATABASE SETUP FOR SQL PERFORMANCE ENHANCEMENT PROJECT
-- ============================================================
-- Author: Bhavesh kumar
-- Purpose: Create database and import transaction data for
--          performance benchmarking of indexing & partitioning
-- ============================================================

-- ============================================================
-- STEP 1: CREATE DATABASE
-- ============================================================
-- Create new database for the performance enhancement project
CREATE DATABASE IF NOT EXISTS performance_project;

-- Set the newly created database as current
USE performance_project;


-- ============================================================
-- STEP 2: CREATE ORIGINAL TRANSACTIONS TABLE
-- ============================================================
-- Create main transactions table based on purchase card data structure
-- This table will store all transaction records without any optimization
DROP TABLE IF EXISTS transactions_original;

CREATE TABLE transactions_original (
    OBJECTID INT,
    AGENCY VARCHAR(255),
    TRANSACTION_DATE VARCHAR(50),           -- Temporary VARCHAR for initial import
    TRANSACTION_AMOUNT DECIMAL(10,2),
    VENDOR_NAME VARCHAR(255),
    VENDOR_STATE_PROVINCE VARCHAR(100),
    MCC_DESCRIPTION VARCHAR(255),
    DCS_LAST_MOD_DTTM VARCHAR(50)           -- Temporary VARCHAR for initial import
);


-- ============================================================
-- STEP 3: IMPORT CSV DATA WITH DATETIME FORMAT HANDLING
-- ============================================================
-- Challenge: CSV contains datetime values with timezone offsets (+00)
-- Solution: Import as VARCHAR first, then convert to proper DATETIME
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/purchase_card_transactions.csv'
INTO TABLE transactions_original
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(AGENCY, TRANSACTION_DATE, TRANSACTION_AMOUNT, VENDOR_NAME, 
 VENDOR_STATE_PROVINCE, MCC_DESCRIPTION, DCS_LAST_MOD_DTTM, OBJECTID);


-- ============================================================
-- STEP 4: CONVERT VARCHAR DATES TO PROPER DATETIME FORMAT
-- ============================================================
-- Issue: Datetime values contain '+00' timezone suffix (e.g., '2009/01/05 05:00:00+00')
-- Solution: Use STR_TO_DATE() with SUBSTRING_INDEX to remove timezone part

-- Add new columns for converted datetime values
ALTER TABLE transactions_original 
ADD COLUMN TRANSACTION_DATE_DT DATETIME,
ADD COLUMN DCS_LAST_MOD_DTTM_DT DATETIME;

-- Temporarily disable safe update mode to update all rows
SET SQL_SAFE_UPDATES = 0;

-- Convert string dates to proper DATETIME format
UPDATE transactions_original 
SET TRANSACTION_DATE_DT = STR_TO_DATE(SUBSTRING_INDEX(TRANSACTION_DATE, '+', 1), '%Y/%m/%d %H:%i:%s'),
    DCS_LAST_MOD_DTTM_DT = STR_TO_DATE(SUBSTRING_INDEX(DCS_LAST_MOD_DTTM, '+', 1), '%Y/%m/%d %H:%i:%s');

SET SQL_SAFE_UPDATES = 1;

-- Replace old VARCHAR columns with new DATETIME columns
ALTER TABLE transactions_original 
DROP COLUMN TRANSACTION_DATE,
DROP COLUMN DCS_LAST_MOD_DTTM;

ALTER TABLE transactions_original 
CHANGE COLUMN TRANSACTION_DATE_DT TRANSACTION_DATE DATETIME,
CHANGE COLUMN DCS_LAST_MOD_DTTM_DT DCS_LAST_MOD_DTTM DATETIME;


-- ============================================================
-- STEP 5: DATA VERIFICATION
-- ============================================================
-- Verify data import was successful
SELECT 'Data Import Verification' as verification_step;

-- Check total row count
SELECT COUNT(*) as total_transactions FROM transactions_original;

-- Check date range of transactions
SELECT 
    MIN(TRANSACTION_DATE) as earliest_transaction,
    MAX(TRANSACTION_DATE) as latest_transaction,
    COUNT(*) as total_records
FROM transactions_original;

-- Display sample data
SELECT 'Sample Data (First 5 Rows)' as sample_title;
SELECT * FROM transactions_original LIMIT 5;


-- ============================================================
-- STEP 6: CREATE TEST TABLES FOR PERFORMANCE COMPARISON
-- ============================================================
-- Create three versions of the data for performance testing:
-- 1. No Indexes (baseline)
-- 2. With Indexes (optimized)
-- 3. Partitioned (advanced optimization)

-- 6.1 Create table WITHOUT indexes (baseline)
DROP TABLE IF EXISTS transactions_no_index;
CREATE TABLE transactions_no_index AS
SELECT * FROM transactions_original;

SELECT 'Created: transactions_no_index table' as table_status,
       COUNT(*) as row_count
FROM transactions_no_index;


-- ============================================================
-- STEP 7: CREATE PERFORMANCE BENCHMARKING INFRASTRUCTURE
-- ============================================================
-- Create table to store benchmark results for scientific comparison
DROP TABLE IF EXISTS performance_benchmarks;

CREATE TABLE performance_benchmarks (
    id INT AUTO_INCREMENT PRIMARY KEY,
    test_name VARCHAR(100),
    table_type VARCHAR(50),
    query_number INT,
    execution_time_ms DECIMAL(10,3),
    rows_returned INT,
    test_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    notes TEXT
);

SELECT 'Performance benchmarking infrastructure created' as infrastructure_status;


-- ============================================================
-- STEP 8: CREATE STORED PROCEDURE FOR AUTOMATED BENCHMARKING
-- ============================================================
-- This procedure automatically times query execution and stores results
DROP PROCEDURE IF EXISTS RunBenchmark;

DELIMITER //

CREATE PROCEDURE RunBenchmark(
    IN query_sql TEXT,
    IN test_name VARCHAR(100),
    IN table_type VARCHAR(50),
    IN query_num INT
)
BEGIN
    DECLARE start_time BIGINT;
    DECLARE end_time BIGINT;
    DECLARE rows_count INT DEFAULT 0;
    
    -- Capture precise start time (microsecond precision)
    SET start_time = UNIX_TIMESTAMP(UTC_TIMESTAMP(6)) * 1000000 + MICROSECOND(UTC_TIMESTAMP(6));
    
    -- Execute query and store results in temporary table
    SET @sql_query = CONCAT('CREATE TEMPORARY TABLE tmp_results AS ', query_sql);
    PREPARE stmt FROM @sql_query;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
    
    -- Count returned rows
    SELECT COUNT(*) INTO rows_count FROM tmp_results;
    
    -- Clean up temporary table
    DROP TEMPORARY TABLE tmp_results;
    
    -- Capture end time
    SET end_time = UNIX_TIMESTAMP(UTC_TIMESTAMP(6)) * 1000000 + MICROSECOND(UTC_TIMESTAMP(6));
    
    -- Calculate execution time in milliseconds
    SET @exec_time = (end_time - start_time) / 1000.0;
    
    -- Store benchmark result
    INSERT INTO performance_benchmarks (test_name, table_type, query_number, execution_time_ms, rows_returned)
    VALUES (test_name, table_type, query_num, @exec_time, rows_count);
    
    -- Return benchmark summary
    SELECT 
        test_name,
        table_type,
        query_num,
        @exec_time as execution_time_ms,
        rows_count as rows_returned;
END//

DELIMITER ;

SELECT 'Benchmarking stored procedure created successfully' as procedure_status;


-- ============================================================
-- DATABASE SETUP COMPLETE
-- ============================================================
SELECT 'DATABASE SETUP COMPLETED SUCCESSFULLY' as final_status;
SELECT 
    (SELECT COUNT(*) FROM transactions_original) as original_rows,
    (SELECT COUNT(*) FROM transactions_no_index) as test_rows,
    (SELECT COUNT(*) FROM performance_benchmarks) as benchmark_count;
