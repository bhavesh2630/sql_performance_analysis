-- ============================================================
-- TABLE PARTITIONING SCRIPT
-- SQL Performance Enhancement with Range Partitioning
-- ============================================================
-- Author: Bhavesh Kumar
-- Purpose: Implement range partitioning by transaction year
--          to improve query performance on large datasets
-- ============================================================

USE performance_project;

-- ============================================================
-- STEP 1: DROP EXISTING PARTITIONED TABLE (IF ANY)
-- ============================================================
-- Clean up any previously created partitioned table
DROP TABLE IF EXISTS transactions_partitioned;

SELECT 'Cleaned up existing partitioned table' as status_message;


-- ============================================================
-- STEP 2: CREATE PARTITIONED TABLE STRUCTURE
-- ============================================================
-- Create new table with range partitioning by transaction year
-- Note: Partitioning key must be included in primary key
CREATE TABLE transactions_partitioned (
    OBJECTID INT,
    AGENCY VARCHAR(255),
    TRANSACTION_DATE DATETIME NOT NULL,  -- NOT NULL required for partitioning
    TRANSACTION_AMOUNT DECIMAL(15,2),    -- Increased to 15,2 for larger amounts
    VENDOR_NAME VARCHAR(255),
    VENDOR_STATE_PROVINCE VARCHAR(100),
    MCC_DESCRIPTION VARCHAR(255),
    DCS_LAST_MOD_DTTM DATETIME,
    PRIMARY KEY (OBJECTID, TRANSACTION_DATE)  -- Composite PK including partition key
)
PARTITION BY RANGE (YEAR(TRANSACTION_DATE)) (
    PARTITION p_before_2010 VALUES LESS THAN (2010),
    PARTITION p_2010 VALUES LESS THAN (2011),
    PARTITION p_2011 VALUES LESS THAN (2012),
    PARTITION p_2012 VALUES LESS THAN (2013),
    PARTITION p_2013 VALUES LESS THAN (2014),
    PARTITION p_2014 VALUES LESS THAN (2015),
    PARTITION p_2015 VALUES LESS THAN (2016),
    PARTITION p_2016 VALUES LESS THAN (2017),
    PARTITION p_2017 VALUES LESS THAN (2018),
    PARTITION p_2018 VALUES LESS THAN (2019),
    PARTITION p_2019 VALUES LESS THAN (2020),
    PARTITION p_2020 VALUES LESS THAN (2021),
    PARTITION p_2021 VALUES LESS THAN (2022),
    PARTITION p_2022 VALUES LESS THAN (2023),
    PARTITION p_2023 VALUES LESS THAN (2024),
    PARTITION p_future VALUES LESS THAN MAXVALUE
);

SELECT CONCAT('Created partitioned table structure with 16 partitions') as status_message;


-- ============================================================
-- STEP 3: IMPORT DATA INTO PARTITIONED TABLE
-- ============================================================
-- Challenge: Data type mismatch between source and destination
-- Solution: Explicit column mapping to ensure correct data transfer
INSERT INTO transactions_partitioned (
    OBJECTID,
    AGENCY,
    TRANSACTION_DATE,
    TRANSACTION_AMOUNT,
    VENDOR_NAME,
    VENDOR_STATE_PROVINCE,
    MCC_DESCRIPTION,
    DCS_LAST_MOD_DTTM
)
SELECT 
    OBJECTID,
    AGENCY,
    TRANSACTION_DATE,
    TRANSACTION_AMOUNT,
    VENDOR_NAME,
    VENDOR_STATE_PROVINCE,
    MCC_DESCRIPTION,
    DCS_LAST_MOD_DTTM
FROM transactions_no_index;

SELECT CONCAT('Data import completed: ', ROW_COUNT(), ' rows inserted') as status_message;


-- ============================================================
-- STEP 4: ADD INDEXES TO PARTITIONED TABLE
-- ============================================================
-- Even partitioned tables benefit from indexes on frequently queried columns

CREATE INDEX idx_part_trans_date ON transactions_partitioned (TRANSACTION_DATE);
SELECT 'Created idx_part_trans_date index' as index_status;

CREATE INDEX idx_part_state ON transactions_partitioned (VENDOR_STATE_PROVINCE);
SELECT 'Created idx_part_state index' as index_status;

CREATE INDEX idx_part_agency ON transactions_partitioned (AGENCY);
SELECT 'Created idx_part_agency index' as index_status;

CREATE INDEX idx_part_amount ON transactions_partitioned (TRANSACTION_AMOUNT);
SELECT 'Created idx_part_amount index' as index_status;


-- ============================================================
-- STEP 5: VERIFY PARTITION CREATION AND DATA DISTRIBUTION
-- ============================================================
-- Display partition information and row distribution
SELECT 'PARTITION VERIFICATION REPORT' as report_title;

SELECT 
    PARTITION_NAME,
    PARTITION_DESCRIPTION,
    TABLE_ROWS,
    AVG_ROW_LENGTH,
    DATA_LENGTH,
    INDEX_LENGTH,
    (DATA_LENGTH + INDEX_LENGTH) / 1024 / 1024 as total_size_mb
FROM INFORMATION_SCHEMA.PARTITIONS
WHERE TABLE_NAME = 'transactions_partitioned'
  AND TABLE_SCHEMA = 'performance_project'
ORDER BY PARTITION_ORDINAL_POSITION;

-- Calculate total rows in partitioned table
SELECT 
    'Total in partitioned table' as description,
    COUNT(*) as row_count
FROM transactions_partitioned;


-- ============================================================
-- STEP 6: TEST PARTITION PRUNING (UPDATED FOR MySQL 8.0)
-- ============================================================
-- Verify that MySQL correctly prunes partitions during query execution
-- Note: EXPLAIN PARTITIONS is deprecated, using EXPLAIN with partition info
SELECT 'PARTITION PRUNING TEST' as test_title;

-- Query that should only access p_before_2010 partition
EXPLAIN 
SELECT * FROM transactions_partitioned 
WHERE TRANSACTION_DATE BETWEEN '2009-01-01' AND '2009-12-31';

-- Alternative method to see partitions used (MySQL 8.0+)
SELECT PARTITION_METHOD, PARTITION_EXPRESSION, PARTITION_DESCRIPTION
FROM INFORMATION_SCHEMA.PARTITIONS
WHERE TABLE_NAME = 'transactions_partitioned'
AND TABLE_SCHEMA = 'performance_project'
LIMIT 5;

-- Query without date filter (should access all partitions)
EXPLAIN 
SELECT * FROM transactions_partitioned 
WHERE AGENCY LIKE '%Health%';


-- ============================================================
-- STEP 7: SAMPLE DATA VERIFICATION
-- ============================================================
-- Ensure data integrity after partitioning
SELECT 'DATA INTEGRITY CHECK' as check_title;

-- Compare row counts
SELECT 
    (SELECT COUNT(*) FROM transactions_no_index) as source_rows,
    (SELECT COUNT(*) FROM transactions_partitioned) as partitioned_rows,
    CASE 
        WHEN (SELECT COUNT(*) FROM transactions_no_index) = 
             (SELECT COUNT(*) FROM transactions_partitioned) 
        THEN 'PASS: Row counts match'
        ELSE 'FAIL: Row count mismatch'
    END as verification_result;

-- Sample data from partitioned table
SELECT * FROM transactions_partitioned LIMIT 5;


-- ============================================================
-- PARTITIONING COMPLETE
-- ============================================================
SELECT '========================================' as line_separator;
SELECT 'TABLE PARTITIONING COMPLETED SUCCESSFULLY' as completion_status;
SELECT '========================================' as end_marker;
