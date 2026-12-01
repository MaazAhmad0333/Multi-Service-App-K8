# Kubernetes test evidence

Generated: Mon Nov 30 08:43:25 PM PKT 2026
Cluster context: kind-shoplite

## A. Baseline: cluster and app state

### Pods (expect all 9 at 1/1 Running)

```
$ kubectl get pods -n shoplite
NAME                        READY   STATUS    RESTARTS   AGE
catalog-8c7d6f456-jxkdv     1/1     Running   0          101m
catalog-8c7d6f456-n6fdp     1/1     Running   0          101m
frontend-79db59d6bf-f7rgh   1/1     Running   0          45m
frontend-79db59d6bf-mtd4f   1/1     Running   0          45m
inventory-8588c45b5-5qj5n   1/1     Running   0          6m28s
inventory-8588c45b5-8htp7   1/1     Running   0          6m20s
orders-6f9bbdb4-7fzg6       1/1     Running   0          70m
orders-6f9bbdb4-w2qwd       1/1     Running   0          70m
postgres-0                  1/1     Running   0          144m
[exit code: 0]
```

### Services

```
$ kubectl get svc -n shoplite
NAME        TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
catalog     ClusterIP   10.96.251.225   <none>        3000/TCP       101m
frontend    NodePort    10.96.236.207   <none>        80:30080/TCP   51m
inventory   ClusterIP   10.96.137.18    <none>        8081/TCP       80m
orders      ClusterIP   10.96.162.112   <none>        8082/TCP       70m
postgres    ClusterIP   10.96.197.27    <none>        5432/TCP       144m
[exit code: 0]
```

### Calico is running (policies are enforced)

```
$ kubectl get pods -n kube-system | grep calico
calico-kube-controllers-65d574b4b5-gd64c         1/1     Running   0          3h53m
calico-node-89jr9                                1/1     Running   0          3h53m
calico-node-v6fts                                1/1     Running   0          3h53m
calico-node-v76wb                                1/1     Running   0          3h53m
[exit code: 0]
```

### Frontend reachable on NodePort (expect 200 OK)

```
$ curl -i -s http://localhost:30080/ | head -n 5
HTTP/1.1 200 OK
Server: nginx/1.28.3
Date: Mon, 30 Nov 2026 15:43:25 GMT
Content-Type: text/html
Content-Length: 393
[exit code: 0]
```

### Catalog products through nginx (expect JSON list)

```
$ curl -s http://localhost:30080/api/catalog/products; echo
[{"id":1,"name":"Keyboard","price":4500},{"id":2,"name":"Mouse","price":1800},{"id":3,"name":"Monitor","price":32000}]
[exit code: 0]
```

## B. Order flow (test 4)

### Stock BEFORE the order

```
$ kubectl exec -n shoplite postgres-0 -- psql -U shopuser -d shopdb -c 'SELECT * FROM stock ORDER BY product_id;'
 product_id | quantity 
------------+----------
          1 |       18
          2 |       50
          3 |        5
(3 rows)

[exit code: 0]
```

### Test 4: create order (expect 201)

```
$ curl -i -s -X POST http://localhost:30080/api/orders/orders -H 'Content-Type: application/json' -d '{"productId":1,"quantity":2}'; echo
HTTP/1.1 201 
Server: nginx/1.28.3
Date: Mon, 30 Nov 2026 15:43:27 GMT
Content-Type: application/json
Transfer-Encoding: chunked
Connection: keep-alive

{"id":2,"productId":1,"quantity":2,"total":9000.00,"createdAt":"2026-11-30T15:43:27.217312"}
[exit code: 0]
```

### Stock AFTER the order (product 1 should drop by 2)

```
$ kubectl exec -n shoplite postgres-0 -- psql -U shopuser -d shopdb -c 'SELECT * FROM stock ORDER BY product_id;'
 product_id | quantity 
------------+----------
          1 |       16
          2 |       50
          3 |        5
(3 rows)

[exit code: 0]
```

## C. Network policies (tests 6 to 9)

### NetworkPolicies applied

```
$ kubectl get networkpolicy -n shoplite
NAME                   POD-SELECTOR    AGE
allow-catalog          app=catalog     28m
allow-frontend         app=frontend    28m
allow-inventory        app=inventory   28m
allow-orders           app=orders      28m
default-deny-ingress   <none>          28m
postgres-policy        app=postgres    28m
[exit code: 0]
```

### Test 6: stray Pod cannot reach catalog (expect: download timed out)

```
$ kubectl run tmp -n shoplite --rm -i --image=busybox:1.37 --restart=Never -- wget -T 3 -qO- http://catalog:3000/health
All commands and output from this session will be recorded in container logs, including credentials and sensitive information passed through the command prompt.
If you don't see a command prompt, try pressing enter.
wget: download timed out
pod "tmp" deleted from shoplite namespace
pod shoplite/tmp terminated (Error)
[exit code: 1]
```

### Test 7: frontend can reach catalog (expect: {"status":"ok"})

```
$ kubectl exec -n shoplite deploy/frontend -- wget -T 3 -O- http://catalog:3000/health; echo
Connecting to catalog:3000 (10.96.251.225:3000)
{"status":"ok"}writing to stdout
-                    100% |********************************|    15  0:00:00 ETA
written to stdout

[exit code: 0]
```

### Test 8: frontend cannot reach Postgres (expect: download timed out)

```
$ kubectl exec -n shoplite deploy/frontend -- wget -T 3 -qO- http://postgres:5432
wget: download timed out
command terminated with exit code 1
[exit code: 1]
```

### Test 9: Postgres has no outbound access (expect: bad address / failure)

```
$ kubectl exec -n shoplite postgres-0 -- wget -T 5 -qO- https://example.com
wget: bad address 'example.com'
command terminated with exit code 1
[exit code: 1]
```

## D. Tests 10 to 12

_Add after running them._

