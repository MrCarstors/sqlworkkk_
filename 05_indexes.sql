-- 05_indexes.sql: индексы и анализ планов
-- ЗАПУСК ТОЛЬКО В ТЕСТОВОЙ КОПИИ БД (основную базу не трогаем):
--   createdb library_test
--   psql -d library_test -f 01_schema.sql
--   psql -d library_test -f 02_seed.sql
--   psql -d library_test -f 05_indexes.sql
-- (Всё это автоматически делает run_all.sh)
-- Индексы по полям PRIMARY KEY / UNIQUE уже создаются автоматически,
-- а для внешних ключей reader_id и book_id в PostgreSQL индекс автоматически НЕ создаётся.

DROP INDEX IF EXISTS idx_loans_reader_id;
DROP INDEX IF EXISTS idx_loans_book_id;

-- 1. Генерация данных (команды сохраняем): +2000 читателей, +20000 выдач
SELECT setseed(0.42);

INSERT INTO readers (full_name, email)
SELECT 'Test Reader ' || g, 'test_reader_' || g || '@example.com'
FROM generate_series(1, 2000) AS g;

INSERT INTO loans (reader_id, book_id, loan_date, due_date, return_date, fine, status)
SELECT 1 + floor(random() * 2010)::int,      -- reader_id 1..2010
       1 + floor(random() * 15)::int,        -- book_id 1..15
       d, d + 14, d + 10, 0, 'returned'
FROM (SELECT DATE '2026-01-01' + (g % 300) AS d FROM generate_series(1, 20000) AS g) s;

SELECT COUNT(*) AS loans_total FROM loans;

-- 2. План ДО индексов: 3 замера (маркеры нужны скрипту run_all.sh)
ANALYZE loans;
\echo ##BEFORE_1
EXPLAIN (ANALYZE, BUFFERS)
SELECT loan_id, book_id, loan_date
FROM loans
WHERE reader_id = 777
ORDER BY loan_date;
\echo ##BEFORE_2
EXPLAIN (ANALYZE, BUFFERS)
SELECT loan_id, book_id, loan_date
FROM loans
WHERE reader_id = 777
ORDER BY loan_date;
\echo ##BEFORE_3
EXPLAIN (ANALYZE, BUFFERS)
SELECT loan_id, book_id, loan_date
FROM loans
WHERE reader_id = 777
ORDER BY loan_date;

-- 3. Создание двух B-tree индексов
\echo ##INDEXES
CREATE INDEX idx_loans_reader_id ON loans (reader_id);   -- фильтрация и JOIN с readers
CREATE INDEX idx_loans_book_id   ON loans (book_id);     -- JOIN с books

-- 4. План ПОСЛЕ индексов на тех же данных: 3 замера
ANALYZE loans;
\echo ##AFTER_1
EXPLAIN (ANALYZE, BUFFERS)
SELECT loan_id, book_id, loan_date
FROM loans
WHERE reader_id = 777
ORDER BY loan_date;
\echo ##AFTER_2
EXPLAIN (ANALYZE, BUFFERS)
SELECT loan_id, book_id, loan_date
FROM loans
WHERE reader_id = 777
ORDER BY loan_date;
\echo ##AFTER_3
EXPLAIN (ANALYZE, BUFFERS)
SELECT loan_id, book_id, loan_date
FROM loans
WHERE reader_id = 777
ORDER BY loan_date;
\echo ##END
