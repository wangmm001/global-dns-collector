-- Global DNS Collector - 数据库初始化脚本

-- 启用扩展
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "inet";

-- ==================== 递归服务器表 ====================
CREATE TABLE IF NOT EXISTS recursive_resolvers (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    ip_address          INET NOT NULL,
    port                INTEGER DEFAULT 53,
    protocol            VARCHAR(20) NOT NULL,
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
    first_discovered    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_verified       TIMESTAMP,
    last_changed        TIMESTAMP,
    
    -- 状态
    status              VARCHAR(20) DEFAULT 'active',
    consecutive_failures INTEGER DEFAULT 0,
    
    -- 元数据
    source              VARCHAR(50),
    confidence_score    DECIMAL(5, 4) DEFAULT 1.0,
    
    CONSTRAINT unique_resolver UNIQUE(ip_address, port, protocol)
);

-- 索引
CREATE INDEX IF NOT EXISTS idx_resolvers_ip ON recursive_resolvers(ip_address);
CREATE INDEX IF NOT EXISTS idx_resolvers_status ON recursive_resolvers(status);
CREATE INDEX IF NOT EXISTS idx_resolvers_country ON recursive_resolvers(country_code);
CREATE INDEX IF NOT EXISTS idx_resolvers_asn ON recursive_resolvers(asn);
CREATE INDEX IF NOT EXISTS idx_resolvers_protocol ON recursive_resolvers(protocol);
CREATE INDEX IF NOT EXISTS idx_resolvers_discovered ON recursive_resolvers(first_discovered);

-- ==================== DoH 服务表 ====================
CREATE TABLE IF NOT EXISTS doh_services (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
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
    ip_addresses        JSONB,
    country_code        CHAR(2),
    asn                 INTEGER,
    
    -- 时间戳
    first_discovered    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_verified       TIMESTAMP,
    last_changed        TIMESTAMP,
    
    -- 状态
    status              VARCHAR(20) DEFAULT 'active',
    consecutive_failures INTEGER DEFAULT 0,
    
    -- 元数据
    source              VARCHAR(50),
    confidence_score    DECIMAL(5, 4) DEFAULT 1.0,
    
    CONSTRAINT unique_doh UNIQUE(domain, doh_uri)
);

-- 索引
CREATE INDEX IF NOT EXISTS idx_doh_domain ON doh_services(domain);
CREATE INDEX IF NOT EXISTS idx_doh_provider ON doh_services(provider_name);
CREATE INDEX IF NOT EXISTS idx_doh_status ON doh_services(status);
CREATE INDEX IF NOT EXISTS idx_doh_country ON doh_services(country_code);

-- ==================== 健康度历史表 ====================
CREATE TABLE IF NOT EXISTS health_history (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resolver_id     UUID NOT NULL,
    resolver_type   VARCHAR(20) NOT NULL,  -- 'recursive' or 'doh'
    check_time      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    is_reachable    BOOLEAN,
    response_time_ms INTEGER,
    is_recursive    BOOLEAN,
    status_code     INTEGER,
    error_message   TEXT,
    
    CONSTRAINT fk_resolver FOREIGN KEY (resolver_id) REFERENCES recursive_resolvers(id) ON DELETE CASCADE
);

-- 索引
CREATE INDEX IF NOT EXISTS idx_health_resolver ON health_history(resolver_id);
CREATE INDEX IF NOT EXISTS idx_health_time ON health_history(check_time);
CREATE INDEX IF NOT EXISTS idx_health_type ON health_history(resolver_type);

-- ==================== 数据源配置表 ====================
CREATE TABLE IF NOT EXISTS data_sources (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name            VARCHAR(100) NOT NULL UNIQUE,
    type            VARCHAR(50) NOT NULL,
    weight          DECIMAL(3, 2) DEFAULT 1.0,
    enabled         BOOLEAN DEFAULT TRUE,
    requires_review BOOLEAN DEFAULT FALSE,
    last_sync       TIMESTAMP,
    config          JSONB,
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ==================== 审计日志表 ====================
CREATE TABLE IF NOT EXISTS audit_log (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    action          VARCHAR(50) NOT NULL,
    entity_type     VARCHAR(50) NOT NULL,
    entity_id       UUID,
    old_values      JSONB,
    new_values      JSONB,
    performed_by    VARCHAR(100),
    performed_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ip_address      INET
);

-- 索引
CREATE INDEX IF NOT EXISTS idx_audit_entity ON audit_log(entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_audit_time ON audit_log(performed_at);

-- ==================== 初始数据源配置 ====================
INSERT INTO data_sources (name, type, weight, enabled, requires_review) VALUES
    ('iana', 'official', 1.0, TRUE, FALSE),
    ('cloudflare', 'official', 1.0, TRUE, FALSE),
    ('google', 'official', 1.0, TRUE, FALSE),
    ('quad9', 'official', 1.0, TRUE, FALSE),
    ('public-dns-info', 'community', 0.8, TRUE, FALSE),
    ('awesome-dns', 'community', 0.8, TRUE, FALSE),
    ('active-scan', 'scan', 0.9, TRUE, FALSE),
    ('user-submission', 'user', 0.5, TRUE, TRUE)
ON CONFLICT (name) DO NOTHING;

-- ==================== 视图 ====================
-- 活跃递归服务器视图
CREATE OR REPLACE VIEW active_resolvers AS
SELECT * FROM recursive_resolvers
WHERE status = 'active'
ORDER BY confidence_score DESC, last_verified DESC;

-- 活跃 DoH 服务视图
CREATE OR REPLACE VIEW active_doh_services AS
SELECT * FROM doh_services
WHERE status = 'active'
ORDER BY confidence_score DESC, last_verified DESC;

-- 按国家统计视图
CREATE OR REPLACE VIEW resolver_stats_by_country AS
SELECT 
    country_code,
    COUNT(*) as total_count,
    COUNT(*) FILTER (WHERE status = 'active') as active_count,
    COUNT(*) FILTER (WHERE protocol = 'DoH') as doh_count,
    AVG(confidence_score) as avg_confidence
FROM recursive_resolvers
GROUP BY country_code
ORDER BY total_count DESC;

-- ==================== 函数 ====================
-- 更新 last_changed 触发器函数
CREATE OR REPLACE FUNCTION update_last_changed()
RETURNS TRIGGER AS $$
BEGIN
    NEW.last_changed = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 为相关表添加触发器
CREATE TRIGGER trg_resolvers_last_changed
    BEFORE UPDATE ON recursive_resolvers
    FOR EACH ROW
    WHEN (OLD.* IS DISTINCT FROM NEW.*)
    EXECUTE FUNCTION update_last_changed();

CREATE TRIGGER trg_doh_last_changed
    BEFORE UPDATE ON doh_services
    FOR EACH ROW
    WHEN (OLD.* IS DISTINCT FROM NEW.*)
    EXECUTE FUNCTION update_last_changed();

-- ==================== 权限 ====================
-- 创建应用用户 (如果不存在)
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'gdc_app') THEN
        CREATE ROLE gdc_app WITH LOGIN PASSWORD 'changeme';
    END IF;
END
$$;

-- 授予权限
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO gdc_app;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO gdc_app;

-- 注释
COMMENT ON TABLE recursive_resolvers IS '全球 DNS 递归解析服务器列表';
COMMENT ON TABLE doh_services IS 'DNS over HTTPS 服务列表';
COMMENT ON TABLE health_history IS '服务健康度历史记录';
COMMENT ON TABLE data_sources IS '数据源配置';
COMMENT ON TABLE audit_log IS '审计日志';
