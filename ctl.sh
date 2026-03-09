#!/bin/bash

# Discussion 管理脚本

case "$1" in
    start)
        systemctl start discourse
        systemctl start nginx
        echo "Discussion 已启动"
        ;;
    stop)
        systemctl stop discourse
        systemctl stop nginx
        echo "Discussion 已停止"
        ;;
    restart)
        systemctl restart discourse
        systemctl restart nginx
        echo "Discussion 已重启"
        ;;
    status)
        systemctl status discourse --no-pager
        ;;
    logs)
        tail -f /var/www/discourse/log/production.log
        ;;
    *)
        echo "用法: $0 {start|stop|restart|status|logs}"
        ;;
esac
