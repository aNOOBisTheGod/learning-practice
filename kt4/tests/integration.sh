#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
: "${KT4_URL:?set KT4_URL}" "${PGDATABASE:?set PGDATABASE}"
scope=kt4_test_$$
sql() { psql -X -qAt -v ON_ERROR_STOP=1 "$@"; }
sql -c "CREATE SCHEMA $scope"
trap 'sql -c "DROP SCHEMA $scope CASCADE"' EXIT
export PGOPTIONS="-c search_path=$scope -c client_min_messages=warning"
export KT4_URL="$KT4_URL?currentSchema=$scope"
sql -f db/schema.sql -f db/seed.sql
sql -f db/queries.sql >/dev/null
run() {
    id=$1 expected=$2 pattern=$3
    shift 3
    status=0
    output=$(java -cp src/java/out:src/java/out/pg.jar practice.DbMain "$@" 2>&1) || status=$?
    if [ "$status" != "$expected" ] || ! printf '%s' "$output" | grep -Fq "$pattern"; then
        echo "$id FAIL $status $output"; exit 1
    fi
    echo "$id PASS $status $pattern"
}
assert_sql() {
    actual=$(sql -c "$2")
    [ "$actual" = "$3" ] || { echo "$1 FAIL $actual"; exit 1; }
    echo "$1 PASS $actual"
}
run T01 0 '"ready":true' check 2
run T02 1 'Тест 2: fail' check 1
run T03 64 'Не найден прогон' check 999
sql -c 'DELETE FROM run_components WHERE run_id=2'
run T04 1 'Модель 2: нужно 2, найдено 0' check 2
sql -c 'INSERT INTO run_components SELECT 2,component_id FROM run_components WHERE run_id=1'
sql -c 'DELETE FROM results WHERE run_id=2'
run T05 1 'Пропущено обязательных тестов: 6' check 2
sql -c "INSERT INTO results SELECT 2,test_id,'pass',replace(log_ref,'run-1','run-2'),parameters,performed_at+interval '1 hour' FROM results WHERE run_id=1"
run T06 64 '23505' fail 2 2 1 'Повтор ключа'
assert_sql T06b 'SELECT status FROM results WHERE run_id=2 AND test_id=2' pass
run T07 1 'Открыт дефект 9' fail 2 2 9 'Ошибка памяти'
assert_sql T07b "SELECT r.status,d.status FROM results r JOIN defects d USING(run_id) WHERE r.run_id=2 AND test_id=2 AND d.id=9" 'fail|open'
run T08 1 'Открыт дефект 9' check 2
run T09 64 'Успешный результат не найден' fail 2 2 10 'Повтор'
assert_sql T09b 'SELECT count(*) FROM defects WHERE id=10' 0
sql -c "UPDATE results SET status='pass',log_ref=NULL WHERE run_id=2 AND test_id=2"
run T10 1 'нет журнала или времени' check 2
run T11 1 '2026-10-30T12:00:00+03:00' check 2 || exit 1
