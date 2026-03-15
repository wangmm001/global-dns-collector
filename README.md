# Global DNS Collector

🌍 全球 DNS 递归服务器与 DoH 服务数据采集系统

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Python 3.10+](https://img.shields.io/badge/python-3.10+-blue.svg)](https://www.python.org/downloads/)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](docs/CONTRIBUTING.md)

---

## 📖 项目简介

Global DNS Collector 是一个自动化系统，用于发现、验证和监控全球范围内的公共 DNS 递归解析服务器和 DNS over HTTPS (DoH) 服务。

### 核心功能

- 🔍 **主动发现**: 扫描全球 IPv4/IPv6 地址空间，发现开放递归解析器
- ✅ **实时验证**: 定期验证服务存活性、递归能力、协议支持
- 📊 **多维数据**: 存储地理位置、ASN、响应时间等丰富元数据
- 🔄 **增量更新**: 智能增量采集，降低带宽和网络影响
- 📤 **多种导出**: JSON、CSV、TXT、AdBlock 等多种格式
- 🌐 **API 接口**: RESTful API 支持灵活查询和集成

### 数据覆盖

| 数据类型 | 数量 | 更新频率 |
|---------|------|---------|
| 递归 DNS 服务器 | 15,000+ | 每周 |
| DoH 服务 | 900+ | 每周 |
| 覆盖国家/地区 | 190+ | - |
| 覆盖 ASN | 5,000+ | - |

---

## 🚀 快速开始

### 前置要求

- Python 3.10+
- PostgreSQL 15+
- Redis 6+
- Docker & Docker Compose (可选)

### Docker 部署 (推荐)

```bash
# 克隆项目
git clone https://github.com/your-username/global-dns-collector.git
cd global-dns-collector

# 启动服务
docker-compose up -d

# 查看日志
docker-compose logs -f
```

### 手动部署

```bash
# 安装依赖
pip install -r requirements.txt

# 配置数据库
cp config/database.example.yaml config/database.yaml
# 编辑配置...

# 初始化数据库
python -m src.db.migrate

# 运行采集任务
python -m src.collector.run

# 启动 API 服务
uvicorn src.api.main:app --host 0.0.0.0 --port 8000
```

---

## 📁 项目结构

```
global-dns-collector/
├── docs/                    # 文档
│   ├── PRD.md              # 产品需求文档
│   ├── API.md              # API 文档
│   └── CONTRIBUTING.md     # 贡献指南
├── src/                     # 源代码
│   ├── collector/          # 数据采集模块
│   ├── validator/          # 数据验证模块
│   ├── storage/            # 数据存储模块
│   ├── api/                # REST API
│   └── utils/              # 工具函数
├── scripts/                 # 运维脚本
│   ├── deploy.sh           # 部署脚本
│   └── backup.sh           # 备份脚本
├── data/                    # 数据目录
│   ├── exports/            # 导出文件
│   └── cache/              # 缓存文件
├── config/                  # 配置文件
│   ├── database.yaml       # 数据库配置
│   ├── collector.yaml      # 采集配置
│   └── sources.yaml        # 数据源配置
├── tests/                   # 测试用例
├── docker-compose.yaml      # Docker 编排
├── Dockerfile              # Docker 镜像
└── requirements.txt        # Python 依赖
```

---

## 📡 API 使用示例

### 查询递归服务器

```bash
# 获取所有活跃的递归服务器
curl https://api.global-dns.collector/v1/resolvers?status=active

# 按国家筛选
curl https://api.global-dns.collector/v1/resolvers?country=US&limit=100

# 按协议筛选
curl https://api.global-dns.collector/v1/resolvers?protocol=DoH
```

### 查询 DoH 服务

```bash
# 获取所有 DoH 服务
curl https://api.global-dns.collector/v1/doh-services

# 获取特定提供商
curl https://api.global-dns.collector/v1/doh-services?provider=cloudflare
```

### 数据导出

```bash
# 导出 CSV
curl https://api.global-dns.collector/v1/export/resolvers.csv

# 导出 AdBlock 格式
curl https://api.global-dns.collector/v1/export/doh-adblock.txt

# 导出 SQLite
curl https://api.global-dns.collector/v1/export/database.sqlite -o dns.db
```

---

## 📊 数据字段说明

### 递归服务器字段

| 字段 | 类型 | 说明 |
|-----|------|------|
| ip_address | string | IP 地址 (IPv4/IPv6) |
| port | integer | 端口号 (默认 53) |
| protocol | string | 协议类型 (UDP/TCP/DoH/DoT) |
| is_recursive | boolean | 是否支持递归 |
| is_open | boolean | 是否开放访问 |
| server_version | string | 服务器版本信息 |
| country_code | string | 国家代码 |
| asn | integer | 自治域编号 |
| as_name | string | 自治域名称 |
| latitude | decimal | 纬度 |
| longitude | decimal | 经度 |
| status | string | 状态 (active/inactive/unstable) |
| confidence_score | decimal | 置信度 (0.0-1.0) |

### DoH 服务字段

| 字段 | 类型 | 说明 |
|-----|------|------|
| domain | string | 服务域名 |
| doh_uri | string | DoH 端点 URI |
| provider_name | string | 提供商名称 |
| supports_get | boolean | 支持 GET 方法 |
| supports_post | boolean | 支持 POST 方法 |
| tls_version | string | TLS 版本 |
| cert_expiry | timestamp | 证书过期时间 |

---

## 🔧 配置说明

### 采集配置 (config/collector.yaml)

```yaml
scanner:
  rate_limit: 1000        # 包/秒
  concurrent_tasks: 500   # 并发任务数
  timeout_ms: 2000        # 超时时间
  
schedule:
  full_scan_interval: 28  # 全量扫描间隔 (天)
  incremental_interval: 7 # 增量更新间隔 (天)
  health_check_interval: 1 # 健康检查间隔 (天)
  
storage:
  retention_days: 365     # 数据保留天数
  backup_enabled: true    # 启用备份
```

### 数据源配置 (config/sources.yaml)

```yaml
sources:
  official:
    weight: 1.0
    enabled: true
    
  community:
    weight: 0.8
    enabled: true
    
  active_scan:
    weight: 0.9
    enabled: true
    
  user_submission:
    weight: 0.5
    enabled: true
    requires_review: true
```

---

## 📈 监控与告警

系统内置 Prometheus 指标和 Grafana 仪表盘:

- 采集进度监控
- 数据质量指标
- API 性能监控
- 系统资源使用

访问 `http://localhost:3000` 查看 Grafana 仪表盘。

---

## 🤝 贡献指南

欢迎贡献！请查看 [CONTRIBUTING.md](docs/CONTRIBUTING.md) 了解:

- 如何提交 Issue
- 如何提交 PR
- 代码规范
- 测试要求

---

## 📄 许可证

MIT License - 详见 [LICENSE](LICENSE) 文件

---

## 📬 联系方式

- 📧 Email: contact@global-dns.collector
- 💬 Discord: [加入社区](https://discord.gg/xxx)
- 🐦 Twitter: [@GlobalDNSCollector](https://twitter.com/xxx)

---

## ⭐ Star History

如果这个项目对你有帮助，请给一个 Star! 🌟
