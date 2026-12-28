#!/bin/bash
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part1.sh
# Description: OpenWrt DIY script part 1 (Before Update feeds)
#
# Copyright (c) 2019-2024 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#

# Uncomment a feed source
#sed -i 's/^#\(.*helloworld\)/\1/' feeds.conf.default

# Add a feed source
#echo 'src-git helloworld https://github.com/fw876/helloworld' >>feeds.conf.default
#echo 'src-git passwall https://github.com/xiaorouji/openwrt-passwall' >>feeds.conf.default

echo "--------------------------start diy-part1.sh------------------------------------------"

# git checkout e068a28546d257892b4e3be49e9290ff62da13a3
git log -n 5 --oneline

# 注释掉 helloworld 源，防止拉取 SSR Plus+
sed -i '/helloworld/s/^/#/' feeds.conf.default

sed -i '1i src-git passwall_packages https://github.com/Openwrt-Passwall/openwrt-passwall-packages.git;main' feeds.conf.default
sed -i '2i src-git passwall2 https://github.com/Openwrt-Passwall/openwrt-passwall2.git;main' feeds.conf.default
echo 'src-git istore https://github.com/linkease/istore;main' >> feeds.conf.default
sed -i -E '/^[[:space:]]*src-git[[:space:]]+video[[:space:]]/s/^/#/' feeds.conf.default

sed -i -e '/IMAGE\/rootfs\.img\(\.gz\)\? :=/s/ | pad-to \$(ROOTFS_PARTSIZE)//' target/linux/x86/image/Makefile


