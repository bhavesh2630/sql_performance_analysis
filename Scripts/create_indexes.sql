-- ============================================================
-- INDEX CREATION SCRIPT
-- SQL Performance Enhancement with Indexing Strategy
-- ============================================================
-- Author: Bhavesh Kumar
-- Purpose: Create indexes to optimize query performance
--          on the transactions table
-- ============================================================

USE performance_project;

-- ============================================================
-- STEP 1: CREATE TABLE WITH INDEXES (COPY OF ORIGINAL DATA)
-- ============================================================
-- Create a new table that will contain the same data but with indexes
DROP TABLE IF EXISTS transactions_with_index;

CREATE TABLE transactions_with_index AS
SELECT * FROM transactions_no_index;

SELECT CONCAT('Created indexed table with ', COUNT(*), ' rows') as status_message
FROM transactions_with_index;


-- ============================================================
-- STEP 2: STRATEGIC INDEX CREATION
-- ============================================================
-- Based on query analysis, create indexes targeting common query patterns

-- 2.1 Primary Key Index (if not already defined)
-- Note: OBJECTID should be unique for each transaction
ALTER TABLE transactions_with_index 
ADD PRIMARY KEY (OBJECTID);

SELECT 'Added PRIMARY KEY on OBJECTID' as index_created;


-- 2.2 Transaction Date Index
-- Optimizes date-range queries (most common reporting requirement)
CREATE INDEX idx_transaction_date ON transactions_with_index (TRANSACTION_DATE);

SELECT 'Created idx_transaction_date for date-range queries' as index_created;


-- 2.3 Composite Index for State and Amount Queries
-- Optimizes queries filtering by vendor state and transaction amount
CREATE INDEX idx_state_amount ON transactions_with_index (VENDOR_STATE_PROVINCE, TRANSACTION_AMOUNT);

SELECT 'Created idx_state_amount for state+amount filters' as index_created;


-- 2.4 Composite Index for Agency and Date Analysis
-- Optimizes agency-specific reporting with date filters
CREATE INDEX idx_agency_date ON transactions_with_index (AGENCY, TRANSACTION_DATE);

SELECT 'Created idx_agency_date for agency reporting' as index_created;


-- 2.5 Covering Index for Complex Aggregation Queries
-- Optimizes multi-column GROUP BY and WHERE clause queries
CREATE INDEX idx_covering_query ON transactions_with_index (
    TRANSACTION_DATE,
    TRANSACTION_AMOUNT,
    AGENCY,
    VENDOR_STATE_PROVINCE,
    MCC_DESCRIPTION
);

SELECT 'Created covering index for complex queries' as index_created;


-- 2.6 Index for Last Modified Date (Audit Queries)
CREATE INDEX idx_last_modified ON transactions_with_index (DCS_LAST_MOD_DTTM);

SELECT 'Created idx_last_modified for audit queries' as index_created;


-- ============================================================
-- STEP 3: VERIFY INDEX CREATION
-- ============================================================
-- Display all indexes created on the transactions_with_index table
SELECT 'INDEX VERIFICATION REPORT' as report_title;

SHOW INDEX FROM transactions_with_index;

-- Count indexes
SELECT 
    COUNT(*) as total_indexes,
    GROUP_CONCAT(index_name SEPARATOR ', ') as index_list
FROM information_schema.statistics
WHERE table_schema = 'performance_project'
  AND table_name = 'transactions_with_index'
  AND index_name != 'PRIMARY';

SELECT CONCAT('Total indexes created (excluding primary): ', 
       (SELECT COUNT(*) FROM information_schema.statistics 
        WHERE table_schema = 'performance_project' 
        AND table_name = 'transactions_with_index' 
        AND index_name != 'PRIMARY')) as summary;


-- ============================================================
-- STEP 4: INITIAL PERFORMANCE COMPARISON
-- ============================================================
-- Run a simple test to verify index effectiveness
SELECT 'QUICK PERFORMANCE TEST' as test_title;

-- Test Query 1: Date Range Query
EXPLAIN SELECT * FROM transactions_with_index 
WHERE TRANSACTION_DATE BETWEEN '2009-01-01' AND '2009-12-31';

-- Compare with non-indexed version
EXPLAIN SELECT * FROM transactions_no_index 
WHERE TRANSACTION_DATE BETWEEN '2009-01-01' AND '2009-12-31';


-- ============================================================
-- INDEX CREATION COMPLETE
-- ============================================================
SELECT '========================================' as `separator_line`;
SELECT 'INDEX OPTIMIZATION COMPLETED SUCCESSFULLY' as completion_status;
SELECT '========================================' as `end_marker`;
