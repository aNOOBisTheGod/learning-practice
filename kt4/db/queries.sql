-- Compare the expected and installed quantities for each run.
WITH actual AS (
  SELECT rc.run_id, c.model_id, count(*) AS qty
  FROM run_components rc JOIN components c ON c.id=rc.component_id
  GROUP BY rc.run_id,c.model_id
), expected AS (
  SELECT u.id AS run_id,s.model_id,s.quantity
  FROM runs u JOIN spec_items s ON s.order_id=u.order_id
)
SELECT run_id,model_id,coalesce(quantity,0) AS required,coalesce(qty,0) AS installed
FROM expected FULL JOIN actual USING(run_id,model_id) ORDER BY 1,2;

SELECT u.id, p.test_id, r.status, r.log_ref, r.performed_at
FROM runs u JOIN plan_tests p ON p.plan_id=u.plan_id
LEFT JOIN results r ON r.run_id=u.id AND r.test_id=p.test_id ORDER BY 1,2;

SELECT u.order_id,d.* FROM defects d JOIN runs u ON u.id=d.run_id ORDER BY d.id;
