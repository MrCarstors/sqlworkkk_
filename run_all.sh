#!/usr/bin/env bash
# Полный прогон проекта одной командой. Результаты сохраняются в evidence/ и backup.dump.
# Перед запуском задайте доступ (пароль в репозиторий НЕ добавляйте):
#   export PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD='ваш_пароль'
# Windows: запускайте в Git Bash (psql, pg_dump, pg_restore должны быть в PATH).
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p evidence
DB=library; TEST=library_test; REST=library_restored
P="psql -X -v ON_ERROR_STOP=1"

psql -X -Atc "SELECT version();" -d postgres | tee evidence/00_pg_version.txt

for d in $DB $TEST $REST; do dropdb --if-exists "$d"; createdb "$d"; done

echo ">>> 01, 02: структура и данные"
$P -d $DB -f 01_schema.sql > evidence/01_schema_output.txt
$P -d $DB -f 02_seed.sql   > evidence/02_seed_output.txt
$P -d $DB -Atc "SELECT 'readers',count(*) FROM readers UNION ALL SELECT 'authors',count(*) FROM authors UNION ALL SELECT 'books',count(*) FROM books UNION ALL SELECT 'book_authors',count(*) FROM book_authors UNION ALL SELECT 'loans',count(*) FROM loans;" \
  | tee evidence/02_row_counts.txt

echo ">>> 03: десять запросов"
$P -d $DB -a -f 03_queries.sql > evidence/03_queries_output.txt

echo ">>> 04: транзакции"
$P -d $DB -a -f 04_checks.sql > evidence/04_checks_output.txt

echo ">>> 04: проверка ограничений (ошибки ожидаемы)"
{ psql -X -d $DB -c "INSERT INTO books (title, isbn, genre, publish_year, price, copies_total) VALUES ('Тест','978-5-9999-0001-1','Роман',2020,-10,1);" 2>&1 || true; } > evidence/04_error_check_negative_price.txt
{ psql -X -d $DB -c "INSERT INTO loans (reader_id, book_id, loan_date, due_date) VALUES (9999,1,'2026-12-01','2026-12-15');" 2>&1 || true; } > evidence/04_error_foreign_key.txt
cat evidence/04_error_*.txt

echo ">>> 05: индексы в тестовой копии"
$P -d $TEST -f 01_schema.sql > /dev/null
$P -d $TEST -f 02_seed.sql   > /dev/null
$P -d $TEST -f 05_indexes.sql > evidence/05_plans_full.txt
awk '/##BEFORE_1/{f=1} /##INDEXES/{f=0} f' evidence/05_plans_full.txt > evidence/05_plan_before.txt
awk '/##AFTER_1/{f=1}  /##END/{f=0}     f' evidence/05_plans_full.txt > evidence/05_plan_after.txt
med() { awk '/Execution Time/{print $3}' "$1" | sort -n | sed -n 2p; }
{
  echo "Запрос: SELECT loan_id, book_id, loan_date FROM loans WHERE reader_id = 777 ORDER BY loan_date;  (loans ~20000 строк)"
  echo "ДО индексов:    Execution Time (3 замера, мс): $(awk '/Execution Time/{printf $3" "}' evidence/05_plan_before.txt) | медиана: $(med evidence/05_plan_before.txt) мс"
  echo "                тип сканирования: $(grep -m1 -oE 'Seq Scan|Index Scan|Bitmap Heap Scan' evidence/05_plan_before.txt)"
  echo "ПОСЛЕ индексов: Execution Time (3 замера, мс): $(awk '/Execution Time/{printf $3" "}' evidence/05_plan_after.txt) | медиана: $(med evidence/05_plan_after.txt) мс"
  echo "                тип сканирования: $(grep -m1 -oE 'Seq Scan|Index Scan|Bitmap Heap Scan' evidence/05_plan_after.txt)"
} | tee evidence/05_summary.txt

echo ">>> Резервная копия и восстановление"
pg_dump -Fc -d $DB -f backup.dump
pg_restore -d $REST backup.dump
psql -X -d $REST -c "\dt" > evidence/06_restore_tables.txt
psql -X -d $REST -c "SELECT 'readers' AS tbl,count(*) FROM readers UNION ALL SELECT 'authors',count(*) FROM authors UNION ALL SELECT 'books',count(*) FROM books UNION ALL SELECT 'book_authors',count(*) FROM book_authors UNION ALL SELECT 'loans',count(*) FROM loans;" > evidence/06_restore_counts.txt
cat evidence/06_restore_tables.txt evidence/06_restore_counts.txt

echo; echo "ГОТОВО. Проверьте папку evidence/ и файл backup.dump."
