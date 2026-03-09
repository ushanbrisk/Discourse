#!/bin/bash

# Discussion 直接安装脚本
# 支持 Ubuntu 20.04/22.04, Debian 11+
# 使用方法: sudo ./install.sh

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 配置
INSTALL_DIR="/var/www/discourse"
DISCOURSE_USER="discourse"
DOMAIN="discussion.local"
SMTP_ADDRESS="smtp.example.com"
SMTP_PORT="587"
SMTP_USER="user@example.com"
SMTP_PASSWORD="password"

# 显示标题
show_header() {
    echo -e "${BLUE}"
    echo "============================================"
    echo "     Discussion 安装向导"
    echo "============================================"
    echo -e "${NC}"
}

# 检查 root 权限
check_root() {
    if [ "$EUID" -ne 0 ]; then
        echo -e "${RED}请使用 root 用户运行此脚本:${NC}"
        echo "sudo $0"
        exit 1
    fi
}

# 检查系统
check_system() {
    echo -e "${YELLOW}[1/6] 检查系统要求...${NC}"

    # 检查操作系统
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        if [ "$ID" != "ubuntu" ] && [ "$ID" != "debian" ]; then
            echo -e "${YELLOW}警告: 此脚本主要支持 Ubuntu/Debian${NC}"
        fi
    fi

    # 检查内存
    TOTAL_MEM=$(free -m | awk '/^Mem:/{print $2}')
    if [ "$TOTAL_MEM" -lt 2048 ]; then
        echo -e "${RED}错误: 至少需要 2GB 内存，当前: ${TOTAL_MEM}MB${NC}"
        exit 1
    fi

    # 检查磁盘空间 (至少 10GB)
    AVAILABLE=$(df -BG / | awk 'NR==2 {print $4}' | tr -d 'G')
    if [ "$AVAILABLE" -lt 10 ]; then
        echo -e "${RED}错误: 至少需要 10GB 可用空间，当前: ${AVAILABLE}GB${NC}"
        exit 1
    fi

    echo -e "${GREEN}系统检查通过${NC}"
}

# 安装依赖
install_dependencies() {
    echo -e "${YELLOW}[2/6] 安装系统依赖...${NC}"

    export DEBIAN_FRONTEND=noninteractive

    # 更新源
    apt-get update -y

    # 安装基础依赖
    apt-get install -y \
        build-essential \
        git \
        curl \
        wget \
        vim \
        vim-common \
        sudo \
        rsync \
        ca-certificates \
        unzip \
        net-tools \
        cron \
        logrotate

    # 安装 PostgreSQL
    echo -e "${YELLOW}安装 PostgreSQL...${NC}"
    apt-get install -y postgresql-14 postgresql-contrib-14

    # 安装 Redis
    echo -e "${YELLOW}安装 Redis...${NC}"
    apt-get install -y redis-server

    # 安装 Ruby
    echo -e "${YELLOW}安装 Ruby...${NC}"
    apt-get install -y ruby-full ruby-dev

    # 安装 Node.js
    echo -e "${YELLOW}安装 Node.js...${NC}"
    curl -fsSL https://deb.nodesource.com/setup_18.x | bash -
    apt-get install -y nodejs

    # 安装 Yarn
    echo -e "${YELLOW}安装 Yarn...${NC}"
    curl -sS https://dl.yarnpkg.com/debian/pubkey.gpg | apt-key add -
    echo "deb https://dl.yarnpkg.com/debian/ stable main" | tee /etc/apt/sources.list.d/yarn.list
    apt-get update -y
    apt-get install -y yarn

    # 安装 imagemagick
    apt-get install -y imagemagick

    echo -e "${GREEN}依赖安装完成${NC}"
}

# 配置数据库
setup_database() {
    echo -e "${YELLOW}[3/6] 配置数据库...${NC}"

    # 启动 PostgreSQL
    systemctl enable postgresql
    systemctl start postgresql

    # 创建数据库用户
    su - postgres -c "psql -c \"CREATE USER discourse WITH PASSWORD 'discourse_password' CREATEDB;\"" 2>/dev/null || true
    su - postgres -c "psql -c \"ALTER USER discourse CREATEDB;\"" 2>/dev/null || true

    # 创建数据库
    su - postgres -c "psql -c \"CREATE DATABASE discourse OWNER discourse;\"" 2>/dev/null || true

    # 配置 PostgreSQL
    cat > /etc/postgresql/14/main/conf.d/discourse.conf << 'EOF'
# Discourse 配置
shared_buffers = 256MB
work_mem = 16MB
effective_cache_size = 512MB
maintenance_work_mem = 128MB
random_page_cost = 1.1
EOF

    systemctl restart postgresql

    echo -e "${GREEN}数据库配置完成${NC}"
}

# 配置 Redis
setup_redis() {
    echo -e "${YELLOW}[4/6] 配置 Redis...${NC}"

    systemctl enable redis-server
    systemctl start redis-server

    echo -e "${GREEN}Redis 配置完成${NC}"
}

# 安装 Discourse
install_discourse() {
    echo -e "${YELLOW}[5/6] 安装 Discourse...${NC}"

    # 创建用户
    id -u $DISCOURSE_USER &>/dev/null || useradd -m -s /bin/bash $DISCOURSE_USER

    # 创建安装目录
    mkdir -p $INSTALL_DIR
    cd $INSTALL_DIR

    # 克隆 Discourse
    if [ ! -d .git ]; then
        git clone https://github.com/discourse/discourse.git .
    fi

    # 创建 discourse.conf
    cat > $INSTALL_DIR/config/discourse.conf << EOF
# Discourse 配置文件
db_host = localhost
db_port = 5432
db_name = discourse
db_username = discourse
db_password = discourse_password

redis_host = localhost
redis_port = 6379

hostname = $DOMAIN
force_https = false

smtp_address = $SMTP_ADDRESS
smtp_port = $SMTP_PORT
smtp_user_name = $SMTP_USER
smtp_password = $SMTP_PASSWORD
EOF

    # 设置权限
    chown -R $DISCOURSE_USER:$DISCOURSE_USER $INSTALL_DIR

    # 安装 Ruby 依赖
    su - $DISCOURSE_USER -c "cd $INSTALL_DIR && bundle install"

    # 安装 Node 依赖
    su - $DISCOURSE_USER -c "cd $INSTALL_DIR && yarn install"

    # 编译 assets
    su - $DISCOURSE_USER -c "cd $INSTALL_DIR && bundle exec rake assets:precompile"

    echo -e "${GREEN}Discourse 安装完成${NC}"
}

# 配置 Unicorn/ Puma
setup_app_server() {
    echo -e "${YELLOW}[6/6] 配置应用服务器...${NC}"

    # 配置 systemd 服务
    cat > /etc/systemd/system/discourse.service << EOF
[Unit]
Description=Discourse Forum
After=network.target postgresql.service redis.service

[Service]
Type=simple
User=$DISCOURSE_USER
WorkingDirectory=$INSTALL_DIR
ExecStart=/usr/bin/bundle exec rails server -b 0.0.0.0:3000
TimeoutStopSec=120
Restart=always

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    systemctl enable discourse

    echo -e "${GREEN}服务配置完成${NC}"
}

# 安装 Nginx
install_nginx() {
    echo -e "${YELLOW}安装 Nginx...${NC}"

    apt-get install -y nginx

    # 配置 Nginx
    cat > /etc/nginx/sites-available/discourse << EOF
upstream discourse_app {
    server 127.0.0.1:3000;
}

server {
    listen 80;
    server_name $DOMAIN;

    root $INSTALL_DIR/public;

    client_max_body_size 10m;

    location / {
        proxy_pass http://discourse_app;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;

        # WebSocket 支持
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
    }

    location /uploads {
        proxy_pass http://discourse_app;
    }
}
EOF

    ln -sf /etc/nginx/sites-available/discourse /etc/nginx/sites-enabled/
    nginx -t

    systemctl enable nginx
    systemctl restart nginx

    echo -e "${GREEN}Nginx 配置完成${NC}"
}

# 显示完成信息
show_complete() {
    echo ""
    echo -e "${GREEN}============================================${NC}"
    echo -e "${GREEN}  Discussion 安装完成!${NC}"
    echo -e "${GREEN}============================================${NC}"
    echo ""
    echo "访问地址: http://$DOMAIN"
    echo ""
    echo "后续步骤:"
    echo "1. 访问 http://$DOMAIN 完成管理员账户创建"
    echo "2. 进入管理后台创建板块"
    echo ""
    echo "常用命令:"
    echo "  systemctl start discourse   # 启动"
    echo "  systemctl stop discourse    # 停止"
    echo "  systemctl restart discourse # 重启"
    echo "  tail -f $INSTALL_DIR/log/production.log  # 查看日志"
    echo ""
}

# 主函数
main() {
    show_header
    check_root
    check_system
    install_dependencies
    setup_database
    setup_redis
    install_discourse
    setup_app_server
    install_nginx
    show_complete
}

main "$@"
