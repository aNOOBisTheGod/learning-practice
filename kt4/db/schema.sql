BEGIN;

CREATE TABLE orders (
    id bigint NOT NULL CHECK (id > 0),
    number text NOT NULL CHECK (btrim(number) <> ''),
    purpose text NOT NULL CHECK (btrim(purpose) <> ''),
    spec_version text NOT NULL CHECK (btrim(spec_version) <> ''),
    server_serial text NOT NULL CHECK (btrim(server_serial) <> ''),
    PRIMARY KEY (id),
    UNIQUE (number),
    UNIQUE (server_serial)
);

CREATE TABLE models (
    id bigint NOT NULL CHECK (id > 0),
    kind text NOT NULL CHECK (btrim(kind) <> ''),
    name text NOT NULL CHECK (btrim(name) <> ''),
    PRIMARY KEY (id),
    UNIQUE (kind,name)
);

CREATE TABLE spec_items (
    order_id bigint NOT NULL REFERENCES orders(id) ON DELETE RESTRICT CHECK (order_id > 0),
    model_id bigint NOT NULL REFERENCES models(id) ON DELETE RESTRICT CHECK (model_id > 0),
    quantity integer NOT NULL CHECK (quantity > 0),
    PRIMARY KEY (order_id,model_id)
);

CREATE TABLE plans (
    id bigint NOT NULL CHECK (id > 0),
    version text NOT NULL CHECK (btrim(version) <> ''),
    PRIMARY KEY (id),
    UNIQUE (version)
);

CREATE TABLE tests (
    id bigint NOT NULL CHECK (id > 0),
    code text NOT NULL CHECK (btrim(code) <> ''),
    name text NOT NULL CHECK (btrim(name) <> ''),
    PRIMARY KEY (id),
    UNIQUE (code)
);

CREATE TABLE plan_tests (
    plan_id bigint NOT NULL REFERENCES plans(id) ON DELETE RESTRICT CHECK (plan_id > 0),
    test_id bigint NOT NULL REFERENCES tests(id) ON DELETE RESTRICT CHECK (test_id > 0),
    PRIMARY KEY (plan_id,test_id)
);

CREATE TABLE runs (
    id bigint NOT NULL CHECK (id > 0),
    order_id bigint NOT NULL REFERENCES orders(id) ON DELETE RESTRICT CHECK (order_id > 0),
    plan_id bigint NOT NULL REFERENCES plans(id) ON DELETE RESTRICT CHECK (plan_id > 0),
    number integer NOT NULL CHECK (number > 0),
    engineer text NOT NULL CHECK (btrim(engineer) <> ''),
    bios text NOT NULL CHECK (btrim(bios) <> ''),
    bmc text NOT NULL CHECK (btrim(bmc) <> ''),
    PRIMARY KEY (id),
    UNIQUE (order_id,number)
);

CREATE TABLE components (
    id bigint NOT NULL CHECK (id > 0),
    serial text NOT NULL CHECK (btrim(serial) <> ''),
    model_id bigint NOT NULL REFERENCES models(id) ON DELETE RESTRICT CHECK (model_id > 0),
    PRIMARY KEY (id),
    UNIQUE (model_id,serial)
);

CREATE TABLE run_components (
    run_id bigint NOT NULL REFERENCES runs(id) ON DELETE RESTRICT CHECK (run_id > 0),
    component_id bigint NOT NULL REFERENCES components(id) ON DELETE RESTRICT CHECK (component_id > 0),
    PRIMARY KEY (run_id,component_id)
);

CREATE TABLE results (
    run_id bigint NOT NULL REFERENCES runs(id) ON DELETE RESTRICT CHECK (run_id > 0),
    test_id bigint NOT NULL REFERENCES tests(id) ON DELETE RESTRICT CHECK (test_id > 0),
    status text NOT NULL CHECK (status IN ('pass','fail','pending')),
    log_ref text,
    parameters text NOT NULL CHECK (btrim(parameters) <> ''),
    performed_at timestamptz,
    PRIMARY KEY (run_id,test_id)
);

CREATE TABLE defects (
    id bigint NOT NULL CHECK (id > 0),
    run_id bigint NOT NULL REFERENCES runs(id) ON DELETE RESTRICT CHECK (run_id > 0),
    description text NOT NULL CHECK (btrim(description) <> ''),
    status text NOT NULL CHECK (status IN ('open','closed')),
    PRIMARY KEY (id)
);

CREATE INDEX defects_run_idx ON defects(run_id);
CREATE INDEX runs_plan_idx ON runs(plan_id);
CREATE INDEX results_test_idx ON results(test_id);
CREATE INDEX run_components_component_idx ON run_components(component_id);
CREATE INDEX spec_items_model_idx ON spec_items(model_id);
CREATE INDEX plan_tests_test_idx ON plan_tests(test_id);

-- Check the final state, allowing parent and child inserts in one transaction.
CREATE FUNCTION check_model() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF EXISTS (SELECT FROM orders o WHERE NOT EXISTS
               (SELECT FROM spec_items s WHERE s.order_id=o.id))
       OR EXISTS (SELECT FROM plans p WHERE NOT EXISTS
               (SELECT FROM plan_tests t WHERE t.plan_id=p.id))
       OR EXISTS (SELECT FROM results r JOIN runs u ON u.id=r.run_id
               WHERE NOT EXISTS (SELECT FROM plan_tests p
                 WHERE p.plan_id=u.plan_id AND p.test_id=r.test_id)) THEN
        RAISE EXCEPTION 'Missing specification, empty plan or unplanned test' USING ERRCODE='23514';
    END IF;
    RETURN NULL;
END $$;

CREATE CONSTRAINT TRIGGER validate_orders AFTER INSERT OR UPDATE OR DELETE ON orders
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_model();

CREATE CONSTRAINT TRIGGER validate_plans AFTER INSERT OR UPDATE OR DELETE ON plans
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_model();

CREATE CONSTRAINT TRIGGER validate_spec_items AFTER INSERT OR UPDATE OR DELETE ON spec_items
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_model();

CREATE CONSTRAINT TRIGGER validate_plan_tests AFTER INSERT OR UPDATE OR DELETE ON plan_tests
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_model();

CREATE CONSTRAINT TRIGGER validate_results AFTER INSERT OR UPDATE OR DELETE ON results
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_model();

CREATE CONSTRAINT TRIGGER validate_runs AFTER INSERT OR UPDATE OR DELETE ON runs
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_model();

COMMIT;
