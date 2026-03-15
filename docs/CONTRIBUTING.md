# 贡献指南

欢迎为 Global DNS Collector 项目做出贡献！

---

## 📋 目录

- [行为准则](#行为准则)
- [如何贡献](#如何贡献)
- [开发环境设置](#开发环境设置)
- [代码规范](#代码规范)
- [提交 PR](#提交-pr)
- [Issue 指南](#issue-指南)

---

## 行为准则

本项目采用 [Contributor Covenant](https://www.contributor-covenant.org/) 行为准则。请尊重所有贡献者和用户。

---

## 如何贡献

### 报告 Bug

1. 搜索现有 Issue 确认问题未被报告
2. 使用 Bug 报告模板创建新 Issue
3. 提供详细信息：
   - 复现步骤
   - 预期行为
   - 实际行为
   - 环境信息 (OS, Python 版本等)

### 提出新功能

1. 使用功能请求模板创建 Issue
2. 描述功能用途和实现思路
3. 等待团队讨论和确认

### 提交代码

1. Fork 项目
2. 创建功能分支 (`git checkout -b feature/amazing-feature`)
3. 提交更改 (`git commit -m 'Add amazing feature'`)
4. 推送到分支 (`git push origin feature/amazing-feature`)
5. 创建 Pull Request

---

## 开发环境设置

### 前置要求

- Python 3.10+
- PostgreSQL 15+
- Redis 6+
- Docker & Docker Compose (推荐)

### 快速开始

```bash
# 克隆项目
git clone https://github.com/wangmm001/global-dns-collector.git
cd global-dns-collector

# 创建虚拟环境
python -m venv venv
source venv/bin/activate  # Linux/Mac
# 或 venv\Scripts\activate  # Windows

# 安装依赖
pip install -r requirements.txt

# 安装预提交钩子
pre-commit install

# 运行测试
pytest

# 启动开发环境
docker-compose up -d postgres redis
```

---

## 代码规范

### Python 风格

- 遵循 [PEP 8](https://pep8.org/)
- 使用 [Black](https://black.readthedocs.io/) 格式化代码
- 使用 [Ruff](https://docs.astral.sh/ruff/) 进行 linting
- 类型注解 required

```bash
# 格式化代码
black src/ tests/

# Lint 检查
ruff check src/ tests/

# 类型检查
mypy src/
```

### 提交信息

遵循 [Conventional Commits](https://www.conventionalcommits.org/):

```
feat: 添加 DoH 验证功能
fix: 修复递归检测逻辑
docs: 更新 API 文档
test: 添加扫描器测试
refactor: 重构存储模块
```

### 测试要求

- 新功能必须包含单元测试
- 保持测试覆盖率 > 80%
- 运行测试套件确保无回归

```bash
# 运行测试
pytest

# 带覆盖率
pytest --cov=src --cov-report=html
```

---

## 提交 PR

### PR 检查清单

- [ ] 代码通过 Black 格式化
- [ ] 通过 Ruff lint 检查
- [ ] 通过 MyPy 类型检查
- [ ] 测试通过且覆盖率达标
- [ ] 更新相关文档
- [ ] 添加 CHANGELOG 条目

### PR 流程

1. 团队 Review
2. 可能需要修改
3. CI 检查通过
4. 合并到主分支

---

## Issue 指南

### Issue 标签

| 标签 | 说明 |
|-----|------|
| `bug` | 功能缺陷 |
| `enhancement` | 新功能请求 |
| `documentation` | 文档相关 |
| `good first issue` | 适合新手 |
| `help wanted` | 需要帮助 |
| `question` | 问题咨询 |

---

## 数据源贡献

欢迎提交新的 DNS 服务数据源！

### 提交要求

- 提供官方来源链接
- 说明数据更新频率
- 确认使用条款允许采集

### 提交方式

1. 在 `config/sources.yaml` 中添加配置
2. 在 `docs/data-sources.md` 中更新文档
3. 提交 PR

---

## 许可证

贡献即表示同意按 [MIT License](LICENSE) 授权。

---

## 联系方式

- 💬 [GitHub Discussions](https://github.com/wangmm001/global-dns-collector/discussions)
- 📧 [Open an Issue](https://github.com/wangmm001/global-dns-collector/issues)

感谢你的贡献！🎉
