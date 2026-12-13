-- 03_queries.sql: 10 аналитических запросов

-- 1. Топ-5 самых дорогих книг в ценовом диапазоне 400–700 руб.
-- Конструкции: WHERE, BETWEEN, ORDER BY, LIMIT
SELECT book_id, title, genre, price
FROM books
WHERE price BETWEEN 400 AND 700
ORDER BY price DESC
LIMIT 5;

-- 2. Уникальные пары жанр/название: жанры «Детектив» и «Фантастика», название содержит «тен» или «звёзд»
-- Конструкции: ILIKE, IN, DISTINCT
SELECT DISTINCT genre, title
FROM books
WHERE genre IN ('Детектив', 'Фантастика')
  AND (title ILIKE '%тен%' OR title ILIKE '%звёзд%')
ORDER BY title;

-- 3. Книги без описания и статус заполнения карточки
-- Конструкции: IS NULL / IS NOT NULL, CASE
SELECT book_id, title,
       CASE WHEN description IS NULL THEN 'Описание отсутствует'
            ELSE 'Описание заполнено' END AS description_status
FROM books
ORDER BY description_status, title;

-- 4. История выдач: читатель, книга, даты и статус
-- Конструкции: INNER JOIN (3 таблицы: loans, readers, books)
SELECT l.loan_id,
       r.full_name AS reader_name,
       b.title     AS book_title,
       l.loan_date,
       l.due_date,
       l.status    AS loan_status
FROM loans l
INNER JOIN readers r ON r.reader_id = l.reader_id
INNER JOIN books   b ON b.book_id   = l.book_id
ORDER BY l.loan_date DESC;

-- 5. Читатели, которые ни разу не брали книги
-- Конструкции: LEFT JOIN
SELECT r.reader_id, r.full_name AS reader_name, r.registered_at
FROM readers r
LEFT JOIN loans l ON l.reader_id = r.reader_id
WHERE l.loan_id IS NULL;

-- 6. По каждому читателю: число выдач, сумма штрафов и средний штраф
-- Конструкции: GROUP BY, COUNT, SUM, AVG
SELECT r.full_name AS reader_name,
       COUNT(l.loan_id)           AS loans_count,
       SUM(l.fine)                AS total_fine,
       ROUND(AVG(l.fine), 2)      AS avg_fine
FROM readers r
JOIN loans l ON l.reader_id = r.reader_id
GROUP BY r.reader_id, r.full_name
ORDER BY loans_count DESC, reader_name;

-- 7. Активные «постоянные» читатели: две и более выдачи
-- Конструкции: GROUP BY, HAVING
SELECT r.full_name AS reader_name, COUNT(*) AS loans_count
FROM readers r
JOIN loans l ON l.reader_id = r.reader_id
GROUP BY r.reader_id, r.full_name
HAVING COUNT(*) >= 2
ORDER BY loans_count DESC, reader_name;

-- 8. Книги дороже средней цены
-- Конструкции: подзапрос
SELECT book_id, title, price
FROM books
WHERE price > (SELECT AVG(price) FROM books)
ORDER BY price DESC;

-- 9. Популярность жанров: жанры, у которых число выдач не меньше среднего по жанрам
-- Конструкции: CTE (WITH)
WITH genre_stats AS (
    SELECT b.genre,
           COUNT(l.loan_id) AS loans_count,
           SUM(l.fine)      AS fines_total
    FROM books b
    JOIN loans l ON l.book_id = b.book_id
    GROUP BY b.genre
)
SELECT genre, loans_count, fines_total
FROM genre_stats
WHERE loans_count >= (SELECT AVG(loans_count) FROM genre_stats)
ORDER BY loans_count DESC;

-- 10. Нумерация книг по цене внутри каждого жанра (1 = самая дорогая)
-- Конструкции: оконная функция ROW_NUMBER, OVER, PARTITION BY
SELECT genre, title, price,
       ROW_NUMBER() OVER (PARTITION BY genre ORDER BY price DESC) AS price_rank
FROM books
ORDER BY genre, price_rank;
