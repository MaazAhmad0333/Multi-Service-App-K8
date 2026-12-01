#!/usr/bin/env bash
OUT="docs/evidence/k8s-tests.md"
NS=shoplite
BODY='{"productId":1,"quantity":2}'

run() {
  local title="$1"; local cmd="$2"
  {
    echo "### $title"
    echo
    echo '```'
    echo "\$ $cmd"
    eval "$cmd" 2>&1
    echo "[exit code: $?]"
    echo '```'
    echo
  } >> "$OUT"
  echo "done: $title"
}

# Start a fresh file
{
  echo "# Kubernetes test evidence"
  echo
  echo "Generated: $(date)"
  echo "Cluster context: $(kubectl config current-context)"
  echo
  echo "## A. Baseline: cluster and app state"
  echo
} > "$OUT"

run "Pods (expect all 9 at 1/1 Running)" "kubectl get pods -n $NS"
run "Services" "kubectl get svc -n $NS"
run "Calico is running (policies are enforced)" "kubectl get pods -n kube-system | grep calico"
run "Frontend reachable on NodePort (expect 200 OK)" "curl -i -s http://localhost:30080/ | head -n 5"
run "Catalog products through nginx (expect JSON list)" "curl -s http://localhost:30080/api/catalog/products; echo"

{ echo "## B. Order flow (test 4)"; echo; } >> "$OUT"
run "Stock BEFORE the order" "kubectl exec -n $NS postgres-0 -- psql -U shopuser -d shopdb -c 'SELECT * FROM stock ORDER BY product_id;'"
run "Test 4: create order (expect 201)" "curl -i -s -X POST http://localhost:30080/api/orders/orders -H 'Content-Type: application/json' -d '$BODY'; echo"
run "Stock AFTER the order (product 1 should drop by 2)" "kubectl exec -n $NS postgres-0 -- psql -U shopuser -d shopdb -c 'SELECT * FROM stock ORDER BY product_id;'"

{ echo "## C. Network policies (tests 6 to 9)"; echo; } >> "$OUT"
run "NetworkPolicies applied" "kubectl get networkpolicy -n $NS"
run "Test 6: stray Pod cannot reach catalog (expect: download timed out)" "kubectl run tmp -n $NS --rm -i --image=busybox:1.37 --restart=Never -- wget -T 3 -qO- http://catalog:3000/health"
run "Test 7: frontend can reach catalog (expect: {\"status\":\"ok\"})" "kubectl exec -n $NS deploy/frontend -- wget -T 3 -O- http://catalog:3000/health; echo"
run "Test 8: frontend cannot reach Postgres (expect: download timed out)" "kubectl exec -n $NS deploy/frontend -- wget -T 3 -qO- http://postgres:5432"
run "Test 9: Postgres has no outbound access (expect: bad address / failure)" "kubectl exec -n $NS postgres-0 -- wget -T 5 -qO- https://example.com"

{
  echo "## D. Tests 10 to 12"
  echo
  echo "_Add after running them._"
  echo
} >> "$OUT"

echo "Evidence written to $OUT"
