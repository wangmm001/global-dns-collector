# Global DNS Collector - API 文档

**Base URL**: `https://api.global-dns.collector/v1`

---

## 认证

公开接口无需认证。写操作需要 API Key:

```bash
curl -H "X-API-Key: your_api_key" https://api.global-dns.collector/v1/...
```

---

## 递归服务器接口

### 获取递归服务器列表

```http
GET /resolvers
```

**查询参数**:

| 参数 | 类型 | 说明 | 示例 |
|-----|------|------|------|
| country | string | 国家代码 | `US`, `CN`, `DE` |
| asn | integer | 自治域编号 | `13335` |
| protocol | string | 协议类型 | `UDP`, `TCP`, `DoH`, `DoT` |
| status | string | 状态 | `active`, `inactive`, `unstable` |
| min_confidence | number | 最低置信度 | `0.8` |
| limit | integer | 返回数量 | `100` (默认), 最大 `1000` |
| offset | integer | 分页偏移 | `0` |
| sort | string | 排序字段 | `confidence_score`, `last_verified` |
| order | string | 排序方向 | `asc`, `desc` |

**响应示例**:

```json
{
  "data": [
    {
      "id": "550e8400-e29b-41d4-a716-446655440000",
      "ip_address": "8.8.8.8",
      "port": 53,
      "protocol": "UDP",
      "is_recursive": true,
      "is_open": true,
      "server_version": "Google Public DNS",
      "country_code": "US",
      "country_name": "United States",
      "asn": 15169,
      "as_name": "GOOGLE",
      "latitude": 37.751,
      "longitude": -97.822,
      "status": "active",
      "confidence_score": 1.0,
      "last_verified": "2026-03-14T02:00:00Z",
      "first_discovered": "2024-01-01T00:00:00Z"
    }
  ],
  "pagination": {
    "total": 15234,
    "limit": 100,
    "offset": 0,
    "has_more": true
  }
}
```

### 获取单个递归服务器

```http
GET /resolvers/{id}
```

**响应示例**:

```json
{
  "data": {
    "id": "550e8400-e29b-41d4-a716-446655440000",
    "ip_address": "8.8.8.8",
    "port": 53,
    "protocol": "UDP",
    "is_recursive": true,
    "is_open": true,
    "server_version": "Google Public DNS",
    "server_software": "BIND",
    "country_code": "US",
    "country_name": "United States",
    "city": "Mountain View",
    "asn": 15169,
    "as_name": "GOOGLE",
    "latitude": 37.40599,
    "longitude": -122.078514,
    "status": "active",
    "consecutive_failures": 0,
    "confidence_score": 1.0,
    "source": "official",
    "last_verified": "2026-03-14T02:00:00Z",
    "last_changed": "2026-03-01T00:00:00Z",
    "first_discovered": "2024-01-01T00:00:00Z",
    "health_history": [
      {
        "check_time": "2026-03-14T02:00:00Z",
        "is_reachable": true,
        "response_time_ms": 25,
        "status_code": null
      }
    ]
  }
}
```

---

## DoH 服务接口

### 获取 DoH 服务列表

```http
GET /doh-services
```

**查询参数**:

| 参数 | 类型 | 说明 |
|-----|------|------|
| provider | string | 提供商名称 |
| country | string | 国家代码 |
| status | string | 状态 |
| limit | integer | 返回数量 |
| offset | integer | 分页偏移 |

**响应示例**:

```json
{
  "data": [
    {
      "id": "660e8400-e29b-41d4-a716-446655440001",
      "domain": "dns.google",
      "doh_uri": "https://dns.google/dns-query",
      "provider_name": "Google Public DNS",
      "provider_url": "https://developers.google.com/speed/public-dns",
      "supports_get": true,
      "supports_post": true,
      "supports_http2": true,
      "supports_http3": false,
      "tls_version": "TLSv1.3",
      "cert_issuer": "Google Trust Services",
      "cert_expiry": "2026-06-01T00:00:00Z",
      "ip_addresses": ["8.8.8.8", "8.8.4.4"],
      "country_code": "US",
      "asn": 15169,
      "status": "active",
      "confidence_score": 1.0,
      "last_verified": "2026-03-14T02:00:00Z"
    }
  ],
  "pagination": {
    "total": 892,
    "limit": 100,
    "offset": 0,
    "has_more": true
  }
}
```

### 获取单个 DoH 服务

```http
GET /doh-services/{id}
```

---

## 统计接口

### 获取统计信息

```http
GET /statistics
```

**响应示例**:

```json
{
  "data": {
    "total_resolvers": 15234,
    "active_resolvers": 12456,
    "inactive_resolvers": 2500,
    "unstable_resolvers": 278,
    "total_doh_services": 892,
    "active_doh_services": 856,
    "by_country": {
      "US": 4521,
      "DE": 1892,
      "CN": 1654,
      "GB": 1234
    },
    "by_protocol": {
      "UDP": 12000,
      "TCP": 10000,
      "DoH": 892,
      "DoT": 456
    },
    "by_source": {
      "official": 150,
      "community": 3000,
      "active_scan": 11000,
      "user_submission": 1084
    },
    "last_full_update": "2026-03-01T02:30:00Z",
    "last_incremental_update": "2026-03-14T02:00:00Z",
    "next_scheduled_update": "2026-03-21T02:00:00Z"
  }
}
```

### 获取按国家统计

```http
GET /statistics/by-country
```

### 获取按 ASN 统计

```http
GET /statistics/by-asn
```

---

## 数据导出接口

### 导出递归服务器 (CSV)

```http
GET /export/resolvers.csv
```

**查询参数**: 同 `/resolvers`

**响应**: CSV 文件

```csv
ip_address,port,protocol,country_code,asn,status,confidence_score
8.8.8.8,53,UDP,US,15169,active,1.0
1.1.1.1,53,UDP,AU,13335,active,1.0
```

### 导出递归服务器 (JSON)

```http
GET /export/resolvers.json
```

### 导出递归服务器 (纯 IP 列表)

```http
GET /export/resolvers.txt
```

**响应**:

```
8.8.8.8
1.1.1.1
9.9.9.9
```

### 导出 DoH 服务 (AdBlock 格式)

```http
GET /export/doh-adblock.txt
```

**响应**:

```
||dns.google^
||cloudflare-dns.com^
||dns.quad9.net^
```

### 导出 SQLite 数据库

```http
GET /export/database.sqlite
```

**响应**: 完整的 SQLite 数据库文件

---

## 提交接口

### 提交新发现的 DNS 服务

```http
POST /submit
```

**请求体**:

```json
{
  "type": "recursive",
  "ip_address": "203.0.113.1",
  "port": 53,
  "protocol": "UDP",
  "notes": "Found in AS12345, responds to recursive queries",
  "submitter_email": "user@example.com"
}
```

**响应**:

```json
{
  "success": true,
  "message": "Submission received and queued for review",
  "submission_id": "sub_123456"
}
```

---

## 错误响应

**通用错误格式**:

```json
{
  "error": {
    "code": "INVALID_PARAMETER",
    "message": "Invalid country code",
    "details": {
      "field": "country",
      "value": "XX"
    }
  }
}
```

**常见错误码**:

| 错误码 | HTTP 状态 | 说明 |
|-------|----------|------|
| `INVALID_PARAMETER` | 400 | 参数无效 |
| `NOT_FOUND` | 404 | 资源不存在 |
| `RATE_LIMITED` | 429 | 请求频率超限 |
| `UNAUTHORIZED` | 401 | 未授权 |
| `INTERNAL_ERROR` | 500 | 服务器内部错误 |

---

## 速率限制

| 端点类型 | 限制 |
|---------|------|
| 公开读接口 | 60 请求/分钟/IP |
| 导出接口 | 10 请求/分钟/IP |
| 写接口 | 10 请求/小时/API Key |

超限返回 `429 Too Many Requests`:

```json
{
  "error": {
    "code": "RATE_LIMITED",
    "message": "Rate limit exceeded",
    "retry_after": 60
  }
}
```

---

## OpenAPI 规范

完整的 OpenAPI 3.0 规范可通过以下地址获取:

```
GET /openapi.json
```

或访问交互式文档:

```
GET /docs (Swagger UI)
GET /redoc (ReDoc)
```
