# postgresql-final-project — База данных «Библиотека»

**Автор:** Белдикбаев Айтуар  **Группа:** 18-ТИС  **PostgreSQL:** 19.0

## Описание предметной области
База данных предназначена для учёта работы небольшой библиотеки. Ею пользуются библиотекари и администратор.
Система хранит читателей, авторов, книги и выдачи книг. Связь «книга — автор» многие-ко-многим
реализована через таблицу `book_authors`. Библиотекарь регистрирует читателей, оформляет выдачу и возврат,
начисляет штрафы за просрочку (5 руб./день) и формирует отчёты: популярность жанров, должники, активные читатели.
Все данные вымышленные.

## Бизнес-правила
1. Выдача принадлежит ровно одному читателю и одной книге; у читателя может быть много выдач.
2. Цена книги неотрицательная, количество экземпляров положительное (`CHECK`).
3. Срок возврата не раньше даты выдачи; дата возврата `NULL` — книга ещё на руках.
4. Email читателя и ISBN книги уникальны (`UNIQUE`).
5. Статус выдачи: `active`, `returned` или `overdue`.

## ER-диаграмма
Файл `er_diagram.png` — экспортируйте из DBeaver (ER Diagram) или draw.io. Исходник в Mermaid — `er_diagram.mmd`.

## Инструкция запуска
```bash
createdb library
psql -d library -f 01_schema.sql
psql -d library -f 02_seed.sql
psql -d library -f 03_queries.sql
psql -d library -f 04_checks.sql
```
**Индексы** (только в тестовой копии):
```bash
createdb library_test
psql -d library_test -f 01_schema.sql
psql -d library_test -f 02_seed.sql
psql -d library_test -f 05_indexes.sql
```
**Резервная копия и восстановление:**
```bash
pg_dump -Fc -d library -f backup.dump
createdb library_restored
pg_restore -d library_restored backup.dump
psql -d library_restored -c "SELECT 'readers', COUNT(*) FROM readers UNION ALL SELECT 'authors', COUNT(*) FROM authors UNION ALL SELECT 'books', COUNT(*) FROM books UNION ALL SELECT 'book_authors', COUNT(*) FROM book_authors UNION ALL SELECT 'loans', COUNT(*) FROM loans;"
```

## Вывод об индексах
Созданы `idx_loans_reader_id` и `idx_loans_book_id` (PostgreSQL не создаёт индексы на FK автоматически).
Запрос `WHERE reader_id = 777` на ~20 000 строк: до индекса — `Seq Scan`, Execution Time = 1.446 мс;
после — `Bitmap Heap Scan`, Execution Time = 0.091 мс (медианы по 3 замерам).
Причина: условие избирательное (~10 строк из 20 000), поэтому чтение по индексу дешевле полного просмотра (ускорение почти в 16 раз).
