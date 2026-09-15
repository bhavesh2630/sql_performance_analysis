-- ============================================================
-- PERFORMANCE BENCHMARKING QUERIES
-- SQL Performance Enhancement: Query Testing Suite
-- ============================================================
-- Author: bhavesh kumar
-- Date: January 2026
-- Purpose: Test queries to benchmark performance improvements
--          from indexing and partitioning strategies
-- ============================================================

USE performance_project;

-- ============================================================
-- QUERY SET 1: BASELINE BENCHMARKS (NO INDEXES)
-- ============================================================
-- These queries establish baseline performance metrics

-- Q1: Date Range Query (Most Common Report)
-- Purpose: Test filtering by date range
CALL RunBenchmark(
    "SELECT * FROM transactions_no_index WHERE TRANSACTION_DATE BETWEEN '2009-01-01' AND '2009-12-31'",
    'Initial Test',
    'No Index',
    1
);

-- Q2: Agency Aggregation with Date Filter
-- Purpose: Test GROUP BY performance with date filtering
CALL RunBenchmark(
    "SELECT AGENCY, COUNT(*) as transaction_count, SUM(TRANSACTION_AMOUNT) as total_amount 
     FROM transactions_no_index 
     WHERE YEAR(TRANSACTION_DATE) = 2009 
     GROUP BY AGENCY 
     ORDER BY total_amount DESC",
    'Initial Test',
    'No Index',
    2
);

-- Q3: Composite Filter Query
-- Purpose: Test multiple WHERE conditions
CALL RunBenchmark(
    "SELECT * FROM transactions_no_index 
     WHERE VENDOR_STATE_PROVINCE = 'DC' 
     AND TRANSACTION_AMOUNT > 1000",
    'Initial Test',
    'No Index',
    3
);

-- Q4: Complex Analytical Query
-- Purpose: Test complex aggregations with multiple conditions
CALL RunBenchmark(
    "SELECT AGENCY, VENDOR_STATE_PROVINCE, MCC_DESCRIPTION, 
            COUNT(*) as count, AVG(TRANSACTION_AMOUNT) as avg_amount 
     FROM transactions_no_index 
     WHERE TRANSACTION_DATE >= '2009-01-01' 
     AND TRANSACTION_AMOUNT BETWEEN 100 AND 10000 
     GROUP BY AGENCY, VENDOR_STATE_PROVINCE, MCC_DESCRIPTION 
     HAVING count > 5 
     ORDER BY avg_amount DESC",
    'Initial Test',
    'No Index',
    4
);


-- ============================================================
-- QUERY SET 2: INDEXED TABLE BENCHMARKS
-- ============================================================
-- Same queries on table with indexes

-- Q1: Date Range Query (With Index)
CALL RunBenchmark(
    "SELECT * FROM transactions_with_index 
     WHERE TRANSACTION_DATE BETWEEN '2009-01-01' AND '2009-12-31'",
    'Index Test',
    'With Index',
    1
);

-- Q2: Agency Aggregation (With Index)
CALL RunBenchmark(
    "SELECT AGENCY, COUNT(*) as transaction_count, SUM(TRANSACTION_AMOUNT) as total_amount 
     FROM transactions_with_index 
     WHERE YEAR(TRANSACTION_DATE) = 2009 
     GROUP BY AGENCY 
     ORDER BY total_amount DESC",
    'Index Test',
    'With Index',
    2
);

-- Q3: Composite Filter (With Index)
CALL RunBenchmark(
    "SELECT * FROM transactions_with_index 
     WHERE VENDOR_STATE_PROVINCE = 'DC' 
     AND TRANSACTION_AMOUNT > 1000",
    'Index Test',
    'With Index',
    3
);

-- Q4: Complex Query (With Index)
CALL RunBenchmark(
    "SELECT AGENCY, VENDOR_STATE_PROVINCE, MCC_DESCRIPTION, 
            COUNT(*) as count, AVG(TRANSACTION_AMOUNT) as avg_amount 
     FROM transactions_with_index 
     WHERE TRANSACTION_DATE >= '2009-01-01' 
     AND TRANSACTION_AMOUNT BETWEEN 100 AND 10000 
     GROUP BY AGENCY, VENDOR_STATE_PROVINCE, MCC_DESCRIPTION 
     HAVING count > 5 
     ORDER BY avg_amount DESC",
    'Index Test',
    'With Index',
    4
);


-- ============================================================
-- QUERY SET 3: PARTITIONED TABLE BENCHMARKS
-- ============================================================
-- Same queries on partitioned table

-- Q1: Date Range Query (Partitioned)
CALL RunBenchmark(
    "SELECT * FROM transactions_partitioned 
     WHERE TRANSACTION_DATE BETWEEN '2009-01-01' AND '2009-12-31'",
    'Partition Test',
    'Partitioned',
    1
);

-- Q2: Agency Aggregation (Partitioned)
CALL RunBenchmark(
    "SELECT AGENCY, COUNT(*) as transaction_count, SUM(TRANSACTION_AMOUNT) as total_amount 
     FROM transactions_partitioned 
     WHERE YEAR(TRANSACTION_DATE) = 2009 
     GROUP BY AGENCY 
     ORDER BY total_amount DESC",
    'Partition Test',
    'Partitioned',
    2
);

-- Q3: Composite Filter (Partitioned)
CALL RunBenchmark(
    "SELECT * FROM transactions_partitioned 
     WHERE VENDOR_STATE_PROVINCE = 'DC' 
     AND TRANSACTION_AMOUNT > 1000",
    'Partition Test',
    'Partitioned',
    3
);

-- Q4: Complex Query (Partitioned)
CALL RunBenchmark(
    "SELECT AGENCY, VENDOR_STATE_PROVINCE, MCC_DESCRIPTION, 
            COUNT(*) as count, AVG(TRANSACTION_AMOUNT) as avg_amount 
     FROM transactions_partitioned 
     WHERE TRANSACTION_DATE >= '2009-01-01' 
     AND TRANSACTION_AMOUNT BETWEEN 100 AND 10000 
     GROUP BY AGENCY, VENDOR_STATE_PROVINCE, MCC_DESCRIPTION 
     HAVING count > 5 
     ORDER BY avg_amount DESC",
    'Partition Test',
    'Partitioned',
    4
);


-- ============================================================
-- PERFORMANCE ANALYSIS QUERIES
-- ============================================================

-- Report 1: Raw Benchmark Results
SELECT 'RAW BENCHMARK RESULTS' as report_title;
SELECT 
    test_name,
    table_type,
    query_number,
    execution_time_ms,
    rows_returned,
    test_timestamp
FROM performance_benchmarks
ORDER BY test_name, query_number, table_type;

-- Report 2: Performance Comparison Matrix
SELECT 'PERFORMANCE COMPARISON MATRIX' as report_title;
SELECT 
    query_number,
    MAX(CASE WHEN table_type = 'No Index' THEN execution_time_ms END) as no_index_time,
    MAX(CASE WHEN table_type = 'With Index' THEN execution_time_ms END) as with_index_time,
    MAX(CASE WHEN table_type = 'Partitioned' THEN execution_time_ms END) as partitioned_time,
    ROUND(
        (MAX(CASE WHEN table_type = 'No Index' THEN execution_time_ms END) - 
         MAX(CASE WHEN table_type = 'With Index' THEN execution_time_ms END)) / 
        MAX(CASE WHEN table_type = 'No Index' THEN execution_time_ms END) * 100, 2
    ) as index_improvement_percent,
    ROUND(
        (MAX(CASE WHEN table_type = 'No Index' THEN execution_time_ms END) - 
         MAX(CASE WHEN table_type = 'Partitioned' THEN execution_time_ms END)) / 
        MAX(CASE WHEN table_type = 'No Index' THEN execution_time_ms END) * 100, 2
    ) as partition_improvement_percent
FROM performance_benchmarks
WHERE test_name IN ('Initial Test', 'Index Test', 'Partition Test')
GROUP BY query_number
ORDER BY query_number;

-- Report 3: Summary Statistics
SELECT 'PERFORMANCE SUMMARY STATISTICS' as report_title;
SELECT 
    table_type,
    COUNT(*) as test_count,
    ROUND(AVG(execution_time_ms), 2) as avg_execution_time,
    ROUND(MIN(execution_time_ms), 2) as min_execution_time,
    ROUND(MAX(execution_time_ms), 2) as max_execution_time,
    ROUND(STDDEV(execution_time_ms), 2) as std_deviation
FROM performance_benchmarks
GROUP BY table_type
ORDER BY avg_execution_time;


-- ============================================================
-- EXPORT RESULTS FOR FURTHER ANALYSIS
-- =======================================================
SELECT 
    test_name,
    table_type,
    query_number,
    execution_time_ms,
    rows_returned,
    test_timestamp,
    notes
FROM performance_benchmarks
ORDER BY test_name, query_number, table_type;



-- ============================================================
-- BENCHMARKING COMPLETE
-- ============================================================
SELECT '========================================' as line_divider;
SELECT 'PERFORMANCE BENCHMARKING COMPLETED' as completion_status;
SELECT CONCAT('Total benchmark tests executed: ', COUNT(*)) as test_count
FROM performance_benchmarks;
SELECT '========================================' as final_line;
