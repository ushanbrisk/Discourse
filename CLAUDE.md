# Discussion 项目代码规范

本文件定义了 Discussion 项目的开发规范和最佳实践，所有代码修改需遵循此规范。

## 1. 项目结构

```
Discussion/
├── plan.md              # 项目计划文档
├── CLAUDE.md            # 代码规范（本文件）
├── install.sh           # 安装脚本
├── ctl.sh               # 管理脚本
├── config/              # 配置文件
│   ├── discourse.conf   # Discourse 主配置
│   ├── nginx.conf       # Nginx 配置
│   └── site_settings.yml
└── init/                # 初始化脚本
    └── create-categories.sh
```

## 2. 系统要求

### 2.1 硬件要求
- CPU: 2 核+
- 内存: 2GB+ (推荐 4GB)
- 磁盘: 10GB+

### 2.2 软件要求
- 操作系统: Ubuntu 20.04/22.04 或 Debian 11+
- PostgreSQL 14+
- Redis 6+
- Ruby 3.0+
- Node.js 18+
- Yarn
- Nginx

## 3. 安装路径

| 组件 | 路径 |
|-----|------|
| Discourse | /var/www/discourse |
| PostgreSQL | /var/lib/postgresql |
| Redis | /var/lib/redis |
| 日志 | /var/www/discourse/log |

## 4. 配置文件

### 4.1 discourse.conf
位置: `/var/www/discourse/config/discourse.conf`

```ini
# 数据库配置
db_host = localhost
db_port = 5432
db_name = discourse
db_username = discourse
db_password = your_password

# Redis 配置
redis_host = localhost
redis_port = 6379

# 站点配置
hostname = discussion.local
force_https = false

# 邮件配置
smtp_address = smtp.example.com
smtp_port = 587
smtp_user_name = user@example.com
smtp_password = your_password
```

### 4.2 Nginx 配置
位置: `/etc/nginx/sites-available/discourse`

## 5. 板块配置规范

### 5.1 板块命名规则
| 板块名称 | slug (URL) | 颜色代码 | 图标 |
|---------|-----------|---------|------|
| 开发调优 | dev-tuning | #3b82f6 | code |
| 国产替代 | china-alternatives | #10b981 | leaf |
| 资源荟萃 | resources | #f59e0b | book |
| 前沿快讯 | news | #ef4444 | newspaper |
| 闲聊灌水 | chat | #8b5cf6 | comments |

### 5.2 板块设置
- 每个板块需设置描述（description）
- 启用板块RSS feed
- 设置合适的阅读权限

## 6. 主题定制规范

### 6.1 站点信息
- 站点名称：Discussion
- 站点标语：技术交流社区
- 页脚信息：© 2024 Discussion

### 6.2 颜色主题
- 主题色：#3b82f6 (蓝色)
- 强调色：#2563eb
- 成功色：#10b981
- 警告色：#f59e0b
- 错误色：#ef4444

## 7. 服务管理

### 7.1 常用命令
```bash
# 启动服务
systemctl start discourse
systemctl start nginx

# 停止服务
systemctl stop discourse
systemctl stop nginx

# 重启服务
systemctl restart discourse
systemctl restart nginx

# 查看状态
systemctl status discourse

# 查看日志
tail -f /var/www/discourse/log/production.log
```

### 7.2 管理脚本
```bash
./ctl.sh start    # 启动
./ctl.sh stop     # 停止
./ctl.sh restart  # 重启
./ctl.sh status   # 状态
./ctl.sh logs     # 日志
```

## 8. 备份与恢复

### 8.1 备份
```bash
# 备份数据库
pg_dump discourse > discourse_backup_$(date +%Y%m%d).sql

# 备份上传文件
tar -czf uploads_$(date +%Y%m%d).tar.gz /var/www/discourse/public/uploads

# 备份配置
tar -czf config_$(date +%Y%m%d).tar.gz /var/www/discourse/config
```

### 8.2 恢复
```bash
# 恢复数据库
psql discourse < discourse_backup_xxxxxx.sql

# 恢复上传文件
tar -xzf uploads_xxxxxx.tar.gz -C /
```

## 9. 性能优化

### 9.1 缓存策略
- 使用 Redis 缓存会话
- 缓存页面片段
- 启用 CDN 加速静态资源

### 9.2 数据库优化
- 定期 VACUUM
- 优化索引
- 配置连接池

## 10. 安全规范

### 10.1 访问控制
- 强制 HTTPS (生产环境)
- 配置防火墙规则
- 限制管理后台访问IP

### 10.2 数据安全
- 敏感信息加密存储
- 定期更换数据库密码
- 审计日志记录

## 11. 插件使用规范

### 11.1 推荐插件
| 插件名称 | 用途 |
|---------|------|
| discourse-solved | 标记最佳答案 |
| discourse-voting | 投票功能 |
| discourse-chat | 实时聊天 |

### 11.2 插件安装
```bash
cd /var/www/discourse
git clone https://github.com/discourse/discourse-plugin.git plugins/
systemctl restart discourse
```

## 12. 故障排查

### 12.1 常见问题
- 邮件发送失败：检查 SMTP 配置
- 数据库连接失败：检查 PostgreSQL 运行状态
- 502 错误：检查 Discourse 服务状态

### 12.2 诊断命令
```bash
# 检查服务状态
systemctl status discourse

# 检查数据库连接
psql -U discourse -h localhost discourse

# 检查 Redis 连接
redis-cli ping

# 检查 Nginx 错误日志
tail -f /var/log/nginx/error.log

# 检查应用日志
tail -f /var/www/discourse/log/production.log
```

---

## 13. 联系方式

- 管理员：admin@discussion.local
- 技术支持：support@discussion.local
