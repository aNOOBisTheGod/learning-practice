package practice.io;

import java.sql.*;
import java.util.*;
import java.time.OffsetDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import practice.model.DataSet;

/** A single consistent snapshot for the KT3 domain layer. */
public final class Database {
    private final Connection connection;
    private static final List<String> TABLES = List.of("orders", "models", "spec_items",
            "plans", "tests", "plan_tests", "runs", "components", "run_components", "results", "defects");

    public Database(Connection connection) {
        this.connection = connection;
    }

    public DataSet load() throws SQLException {
        Map<String, List<Map<String, Object>>> data = new LinkedHashMap<>();
        for (String table : TABLES) {
            // Identifiers come exclusively from the closed list above.
            String order = switch (table) {
                case "spec_items", "plan_tests", "run_components", "results" -> "1, 2";
                default -> "1";
            };
            List<Map<String, Object>> rows = new ArrayList<>();
            try (PreparedStatement query = connection.prepareStatement(
                    "SELECT * FROM " + table + " ORDER BY " + order);
                 ResultSet rs = query.executeQuery()) {
                ResultSetMetaData fields = rs.getMetaData();
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    for (int i = 1; i <= fields.getColumnCount(); i++) {
                        if (fields.getColumnName(i).equals("performed_at")) {
                            OffsetDateTime time = rs.getObject(i, OffsetDateTime.class);
                            row.put("performed_at", time == null ? "" : time
                                    .atZoneSameInstant(ZoneId.of("Europe/Moscow"))
                                    .format(DateTimeFormatter.ISO_OFFSET_DATE_TIME));
                            continue;
                        }
                        Object value = switch (fields.getColumnType(i)) {
                            case Types.INTEGER, Types.BIGINT -> rs.getBigDecimal(i).toBigIntegerExact();
                            default -> Objects.toString(rs.getString(i), "");
                        };
                        row.put(fields.getColumnName(i), value);
                    }
                    rows.add(row);
                }
            }
            data.put(table, rows);
        }
        return new DataSet(data);
    }

    /** Mark a failed test and register its defect in the caller's transaction. */
    public void fail(long run, long test, long defect, String description) throws SQLException {
        if (Json.blank(description)) throw new IllegalArgumentException("Пустое описание");
        try (PreparedStatement update = connection.prepareStatement(
                "UPDATE results SET status='fail' WHERE run_id=? AND test_id=? AND status='pass'");
             PreparedStatement insert = connection.prepareStatement(
                "INSERT INTO defects(id,run_id,description,status) VALUES (?,?,?,'open')")) {
            update.setLong(1, run);
            update.setLong(2, test);
            if (update.executeUpdate() != 1)
                throw new IllegalArgumentException("Успешный результат не найден");
            insert.setLong(1, defect);
            insert.setLong(2, run);
            insert.setString(3, description);
            insert.executeUpdate();
        }
    }
}
