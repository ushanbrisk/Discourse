# Discussion 技术社区

基于 Discourse 框架搭建的技术社区网站。

## 特性

- 板块分类：开发调优、国产替代、资源荟萃、前沿快讯、闲聊灌水
- 中文搜索支持
- 响应式设计，适配移动端
- 丰富的用户互动功能
- 强大的后台管理
- 插件扩展支持

## 系统要求

| 项目 | 最低配置 | 推荐配置 |
|------|---------|---------|
| 操作系统 | Ubuntu 20.04 / Debian 11+ | Ubuntu 22.04 LTS |
| CPU | 2 核 | 4 核 |
| 内存 | 2 GB | 4 GB |
| 磁盘 | 10 GB | 20 GB |

## 快速开始

### 1. 准备服务器

```bash
# 更新系统
sudo apt update && sudo apt upgrade -y

# 创建 discourse 用户（安装脚本会自动创建）
```

### 2. 上传项目文件

将整个 Discussion 文件夹上传到服务器，例如放在 `/opt/Discussion`：

```bash
cd /opt
sudo git clone https://github.com/your-repo/Discussion.git
cd Discussion
```

### 3. 运行安装脚本

```bash
sudo ./install.sh
```

安装脚本会自动完成以下操作：
- 安装 PostgreSQL 14 数据库
- 安装 Redis 7 缓存
- 安装 Ruby 和 Node.js
- 安装 Nginx
- 克隆并配置 Discourse
- 创建系统服务

### 4. 初始化站点

1. 访问 `http://your-server-ip` 或 `http://your-domain.com`
2. 按照页面提示创建管理员账户
3. 完成基本设置

### 5. 创建板块

```bash
cd /opt/Discussion/init
chmod +x create-categories.sh

# 编辑脚本中的 API 配置
# DISCOURSE_API_KEY 需要从后台获取
# DISCOURSE_URL 改为你的域名

./create-categories.sh
```

或者手动在管理后台创建板块（推荐）。

## 管理命令

### systemctl 命令

```bash
# 启动服务
sudo systemctl start discourse
sudo systemctl start nginx

# 停止服务
sudo systemctl stop discourse
sudo systemctl stop nginx

# 重启服务
sudo systemctl restart discourse
sudo systemctl restart nginx

# 查看状态
sudo systemctl status discourse
sudo systemctl status nginx

# 查看日志
sudo journalctl -u discourse -f
sudo tail -f /var/log/nginx/access.log
```

### 管理脚本

```bash
# 启动
sudo ./ctl.sh start

# 停止
sudo ./ctl.sh stop

# 重启
sudo ./ctl.sh restart

# 状态
sudo ./ctl.sh status

# 日志
sudo ./ctl.sh logs
```

## 配置说明

### 邮件服务配置

邮件服务是必需的，用于发送注册验证、通知等。编辑配置文件：

```bash
sudo vim /var/www/discourse/config/discourse.conf
```

配置示例：

```ini
# 邮件服务
smtp_address = smtp.example.com
smtp_port = 587
smtp_user_name = your-username
smtp_password = your-password
smtp_domain = example.com

# 或者使用 Gmail
smtp_address = smtp.gmail.com
smtp_port = 587
smtp_user_name = your-email@gmail.com
smtp_password = your-app-password
```

配置完成后重启服务：

```bash
sudo systemctl restart discourse
```

### HTTPS 配置（生产环境）

1. 安装 Certbot：

```bash
sudo apt install certbot python3-certbot-nginx -y
```

2. 获取 SSL 证书：

```bash
sudo certbot --nginx -d your-domain.com
```

3. 自动续期测试：

```bash
sudo certbot renew --dry-run
```

### 修改域名

```bash
sudo vim /var/www/discourse/config/discourse.conf
```

修改 `hostname` 为新域名，然后重启：

```bash
sudo systemctl restart discourse
sudo systemctl restart nginx
```

## 板块说明

| 板块 | slug | 描述 |
|------|------|------|
| 开发调优 | dev-tuning | 开发技术分享、性能优化、代码技巧 |
| 国产替代 | china-alternatives | 国产软硬件替代方案、开源替代 |
| 资源荟萃 | resources | 优质资源、工具推荐、学习资料 |
| 前沿快讯 | news | 科技新闻、行业动态、技术趋势 |
| 闲聊灌水 | chat | 轻松话题、站长专区 |

### 创建板块（管理后台）

1. 访问 `/admin`
2. 左侧菜单点击 "Categories"（板块）
3. 点击 "New Category"（新建板块）
4. 填写名称、描述、选择颜色和图标
5. 保存

## 备份与恢复

### 自动备份

建议配置每日自动备份。编辑 crontab：

```bash
sudo crontab -e
```

添加以下行：

```0 2 * * * /opt/Discussion/scripts/backup.sh```

### 手动备份

```bash
# 备份数据库
sudo -u postgres pg_dump discourse > /backup/discourse_$(date +%Y%m%d).sql

# 备份上传文件
sudo tar -czf /backup/uploads_$(date +%Y%m%d).tar.gz /var/www/discourse/public/uploads

# 备份配置文件
sudo tar -czf /backup/config_$(date +%Y%m%d).tar.gz /var/www/discourse/config
```

### 恢复数据

```bash
# 停止服务
sudo systemctl stop discourse

# 恢复数据库
sudo -u postgres psql discourse < /backup/discourse_20240101.sql

# 恢复上传文件
sudo tar -xzf /backup/uploads_20240101.tar.gz -C /

# 启动服务
sudo systemctl start discourse
```

## 更新升级

### 手动更新 Discourse

```bash
cd /var/www/discourse

# 拉取最新代码
sudo -u discourse git pull

# 更新依赖
sudo -u discourse bundle install
sudo -u discourse yarn install

# 编译资源
sudo -u discourse bundle exec rake assets:precompile

# 重启服务
sudo systemctl restart discourse
```

## 故障排查

### 服务启动失败

```bash
# 查看详细错误日志
sudo journalctl -u discourse -n 100

# 常见问题：数据库连接
sudo -u postgres psql -h localhost discourse
```

### 502 错误

通常是 Discourse 服务未启动：

```bash
sudo systemctl status discourse
sudo systemctl restart discourse
```

### 邮件发送失败

检查 SMTP 配置是否正确：

```bash
# 测试邮件发送
sudo -u discourse bundle exec rake test:email
```

### 数据库连接失败

```bash
# 检查 PostgreSQL 状态
sudo systemctl status postgresql

# 检查数据库连接
sudo -u discourse psql -h localhost -d discourse
```

### 搜索功能不工作

重建搜索索引：

```bash
cd /var/www/discourse
sudo -u discourse bundle exec rake search:rebuild
```

## 安全设置

### 防火墙配置

```bash
# 安装防火墙
sudo apt install ufw -y

# 配置规则
sudo ufw allow 22    # SSH
sudo ufw allow 80    # HTTP
sudo ufw allow 443   # HTTPS

# 启用防火墙
sudo ufw enable
```

### 限制管理后台 IP

在 Nginx 配置中添加：

```nginx
location /admin {
    allow 192.168.1.0/24;  # 允许的 IP
    deny all;

    proxy_pass http://127.0.0.1:3000;
}
```

### 定期更新

```bash
# 系统更新
sudo apt update && sudo apt upgrade -y

# Discourse 更新
cd /var/www/discourse
sudo -u discourse git pull
sudo systemctl restart discourse
```

## 目录结构

```
Discussion/
├── install.sh              # 安装脚本
├── ctl.sh                  # 管理脚本
├── README.md               # 使用说明
├── CLAUDE.md               # 代码规范
├── plan.md                 # 项目计划
├── config/
│   ├── nginx.conf          # Nginx 配置模板
│   └── site_settings.yml   # 站点设置模板
├── init/
│   ├── categories.yml      # 板块配置说明
│   └── create-categories.sh # 板块创建脚本
└── scripts/                # 辅助脚本（可自行创建）
    ├── backup.sh          # 备份脚本
    └── restore.sh         # 恢复脚本
```

## 常用命令速查

| 操作 | 命令 |
|------|------|
| 启动服务 | `sudo systemctl start discourse` |
| 停止服务 | `sudo systemctl stop discourse` |
| 重启服务 | `sudo systemctl restart discourse` |
| 查看状态 | `sudo systemctl status discourse` |
| 查看日志 | `sudo journalctl -u discourse -f` |
| 重载 Nginx | `sudo systemctl reload nginx` |
| 测试 Nginx | `sudo nginx -t` |
| 连接数据库 | `sudo -u postgres psql discourse` |
| 重建搜索 | `sudo -u discourse bundle exec rake search:rebuild` |
| 清理缓存 | `sudo -u discourse bundle exec rake cache:clear` |

## 相关链接

- Discourse 官方文档：https://docs.discourse.org
- Discourse 社区：https://meta.discourse.org
- Discourse GitHub：https://github.com/discourse/discourse

## 许可证

MIT License
