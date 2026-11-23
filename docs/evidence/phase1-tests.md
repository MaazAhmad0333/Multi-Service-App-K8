#Commands:

# 1. App loads by domain name: expect 200 OK
curl -I http://shoplite.test

# 2. API works through nginx: expect 3 products
curl http://shoplite.test/api/catalog/products

# 3. End-to-end order: expect 201, then stock 1 becomes 16
curl -i -X POST http://shoplite.test/api/orders/orders \
  -H 'Content-Type: application/json' \
  -d '{"productId":1,"quantity":2}'

curl http://shoplite.test/api/inventory/stock/1

# 4. Backends are not host-published: all three must refuse connection
curl --max-time 3 http://localhost:3000
curl --max-time 3 http://localhost:8081
curl --max-time 3 http://localhost:8082

sudo docker ps --format 'table {{.Names}}\t{{.Ports}}'

# 5. frontend-net cannot resolve/reach PostgreSQL
sudo docker run --rm --network frontend-net busybox \
  wget -T 3 -qO- http://postgres:5432

# 6. backend-net can reach catalog
sudo docker run --rm --network backend-net busybox \
  wget -qO- http://catalog:3000/health

# 7. PostgreSQL has no internet access; failure is expected
sudo docker exec postgres wget -T 5 -qO- https://example.com

# 10. Bare IP and incorrect Host header must receive nginx's empty 444 reply
curl -v http://127.0.0.1
curl -v -H 'Host: other.test' http://127.0.0.1

Outputs:


HTTP/1.1 200 OK
Server: nginx/1.28.3
Date: Mon, 23 Nov 2026 15:58:04 GMT
Content-Type: text/html
Content-Length: 393
Last-Modified: Mon, 23 Nov 2026 15:44:54 GMT
Connection: keep-alive
ETag: "6b045f76-189"
Accept-Ranges: bytes

[{"id":1,"name":"Keyboard","price":4500},{"id":2,"name":"Mouse","price":1800},{"id":3,"name":"Monitor","price":32000}]HTTP/1.1 201 
Server: nginx/1.28.3
Date: Mon, 23 Nov 2026 15:59:04 GMT
Content-Type: application/json
Transfer-Encoding: chunked
Connection: keep-alive

{"id":2,"productId":1,"quantity":2,"total":9000.00,"createdAt":"2026-11-23T15:59:04.86551"}{"productId":1,"quantity":16}
{"productId":1,"quantity":16}
NAMES       PORTS
frontend    0.0.0.0:80->80/tcp, [::]:80->80/tcp
orders      
inventory   
catalog     
postgres    5432/tcp 

ubuntu@ip-172-31-16-163:~/Multi_service_app_docker/docs/evidence$ sudo docker ps --format 'table {{.Names}}\t{{.Ports}}' >> phase1-tests.md 
ubuntu@ip-172-31-16-163:~/Multi_service_app_docker/docs/evidence$ sudo docker run --rm --network frontend-net busybox \
  wget -T 3 -qO- http://postgres:5432
Unable to find image 'busybox:latest' locally
latest: Pulling from library/busybox
37bb94b0940b: Pull complete 
46500c34ad0c: Download complete 
Digest: sha256:a46257e06c82ad85242d0d38077d0a52d9896389ca60a1a59d3463db586e5fa4
Status: Downloaded newer image for busybox:latest
wget: bad address 'postgres:5432'
ubuntu@ip-172-31-16-163:~/Multi_service_app_docker/docs/evidence$ sudo docker run --rm --network backend-net busybox \
  wget -qO- http://catalog:3000/health
{"status":"ok"}ubuntu@ip-172-31-16-163:~/Multi_service_app_docker/docs/evidence$ sudo docker exec postgres wget -T 5 -qO- https://example.com
wget: bad address 'example.com'
ubuntu@ip-172-31-16-163:~/Multi_service_app_docker/docs/evidence$ curl -v http://127.0.0.1
curl -v -H 'Host: other.test' http://127.0.0.1
*   Trying 127.0.0.1:80...
* Established connection to 127.0.0.1 (127.0.0.1 port 80) from 127.0.0.1 port 57888 
* using HTTP/1.x
> GET / HTTP/1.1
> Host: 127.0.0.1
> User-Agent: curl/8.18.0
> Accept: */*
> 
* Request completely sent off
* Empty reply from server
* shutting down connection #0
curl: (52) Empty reply from server
*   Trying 127.0.0.1:80...
* Established connection to 127.0.0.1 (127.0.0.1 port 80) from 127.0.0.1 port 57892 
* using HTTP/1.x
> GET / HTTP/1.1
> Host: other.test
> User-Agent: curl/8.18.0
> Accept: */*
> 
* Request completely sent off
* Empty reply from server
* shutting down connection #0
curl: (52) Empty reply from server


ubuntu@ip-172-31-16-163:~/Multi_service_app_docker$ sudo docker network inspect frontend-net
[
    {
        "Name": "frontend-net",
        "Id": "9fa8ece2d6c968f55edfec9f2706c1b2b0ddcc0e9a28acd49362a5d7f436a43c",
        "Created": "2026-11-23T16:05:59.120996926Z",
        "Scope": "local",
        "Driver": "bridge",
        "EnableIPv4": true,
        "EnableIPv6": false,
        "IPAM": {
            "Driver": "default",
            "Options": {},
            "Config": [
                {
                    "Subnet": "172.18.0.0/16",
                    "Gateway": "172.18.0.1"
                }
            ]
        },
        "Internal": false,
        "Attachable": false,
        "Ingress": false,
        "ConfigFrom": {
            "Network": ""
        },
        "ConfigOnly": false,
        "Options": {},
        "Labels": {},
        "Containers": {
            "113650ea4801d47ecc680f70455ed4ff9694daa4f885c72e8f73c1194418a98d": {
                "Name": "frontend",
                "EndpointID": "c7cc1c2655c2f1a0fa8b3746755085b0c884aa69db98f326d2459d4d1e4caedd",
                "MacAddress": "46:b8:0c:47:06:86",
                "IPv4Address": "172.18.0.5/16",
                "IPv6Address": ""
            },
            "5ef9d5094ae9775f941494ac578fe2bb2a6d746daf0faeea90ee34aaaae4f301": {
                "Name": "inventory",
                "EndpointID": "2f3a5f405b0ee552b19666920ea8f69d3c69ea5c58f2062f0e909dce79e74902",
                "MacAddress": "2a:ed:8a:16:73:46",
                "IPv4Address": "172.18.0.3/16",
                "IPv6Address": ""
            },
            "8c5f0f4a11518b93e19186ad07ccfc73a6ac126117c9deec9400c4a78fdb7150": {
                "Name": "catalog",
                "EndpointID": "ccf67275a05974fb164da350baa61b5569bb454414a033e83f7407c41bd3b43d",
                "MacAddress": "9e:8a:32:42:a5:b1",
                "IPv4Address": "172.18.0.2/16",
                "IPv6Address": ""
            },
            "c2c4fc8da4397ed25633c83a1ba36ffee7e8f9e64e3eadb77abcc9b3298e51c8": {
                "Name": "orders",
                "EndpointID": "6e699b583135c6b176365994e84a162323196431fbb2390d678825faf2a41573",
                "MacAddress": "f2:ca:08:c1:d0:ab",
                "IPv4Address": "172.18.0.4/16",
                "IPv6Address": ""
            }
        },
        "Status": {
            "IPAM": {
                "Subnets": {
                    "172.18.0.0/16": {
                        "IPsInUse": 7,
                        "DynamicIPsAvailable": 65529
                    }
                }
            }
        }
    }
]


ubuntu@ip-172-31-16-163:~/Multi_service_app_docker$ sudo docker network inspect backend-net
[
    {
        "Name": "backend-net",
        "Id": "35d85c065571fcaab05de75ed848c51f2e3680ae19f079789e7b0553ea21601d",
        "Created": "2026-11-23T16:05:59.217505132Z",
        "Scope": "local",
        "Driver": "bridge",
        "EnableIPv4": true,
        "EnableIPv6": false,
        "IPAM": {
            "Driver": "default",
            "Options": {},
            "Config": [
                {
                    "Subnet": "172.19.0.0/16",
                    "Gateway": "172.19.0.1"
                }
            ]
        },
        "Internal": true,
        "Attachable": false,
        "Ingress": false,
        "ConfigFrom": {
            "Network": ""
        },
        "ConfigOnly": false,
        "Options": {},
        "Labels": {},
        "Containers": {
            "5ef9d5094ae9775f941494ac578fe2bb2a6d746daf0faeea90ee34aaaae4f301": {
                "Name": "inventory",
                "EndpointID": "95ed8e23d37a456b6a7019fbf968f8c451fa817b971658cbfb1d371f602aafa3",
                "MacAddress": "72:4c:48:ca:0a:03",
                "IPv4Address": "172.19.0.4/16",
                "IPv6Address": ""
            },
            "8c5f0f4a11518b93e19186ad07ccfc73a6ac126117c9deec9400c4a78fdb7150": {
                "Name": "catalog",
                "EndpointID": "fd73f767f26957bebef5c8df4b6dd765d6b9abbc7bfbd5bd4790fce62231754c",
                "MacAddress": "76:77:95:49:1c:51",
                "IPv4Address": "172.19.0.3/16",
                "IPv6Address": ""
            },
            "98ed9f6022124e31677bacc351224d9eb03e2e5ae78a0fdbeca991a8af57a414": {
                "Name": "postgres",
                "EndpointID": "fd4994c85392a9d62919e4d7132b4c1015389c4f8ceb0b706b93adbd486d9a23",
                "MacAddress": "6e:2a:80:f9:c3:1e",
                "IPv4Address": "172.19.0.2/16",
                "IPv6Address": ""
            },
            "c2c4fc8da4397ed25633c83a1ba36ffee7e8f9e64e3eadb77abcc9b3298e51c8": {
                "Name": "orders",
                "EndpointID": "7878343ef1142bdf4d3391b5ca0ca74aa74c752a6b67e2675b5e7fab847529e8",
                "MacAddress": "02:a9:59:de:27:25",
                "IPv4Address": "172.19.0.5/16",
                "IPv6Address": ""
            }
        },
        "Status": {
            "IPAM": {
                "Subnets": {
                    "172.19.0.0/16": {
                        "IPsInUse": 7,
                        "DynamicIPsAvailable": 65529
                    }
                }
            }
        }
    }
]
ubuntu@ip-172-31-16-163:~/Multi_service_app_docker$ sudo docker images
                                                                                                                                                                  i Info →   U  In Use
IMAGE                  ID             DISK USAGE   CONTENT SIZE   EXTRA
busybox:latest         a46257e06c82       6.81MB         2.23MB        
hello-world:latest     1e4c05b897a7       25.9kB         9.49kB    U   
postgres:17-alpine     f9cf3e1f0066        424MB          118MB    U   
shop-catalog:1.0.0     5a014641a762        249MB         61.1MB    U   
shop-frontend:1.0.0    392cdfea45af         23MB         6.46MB    U   
shop-inventory:1.0.0   b6208b47393a         28MB         7.88MB    U   
shop-orders:1.0.0      a0d3b8215d62        162MB         64.9MB    U  

 
