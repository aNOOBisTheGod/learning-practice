BEGIN;

INSERT INTO orders (id, number, purpose, spec_version, server_serial) VALUES
    (1, 'REQ-001', 'Учебный сервер виртуализации', 'SPEC-1', 'SRV-001');

INSERT INTO models (id, kind, name) VALUES
    (1, 'cpu', 'CPU-A'),
    (2, 'memory', 'RAM-ECC-32'),
    (3, 'storage', 'SSD-960');

INSERT INTO spec_items (order_id, model_id, quantity) VALUES
    (1, 1, 1),
    (1, 2, 2),
    (1, 3, 1);

INSERT INTO plans (id, version) VALUES
    (1, 'PLAN-1');

INSERT INTO tests (id, code, name) VALUES
    (1, 'cpu', 'Процессор'),
    (2, 'memory', 'Память'),
    (3, 'storage', 'Накопители'),
    (4, 'network', 'Сеть'),
    (5, 'cooling', 'Охлаждение'),
    (6, 'power', 'Питание');

INSERT INTO plan_tests (plan_id, test_id) VALUES
    (1, 1),
    (1, 2),
    (1, 3),
    (1, 4),
    (1, 5),
    (1, 6);

INSERT INTO runs (id, order_id, plan_id, number, engineer, bios, bmc) VALUES
    (1, 1, 1, 1, 'Инженер испытаний', 'UEFI-1', 'BMC-1'),
    (2, 1, 1, 2, 'Инженер испытаний', 'UEFI-1', 'BMC-1');

INSERT INTO components (id, serial, model_id) VALUES
    (1, 'CPU-001', 1),
    (2, 'RAM-001', 2),
    (3, 'RAM-002', 2),
    (4, 'SSD-001', 3);

INSERT INTO run_components (run_id, component_id) VALUES
    (1, 1),
    (1, 2),
    (1, 3),
    (1, 4),
    (2, 1),
    (2, 2),
    (2, 3),
    (2, 4);

INSERT INTO results (run_id, test_id, status, log_ref, parameters, performed_at) VALUES
    (1, 1, 'pass', 'logs/run-1/test-1.txt', 'Учебный прогон, профиль standard', '2026-10-30T11:00:00+03:00'),
    (1, 2, 'fail', 'logs/run-1/test-2.txt', 'Учебный прогон, профиль standard', '2026-10-30T11:00:00+03:00'),
    (1, 3, 'pass', 'logs/run-1/test-3.txt', 'Учебный прогон, профиль standard', '2026-10-30T11:00:00+03:00'),
    (1, 4, 'pass', 'logs/run-1/test-4.txt', 'Учебный прогон, профиль standard', '2026-10-30T11:00:00+03:00'),
    (1, 5, 'pass', 'logs/run-1/test-5.txt', 'Учебный прогон, профиль standard', '2026-10-30T11:00:00+03:00'),
    (1, 6, 'pass', 'logs/run-1/test-6.txt', 'Учебный прогон, профиль standard', '2026-10-30T11:00:00+03:00'),
    (2, 1, 'pass', 'logs/run-2/test-1.txt', 'Учебный прогон, профиль standard', '2026-10-30T12:00:00+03:00'),
    (2, 2, 'pass', 'logs/run-2/test-2.txt', 'Учебный прогон, профиль standard', '2026-10-30T12:00:00+03:00'),
    (2, 3, 'pass', 'logs/run-2/test-3.txt', 'Учебный прогон, профиль standard', '2026-10-30T12:00:00+03:00'),
    (2, 4, 'pass', 'logs/run-2/test-4.txt', 'Учебный прогон, профиль standard', '2026-10-30T12:00:00+03:00'),
    (2, 5, 'pass', 'logs/run-2/test-5.txt', 'Учебный прогон, профиль standard', '2026-10-30T12:00:00+03:00'),
    (2, 6, 'pass', 'logs/run-2/test-6.txt', 'Учебный прогон, профиль standard', '2026-10-30T12:00:00+03:00');

INSERT INTO defects (id, run_id, description, status) VALUES
    (1, 1, 'Неплотная установка модуля памяти; модуль установлен повторно', 'closed');

COMMIT;
