# КТ4. Приёмка сервера

Проверено на macOS, PostgreSQL 16.13, Corretto JDK 17.0.15, javac --release 17 и pgJDBC 42.7.8. Нужны POSIX shell, curl, psql и запущенный PostgreSQL. Из корня распакованного архива (в репозитории сначала перейти в kt4) выполните:

    export PGHOST=127.0.0.1 PGPORT=5432 PGUSER="$(whoami)" PGDATABASE=kt4
    export KT4_URL="jdbc:postgresql://$PGHOST:$PGPORT/$PGDATABASE"
    createdb kt4
    psql -X -v ON_ERROR_STOP=1 -f db/schema.sql -f db/seed.sql
    cd src/java
    sh test.sh
    curl -fsSL https://repo.maven.apache.org/maven2/org/postgresql/postgresql/42.7.8/postgresql-42.7.8.jar -o out/pg.jar
    java -cp out:out/pg.jar practice.DbMain check 2

Подставьте свою роль с правом создания базы. Если сервер требует пароль, задайте PGPASSWORD только в окружении процесса, например через скрытый ввод в bash, и удалите после работы. Драйвер не входит в архив. SHA-256 файла pg.jar — 2a32a9dcbc42d67a50ad3a0de5efd102c8d2be46720045f2cbd6689f160ab7c7. Для отдельной сборки служит sh build.sh. В test/SelfTest.java находятся 44 проверки правил и формата.

Для прогона 2 JSON содержит "ready":true, "reasons":[] и REQ-001. Для check 1 ожидаются код 1 и «Тест 2: fail». Код 64 означает ошибку входа или БД. Команда fail принимает номер прогона (ID), ID теста, новый ID дефекта и описание. Она переводит успешный результат в fail и регистрирует открытый дефект. Код 1 означает сохранённый отказ в допуске. Каждый запуск создаёт новое соединение.

    java -cp out:out/pg.jar practice.DbMain fail 2 2 9 'Ошибка памяти'
    java -cp out:out/pg.jar practice.DbMain check 2
    cd ../..
    psql -X -f db/queries.sql

Ожидаются fail у (2,2) и открытый дефект 9. Для сравнения доступна прежняя команда из src/java — java -cp out practice.Main examples/data.json --run 2.

Интеграционные проверки из корня комплекта выполняет sh tests/integration.sh. Нужны те же переменные, драйвер и право CREATE SCHEMA. Скрипт создаёт временную схему внутри выбранной базы и удаляет только её. Проверки идут на собственной копии seed. Подробности в tests/test_cases.md. Для повторной ручной демонстрации создайте новую пустую БД с другим именем и согласованно поменяйте PGDATABASE и KT4_URL. Диаграмма получена командой dot -Tpng models/er_physical.dot -o models/er_physical.png (Graphviz).
