#!/bin/bash

# Discourse 板块自动创建脚本
# 使用 Discourse API 自动创建板块

set -e

# 配置
API_KEY="${DISCOURSE_API_KEY:-your-api-key}"
API_USER="${DISCOURSE_API_USER:-system}"
BASE_URL="${DISCOURSE_URL:-http://localhost}"

# 颜色定义
declare -A COLORS=(
    ["dev-tuning"]="#3b82f6"
    ["china-alternatives"]="#10b981"
    ["resources"]="#f59e0b"
    ["news"]="#ef4444"
    ["chat"]="#8b5cf6"
)

# 图标定义
declare -A ICONS=(
    ["dev-tuning"]="code"
    ["china-alternatives"]="leaf"
    ["resources"]="book"
    ["news"]="newspaper"
    ["chat"]="comments"
)

# 板块数据
declare -A DESCRIPTIONS=(
    ["dev-tuning"]="开发技术分享、性能优化、代码技巧"
    ["china-alternatives"]="国产软硬件替代方案、开源替代"
    ["resources"]="优质资源、工具推荐、学习资料"
    ["news"]="科技新闻、行业动态、技术趋势"
    ["chat"]="轻松话题、站长专区"
)

# 创建板块
create_category() {
    local name=$1
    local slug=$2
    local color=$3
    local icon=$4
    local description=$5

    echo "创建板块: $name"

    # 检查板块是否已存在
    response=$(curl -s -o /dev/null -w "%{http_code}" \
        -H "Api-Key: $API_KEY" \
        -H "Api-Username: $API_USER" \
        "$BASE_URL/categories/$slug.json")

    if [ "$response" = "200" ]; then
        echo "  板块已存在，跳过"
        return
    fi

    # 创建板块
    curl -X POST \
        -H "Api-Key: $API_KEY" \
        -H "Api-Username: $API_USER" \
        -H "Content-Type: application/json" \
        -d "{
            \"name\": \"$name\",
            \"slug\": \"$slug\",
            \"color\": \"$color\",
            \"text_color\": \"ffffff\",
            \"description\": \"$description\",
            \"icon\": \"$icon\"
        }" \
        "$BASE_URL/categories.json"

    echo "  板块创建完成"
}

# 主函数
main() {
    echo "开始创建板块..."

    create_category "开发调优" "dev-tuning" "${COLORS[dev-tuning]}" "${ICONS[dev-tuning]}" "${DESCRIPTIONS[dev-tuning]}"
    create_category "国产替代" "china-alternatives" "${COLORS[china-alternatives]}" "${ICONS[china-alternatives]}" "${DESCRIPTIONS[china-alternatives]}"
    create_category "资源荟萃" "resources" "${COLORS[resources]}" "${ICONS[resources]}" "${DESCRIPTIONS[resources]}"
    create_category "前沿快讯" "news" "${COLORS[news]}" "${ICONS[news]}" "${DESCRIPTIONS[news]}"
    create_category "闲聊灌水" "chat" "${COLORS[chat]}" "${ICONS[chat]}" "${DESCRIPTIONS[chat]}"

    echo "所有板块创建完成!"
}

main "$@"
