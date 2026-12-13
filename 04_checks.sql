-- 04_checks.sql: CRUD, транзакции и проверка ограничений
-- Основной сценарий выполняется без ошибок.

-- Состояние ДО
SELECT COUNT(*) AS readers_before FROM readers;

-- === 1. Транзакция с ROLLBACK: изменения отменяются ===
BEGIN;
INSERT INTO readers (full_name, email) VALUES ('Тест Тестов', 'test@example.com');          -- INSERT
SELECT reader_id, full_name, phone FROM readers WHERE email = 'test@example.com';
UPDATE readers SET phone = '+7-900-000-00-00' WHERE email = 'test@example.com';             -- UPDATE
SELECT reader_id, full_name, phone FROM readers WHERE email = 'test@example.com';
DELETE FROM readers WHERE email = 'test@example.com';                                        -- DELETE
SELECT COUNT(*) AS readers_inside_tx FROM readers;
ROLLBACK;

-- Состояние ПОСЛЕ отката (число строк такое же, как «до»)
SELECT COUNT(*) AS readers_after_rollback FROM readers;

-- === 2. Транзакция с COMMIT: изменение сохраняется ===
SELECT reader_id, phone FROM readers WHERE reader_id = 3;   -- до
BEGIN;
UPDATE readers SET phone = '+7-900-100-03-03' WHERE reader_id = 3;
COMMIT;
SELECT reader_id, phone FROM readers WHERE reader_id = 3;   -- после

-- COMMIT фиксирует изменения транзакции навсегда и делает их видимыми другим сессиям.
-- ROLLBACK отменяет все изменения с момента BEGIN, база возвращается к прежнему состоянию.

-- === 3. Проверка ограничений (раскомментируйте по одной, запускайте отдельно,
--        сохраните сообщения об ошибках в evidence/) ===

-- 3.1 CHECK: отрицательная цена
-- INSERT INTO books (title, isbn, genre, publish_year, price, copies_total)
-- VALUES ('Тест', '978-5-9999-0001-1', 'Роман', 2020, -10, 1);

-- 3.2 FOREIGN KEY: несуществующий читатель
-- INSERT INTO loans (reader_id, book_id, loan_date, due_date)
-- VALUES (9999, 1, '2026-12-01', '2026-12-15');
