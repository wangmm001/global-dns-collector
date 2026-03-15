# Global DNS Collector - 产品需求文档 (PRD)

**版本**: v1.0  
**创建日期**: 2026-03-15  
**状态**: 草稿

---

## 1. 产品概述

### 1.1 产品定位

Global DNS Collector 是一个自动化系统，用于发现、验证、监控全球范围内的公共 DNS 递归解析服务器和 DNS over HTTPS (DoH) 服务提供者。该系统旨在构建一个权威、实时、多维度的全球 DNS 服务数据库，为网络安全分析、DNS 性能优化、防火墙策略制定等场景提供数据支撑。

### 1.2 目标用户

| 用户类型 | 使用场景 | 核心需求 |
|---------|---------|---------|
| 网络安全团队 | 威胁情报分析、恶意 DNS 阻断 | 获取完整的开放递归服务器列表 |
| 网络运维工程师 | DNS 性能优化、故障排查 | 按地理位置筛选低延迟 DNS 服务 |
| 研究人员 | DNS 生态研究、测量分析 | 获取结构化、可追溯的历史数据 |
| 企业 IT 管理员 | 防火墙策略配置、合规审计 | 导出兼容格式的 DNS 白/黑名单 |

### 1.3 核心价值主张

- **全面性**: 覆盖全球各地区的公开 DNS 服务，包括主流服务商和区域性开放解析器
- **准确性**: 主动验证 + 多源交叉校验，确保数据真实可用
- **时效性**: 周级别增量更新，实时健康度监控
- **可用性**: 多种数据格式输出，API 查询接口，便于集成

---

## 2. 核心功能需求

### 2.1 数据采集模块

#### 2.1.1 递归服务器地址收集

**功能描述**: 主动发现并验证互联网上可对外提供服务的公共递归解析服务器

**数据源类型**:

| 来源类型 | 说明 | 优先级 |
|---------|------|--------|
| 公开列表 | IANA、F.root-servers.org、公共 DNS 列表网站 | P0 |
| 网络扫描 | 对 IPv4/IPv6 地址空间的 53 端口扫描 | P0 |
| 证书透明度日志 | 从 CT Log 中提取 DNS 相关证书域名 | P1 |
| 被动 DNS 数据 | 从 DNS 流量分析中识别开放解析器 | P1 |
| 社区贡献 | GitHub Issues、表单提交等用户上报 | P2 |

**扫描策略**:

```
┌─────────────────────────────────────────────────────────┐
│                    扫描策略配置                          │
├─────────────────────────────────────────────────────────┤
│ • 端口范围：53/UDP, 53/TCP, 853/TCP (DoT), 443/TCP (DoH) │
│ • 速率限制：≤1000 packets/sec (可配置)                   │
│ • 并发连接：≤500 并发扫描任务                             │
│ • 地域分布：优先覆盖人口密集区域                         │
│ • 时间窗口：避开目标地区业务高峰时段                     │
└─────────────────────────────────────────────────────────┘
```

**验证流程**:

1. 端口可达性检测 (TCP/UDP)
2. DNS 递归查询测试 (递归标志检查)
3. 开放递归验证 (防止误判内网解析器)
4. 版本信息提取 (version.bind CHAOS 查询)
5. 响应时间测量 (RTT 统计)

#### 2.1.2 DoH 服务商域名收集

**功能描述**: 收集支持 DNS over HTTPS 协议的权威域名和解析服务器

**数据源类型**:

| 来源类型 | 说明 | 优先级 |
|---------|------|--------|
| 官方文档 | Cloudflare、Google、Quad9 等官方公布列表 | P0 |
| GitHub 仓库 | awesome-doh、public-dns 等开源列表 | P0 |
| 浏览器内置列表 | Firefox/Chrome DoH 提供商列表 | P1 |
| 网络爬虫 | 从技术博客、论坛提取 DoH 服务信息 | P1 |
| 证书透明度 | 提取包含"dns"关键词的 TLS 证书 | P2 |

**验证流程**:

1. DNS 解析验证 (域名可解析)
2. HTTPS 连通性检测 (443 端口)
3. TLS 证书验证 (有效性、颁发者)
4. DoH 协议兼容性测试 (RFC 8484)
5. URI 模板验证 (GET/POST 支持)

---

### 2.2 数据存储模块

#### 2.2.1 数据模型设计

**递归服务器表 (recursive_resolvers)**:

```sql
CREATE TABLE recursive_resolvers (
    id                  UUID PRIMARY KEY,
    ip_address          INET NOT NULL,
    port                INTEGER DEFAULT 53,
    protocol            VARCHAR(20) NOT NULL,  -- UDP/TCP/DoH/DoT
    is_recursive        BOOLEAN DEFAULT FALSE,
    is_open             BOOLEAN DEFAULT FALSE,
    server_version      VARCHAR(100),
    server_software     VARCHAR(100),
    
    -- 地理位置
    country_code        CHAR(2),
    country_name        VARCHAR(100),
    city                VARCHAR(100),
    asn                 INTEGER,
    as_name             VARCHAR(200),
    latitude            DECIMAL(10, 8),
    longitude           DECIMAL(11, 8),
    
    -- 时间戳
    first_discovered    TIMESTAMP NOT NULL,
    last_verified       TIMESTAMP,
    last_changed        TIMESTAMP,
    
    -- 状态
    status              VARCHAR(20) DEFAULT 'active',  -- active/inactive/unstable
    consecutive_failures INTEGER DEFAULT 0,
    
    -- 元数据
    source              VARCHAR(50),
    confidence_score    DECIMAL(5, 4) DEFAULT 1.0,
    
    UNIQUE(ip_address, port, protocol)
);
```

**DoH 服务表 (doh_services)**:

```sql
CREATE TABLE doh_services (
    id                  UUID PRIMARY KEY,
    domain              VARCHAR(255) NOT NULL,
    doh_uri             VARCHAR(500) NOT NULL,
    provider_name       VARCHAR(200),
    provider_url        VARCHAR(500),
    
    -- 技术特性
    supports_get        BOOLEAN DEFAULT TRUE,
    supports_post       BOOLEAN DEFAULT TRUE,
    supports_http2      BOOLEAN,
    supports_http3      BOOLEAN,
    
    -- TLS 信息
    tls_version         VARCHAR(20),
    cert_issuer         VARCHAR(200),
    cert_expiry         TIMESTAMP,
    
    -- 地理位置 (基于 IP)
    ip_addresses        JSONB,  -- 解析后的 IP 列表
    country_code        CHAR(2),
    asn                 INTEGER,
    
    -- 时间戳
    first_discovered    TIMESTAMP NOT NULL,
    last_verified       TIMESTAMP,
    last_changed        TIMESTAMP,
    
    -- 状态
    status              VARCHAR(20) DEFAULT 'active',
    consecutive_failures INTEGER DEFAULT 0,
    
    -- 元数据
    source              VARCHAR(50),
    confidence_score    DECIMAL(5, 4) DEFAULT 1.0,
    
    UNIQUE(domain, doh_uri)
);
```

**健康度历史表 (health_history)**:

```sql
CREATE TABLE health_history (
    id              UUID PRIMARY KEY,
    resolver_id     UUID NOT NULL,
    check_time      TIMESTAMP NOT NULL,
    is_reachable    BOOLEAN,
    response_time_ms INTEGER,
    is_recursive    BOOLEAN,
    status_code     INTEGER,  -- HTTP 状态码 (DoH)
    error_message   TEXT,
    
    FOREIGN KEY (resolver_id) REFERENCES recursive_resolvers(id)
);
```

#### 2.2.2 存储技术选型

| 组件 | 技术选型 | 说明 |
|-----|---------|------|
| 主数据库 | PostgreSQL 15+ | 支持 INET 类型、JSONB、全文检索 |
| 缓存层 | Redis | 热点数据缓存、分布式锁 |
| 时序数据 | TimescaleDB (可选) | 健康度历史数据高效存储 |
| 搜索引擎 | Elasticsearch (可选) | 复杂查询、全文检索 |

---

### 2.3 数据更新与生命周期管理

#### 2.3.1 更新策略

```
┌────────────────────────────────────────────────────────────┐
│                    更新周期配置                             │
├────────────────────────────────────────────────────────────┤
│ 全量更新：每 4 周执行一次 (完整扫描 + 验证)                   │
│ 增量更新：每周执行一次 (仅验证已有数据 + 新增源采集)          │
│ 健康检查：每日执行一次 (活跃记录存活性检测)                  │
│ 失效清理：每次更新后自动执行                               │
└────────────────────────────────────────────────────────────┘
```

#### 2.3.2 状态机设计

```
                    ┌─────────────┐
                    │   NEW       │
                    │ (新发现)     │
                    └──────┬──────┘
                           │ 验证通过
                           ▼
                    ┌─────────────┐
      ┌────────────▶│   ACTIVE    │─────────────┐
      │             │ (活跃)      │             │
      │             └──────┬──────┘             │
      │                    │ 验证失败           │
      │                    ▼                    │
      │             ┌─────────────┐             │
      │             │  UNSTABLE   │─────────────┤
      │             │ (不稳定)    │ 连续 3 次失败  │
      │             └──────┬──────┘             │
      │                    │ 验证成功           │
      │                    ▼                    │
      │             ┌─────────────┐             │
      └─────────────│   ACTIVE    │◀────────────┘
                    │ (恢复活跃)   │
                    └─────────────┘
                           │ 连续 3 周失败
                           ▼
                    ┌─────────────┐
                    │  INACTIVE   │
                    │ (失效归档)   │
                    └─────────────┘
```

#### 2.3.3 防抖动机制

| 状态 | 触发条件 | 动作 |
|-----|---------|------|
| ACTIVE → UNSTABLE | 单次验证失败 | 标记不稳定，不立即降权 |
| UNSTABLE → ACTIVE | 下次验证成功 | 恢复活跃状态 |
| UNSTABLE → INACTIVE | 连续 3 次验证失败 | 标记失效，移出活跃库 |
| INACTIVE → ACTIVE | 人工复核或重新发现 | 重新进入验证流程 |

---

### 2.4 数据冲突与优先级策略

#### 2.4.1 数据源权重配置

```yaml
# config/source_weights.yaml
data_sources:
  official_lists:
    weight: 1.0
    sources:
      - "iana.org"
      - "cloudflare.com"
      - "dns.google"
      - "quad9.net"
  
  verified_community:
    weight: 0.8
    sources:
      - "github.com/awesome-dns"
      - "public-dns.info"
  
  active_scan:
    weight: 0.9
    description: "主动扫描验证结果"
  
  passive_dns:
    weight: 0.6
    description: "被动 DNS 流量分析"
  
  user_submission:
    weight: 0.5
    requires_verification: true
```

#### 2.4.2 冲突解决规则

```
规则 1: 主动扫描结果优先
  IF 主动扫描验证结果 != 公开列表声明
  THEN 以主动扫描结果为准

规则 2: 高权重源覆盖低权重源
  IF source_A.weight > source_B.weight
  THEN 采用 source_A 的数据

规则 3: 时间衰减
  IF 数据年龄 > 30 天
  THEN confidence_score *= 0.9

规则 4: 多数投票
  IF 多个独立源报告相同状态
  THEN 采用多数意见
```

---

### 2.5 查询与输出模块

#### 2.5.1 API 接口设计

**RESTful API**:

```
GET /api/v1/resolvers
  参数:
    - country: 国家代码 (CN, US, ...)
    - asn: 自治域编号
    - protocol: 协议类型 (UDP, TCP, DoH, DoT)
    - status: 状态 (active, inactive, unstable)
    - min_confidence: 最低置信度 (0.0-1.0)
    - limit: 返回数量限制
    - offset: 分页偏移

GET /api/v1/resolvers/{id}
  返回单个解析器详细信息

GET /api/v1/doh-services
  参数同 resolvers

GET /api/v1/statistics
  返回:
    - total_resolvers: 总数
    - active_resolvers: 活跃数
    - by_country: 按国家分布
    - by_protocol: 按协议分布
    - last_update: 最后更新时间

POST /api/v1/submit
  提交新发现的 DNS 服务 (需审核)
```

#### 2.5.2 数据导出格式

| 格式 | 用途 | 示例 |
|-----|------|------|
| JSON | API 响应、程序对接 | `{"ip": "8.8.8.8", "port": 53, ...}` |
| CSV | 数据分析、Excel 处理 | `ip,port,protocol,country,...` |
| TXT (纯 IP) | 防火墙规则、ACL 配置 | `8.8.8.8` |
| AdBlock | 广告拦截软件兼容 | `||dns.google^` |
| YAML | 配置文件、自动化部署 | `- ip: 8.8.8.8` |
| SQLite | 离线查询、嵌入式应用 | 单文件数据库 |

---

### 2.6 监控与可观测性

#### 2.6.1 监控指标

| 指标类别 | 具体指标 | 告警阈值 |
|---------|---------|---------|
| 采集进度 | 全量扫描完成百分比 | <80% 超 48h |
| 数据质量 | 活跃记录占比 | <70% |
| 系统健康 | 扫描任务失败率 | >10% |
| 时效性 | 距离上次更新时间 | >8 天 |
| 性能 | API 响应时间 P95 | >500ms |

#### 2.6.2 仪表盘内容

```
┌─────────────────────────────────────────────────────────────┐
│              Global DNS Collector - 监控仪表盘               │
├─────────────────────────────────────────────────────────────┤
│  数据概览                                                    │
│  ┌──────────┬──────────┬──────────┬──────────┐             │
│  │ 总记录数  │ 活跃记录  │ DoH 服务  │ 本周新增  │             │
│  │  15,234  │  12,456  │   892   │   156    │             │
│  └──────────┴──────────┴──────────┴──────────┘             │
│                                                             │
│  更新状态                                                    │
│  ● 上次全量更新：2026-03-01 02:30 UTC (完成)                │
│  ● 上次增量更新：2026-03-14 02:00 UTC (完成)                │
│  ● 下次计划更新：2026-03-21 02:00 UTC (剩余 6 天 15 小时)      │
│                                                             │
│  地理分布 (Top 10 国家)                                      │
│  🇺🇸 US: 4,521  🇩🇪 DE: 1,892  🇨🇳 CN: 1,654 ...          │
│                                                             │
│  健康度趋势 (近 4 周)                                        │
│  [████████████████░░░░] 85% → 82% → 84% → 81%              │
└─────────────────────────────────────────────────────────────┘
```

---

## 3. 非功能需求

### 3.1 性能要求

| 指标 | 要求 | 说明 |
|-----|------|------|
| 扫描速率 | ≤1000 包/秒 | 避免对目标网络造成压力 |
| API 响应 | P95 < 500ms | 95% 请求在 500ms 内返回 |
| 数据导出 | <30 秒 (全量) | 完整数据集导出时间 |
| 并发用户 | ≥100 并发 | 支持多用户同时查询 |

### 3.2 安全要求

- **扫描合规**: 遵守目标网络的使用条款，提供 opt-out 机制
- **数据隐私**: 不记录任何用户查询内容，仅存储服务器元数据
- **API 认证**: 写操作需 API Key 认证
- **速率限制**: 每 IP 每分钟≤60 次 API 请求
- **审计日志**: 记录所有数据修改操作

### 3.3 可用性要求

- **服务 SLA**: 99.5% 月度可用性
- **数据持久性**: 每日自动备份，保留 30 天
- **故障恢复**: RTO < 4 小时，RPO < 24 小时

### 3.4 可扩展性

- 支持水平扩展扫描节点
- 数据库支持读写分离
- 模块化设计，便于添加新数据源

---

## 4. 技术架构

### 4.1 系统架构图

```
┌─────────────────────────────────────────────────────────────┐
│                        数据采集层                            │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐            │
│  │ 公开列表采集 │ │ 网络扫描器  │ │ 社区贡献 API │            │
│  └──────┬──────┘ └──────┬──────┘ └──────┬──────┘            │
│         └───────────────┼───────────────┘                    │
│                         ▼                                    │
│  ┌─────────────────────────────────────────────────────────┐│
│  │                    数据验证引擎                          ││
│  │  • 递归验证  • DoH 兼容性  • 版本探测  • RTT 测量         ││
│  └─────────────────────────────────────────────────────────┘│
└─────────────────────────────────────────────────────────────┘
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                        数据存储层                            │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐            │
│  │ PostgreSQL  │ │   Redis     │ │  Timescale  │            │
│  │ (主数据库)   │ │  (缓存)     │ │  (时序)     │            │
│  └─────────────┘ └─────────────┘ └─────────────┘            │
└─────────────────────────────────────────────────────────────┘
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                        服务接口层                            │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐            │
│  │ RESTful API │ │ 数据导出    │ │ 管理后台    │            │
│  └─────────────┘ └─────────────┘ └─────────────┘            │
└─────────────────────────────────────────────────────────────┘
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                        监控运维层                            │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐            │
│  │ Prometheus  │ │   Grafana   │ │    ELK      │            │
│  └─────────────┘ └─────────────┘ └─────────────┘            │
└─────────────────────────────────────────────────────────────┘
```

### 4.2 技术栈选型

| 组件 | 技术选型 | 理由 |
|-----|---------|------|
| 后端框架 | Python + FastAPI | 快速开发、异步支持、自动文档 |
| 扫描引擎 | Rust/Go | 高性能网络扫描 |
| 数据库 | PostgreSQL 15 | INET 支持、JSONB、成熟稳定 |
| 缓存 | Redis | 高性能、数据结构丰富 |
| 任务调度 | Celery + Redis | 分布式任务队列 |
| 前端 | Vue3 + Element Plus | 现代化管理界面 |
| 部署 | Docker + Kubernetes | 容器化、弹性伸缩 |

---

## 5. 项目里程碑

### Phase 1: MVP (4 周)

- [ ] 基础数据采集 (公开列表)
- [ ] 简单验证逻辑
- [ ] PostgreSQL 数据存储
- [ ] 基础 REST API
- [ ] CSV/JSON导出

### Phase 2: 增强 (6 周)

- [ ] 网络扫描器集成
- [ ] DoH 验证支持
- [ ] 增量更新机制
- [ ] 健康度监控
- [ ] 管理后台

### Phase 3: 完善 (4 周)

- [ ] 多数据源融合
- [ ] 冲突解决策略
- [ ] 完整监控仪表盘
- [ ] 多种导出格式
- [ ] 文档完善

### Phase 4: 优化 (持续)

- [ ] 性能优化
- [ ] 新数据源接入
- [ ] 社区运营
- [ ] API 生态建设

---

## 6. 风险与缓解

| 风险 | 影响 | 缓解措施 |
|-----|------|---------|
| 法律合规风险 | 高 | 咨询法律顾问，提供 opt-out 机制 |
| 扫描被封禁 | 中 | 速率限制、分布式扫描、代理池 |
| 数据准确性 | 中 | 多源验证、置信度评分 |
| 维护成本高 | 中 | 自动化优先、社区贡献 |

---

## 7. 附录

### 7.1 参考资源

- [RFC 1034 - DNS Concepts](https://datatracker.ietf.org/doc/html/rfc1034)
- [RFC 8484 - DNS over HTTPS](https://datatracker.ietf.org/doc/html/rfc8484)
- [Open Resolver Project](https://openresolver.com/)
- [Public DNS List](https://public-dns.info/)

### 7.2 术语表

| 术语 | 定义 |
|-----|------|
| 递归解析器 | 代表客户端执行完整 DNS 查询的服务器 |
| 开放递归 | 允许任意客户端使用的递归解析器 |
| DoH | DNS over HTTPS，通过 HTTPS 传输 DNS 查询 |
| DoT | DNS over TLS，通过 TLS 传输 DNS 查询 |
| ASN | 自治域系统编号，标识网络运营商 |

---

**文档维护**: 本 PRD 将随项目进展持续更新，重大变更需经团队评审。
