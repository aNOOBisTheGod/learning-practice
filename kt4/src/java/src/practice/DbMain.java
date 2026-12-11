package practice;

import java.math.BigInteger;
import java.sql.*;
import java.util.*;
import practice.io.Database;
import practice.io.Json;
import practice.rules.*;
import practice.service.ProtocolService;

/** JDBC console entry point. The original JSON CLI remains available as Main. */
public final class DbMain {
    private DbMain() { }

    public static void main(String[] args) {
        try {
            if (!(args.length == 2 && args[0].equals("check")
                    || args.length == 5 && args[0].equals("fail")))
                throw new IllegalArgumentException("check RUN | fail RUN TEST DEFECT DESCRIPTION");
            long run = Long.parseLong(args[1]);
            Properties props = new Properties();
            props.setProperty("user", System.getenv().getOrDefault("PGUSER", System.getProperty("user.name")));
            String password = System.getenv("PGPASSWORD");
            if (password != null) props.setProperty("password", password);
            String url = System.getenv().getOrDefault("KT4_URL", "jdbc:postgresql://127.0.0.1:5432/kt4");
            Map<String, Object> result;
            try (Connection db = DriverManager.getConnection(url, props)) {
                db.setTransactionIsolation(Connection.TRANSACTION_SERIALIZABLE);
                db.setAutoCommit(false);
                try {
                    Database store = new Database(db);
                    if (args[0].equals("fail"))
                        store.fail(run, Long.parseLong(args[2]), Long.parseLong(args[3]), args[4]);
                    ProtocolService service = new ProtocolService(store.load(),
                            List.of(new ConfigurationRule(), new ProtocolRule()));
                    result = service.buildProtocol(BigInteger.valueOf(run));
                    db.commit();
                } catch (SQLException | RuntimeException error) {
                    db.rollback();
                    throw error;
                }
            }
            System.out.println(Json.stringify(result));
            if (!Boolean.TRUE.equals(result.get("ready"))) System.exit(1);
        } catch (SQLException error) {
            System.err.println("Ошибка PostgreSQL, SQLSTATE " + error.getSQLState());
            System.exit(64);
        } catch (IllegalArgumentException error) {
            System.err.println("Ошибка: " + error.getMessage());
            System.exit(64);
        }
    }
}
