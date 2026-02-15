#!/bin/bash

# 检查是否以root权限运行
if [ "$EUID" -ne 0 ]; then
    echo "请使用root权限运行此脚本 (sudo $0)"
    exit 1
fi

# 提示用户输入网卡名称
read -p "请输入dummy网卡名称 (例如: dummy0): " INTERFACE_NAME
INTERFACE_NAME=${INTERFACE_NAME:-dummy0}

# 提示用户输入IPv4地址
read -p "请输入IPv4地址 (例如: 192.168.100.1/24): " IPV4_ADDR
if [ -z "$IPV4_ADDR" ]; then
    echo "错误: IPv4地址不能为空"
    exit 1
fi

# 提示用户输入IPv6地址
read -p "请输入IPv6地址 (例如: fd00::1/64): " IPV6_ADDR
if [ -z "$IPV6_ADDR" ]; then
    echo "错误: IPv6地址不能为空"
    exit 1
fi

echo "=========================================="
echo "配置信息:"
echo "网卡名称: $INTERFACE_NAME"
echo "IPv4地址: $IPV4_ADDR"
echo "IPv6地址: $IPV6_ADDR"
echo "=========================================="
read -p "确认配置? (y/n): " CONFIRM
if [ "$CONFIRM" != "y" ]; then
    echo "已取消"
    exit 0
fi

# 加载dummy模块
echo "加载dummy内核模块..."
modprobe dummy

# 创建dummy网卡
echo "创建dummy网卡 $INTERFACE_NAME..."
ip link add $INTERFACE_NAME type dummy

# 添加IPv4地址
echo "配置IPv4地址..."
ip addr add $IPV4_ADDR dev $INTERFACE_NAME

# 添加IPv6地址
echo "配置IPv6地址..."
ip addr add $IPV6_ADDR dev $INTERFACE_NAME

# 启动网卡
echo "启动网卡..."
ip link set $INTERFACE_NAME up

# 验证配置
echo ""
echo "当前网卡状态:"
ip addr show $INTERFACE_NAME

# 设置开机自启 - 创建systemd服务
echo ""
echo "创建systemd服务以实现开机自启..."

SERVICE_FILE="/etc/systemd/system/${INTERFACE_NAME}.service"
cat > $SERVICE_FILE <<EOF
[Unit]
Description=Setup $INTERFACE_NAME dummy interface
After=network.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/bash -c 'modprobe dummy && ip link add $INTERFACE_NAME type dummy && ip addr add $IPV4_ADDR dev $INTERFACE_NAME && ip addr add $IPV6_ADDR dev $INTERFACE_NAME && ip link set $INTERFACE_NAME up'
ExecStop=/bin/bash -c 'ip link delete $INTERFACE_NAME'

[Install]
WantedBy=multi-user.target
EOF

# 重载systemd配置
systemctl daemon-reload

# 启用服务
systemctl enable ${INTERFACE_NAME}.service

echo ""
echo "=========================================="
echo "配置完成!"
echo "=========================================="
echo "网卡 $INTERFACE_NAME 已创建并启动"
echo "systemd服务已创建: ${INTERFACE_NAME}.service"
echo ""
echo "常用命令:"
echo "  查看网卡状态: ip addr show $INTERFACE_NAME"
echo "  查看服务状态: systemctl status ${INTERFACE_NAME}.service"
echo "  停止服务: systemctl stop ${INTERFACE_NAME}.service"
echo "  禁用开机自启: systemctl disable ${INTERFACE_NAME}.service"
echo "  删除网卡: ip link delete $INTERFACE_NAME"
