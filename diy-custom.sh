#./scripts/feeds uninstall ddns-go  smartdns luci-app-ddns-go luci-app-smartdns 
rm -rf feeds/luci/applications/luci-app-ddns-go feeds/luci/applications/luci-app-passwall feeds/luci/applications/luci-app-smartdns 
rm -rf feeds/packages/net/alist feeds/packages/net/ddns-go feeds/packages/net/smartdns
rm -rf feeds/passwall_packages/smartdns
rm -rf feeds/luci/applications/luci-app-adguardhome
rm -f feeds/luci.tmp/info/.packageinfo-applications_luci-app-adguardhome
rm -rf package/feeds/luci/luci-app-adguardhome
./scripts/feeds update -i luci

echo "--------------------------------------start clone---------------------------------"
pwd

# Clone SmartDNS
git clone https://github.com/pymumu/openwrt-smartdns.git \
    feeds/packages/net/smartdns/

# Clone LuCI SmartDNS
git clone https://github.com/pymumu/luci-app-smartdns.git \
    feeds/luci/applications/luci-app-smartdns/

# 适配 ImmortalWrt master 的 Rust 构建体系
SMARTDNS_MAKEFILE="feeds/packages/net/smartdns/Makefile"

echo "========== Patch SmartDNS Makefile =========="

# 删除已经废弃的 rust/host 构建依赖
sed -i \
    '/^PKG_BUILD_DEPENDS:=PACKAGE_smartdns-ui:rust\/host$/d' \
    "$SMARTDNS_MAKEFILE"

# 使用 ImmortalWrt 核心提供的 Rust 构建宏
sed -i \
    's|include $(TOPDIR)/feeds/packages/lang/rust/rust-package.mk|include $(INCLUDE_DIR)/rust-package.mk|' \
    "$SMARTDNS_MAKEFILE"

# smartdns-ui 使用动态 Rust 标准库，声明运行时依赖
sed -i \
    's|DEPENDS:=+smartdns $(RUST_ARCH_DEPENDS)|DEPENDS:=+smartdns +libstd-rust $(RUST_ARCH_DEPENDS)|' \
    "$SMARTDNS_MAKEFILE"

echo "========== Verify SmartDNS UI dependencies =========="
grep -n -A4 'define Package/smartdns-ui$' "$SMARTDNS_MAKEFILE"

# 检查修改结果
echo "========== SmartDNS Makefile =========="
sed -n '1,240p' "$SMARTDNS_MAKEFILE"

echo "========== SmartDNS Rust dependencies =========="
grep -nE 'rust|PKG_BUILD_DEPENDS|DEPENDS|include' \
    "$SMARTDNS_MAKEFILE" || true

# 确认 Rust 构建宏存在
if [ ! -f include/rust-package.mk ]; then
    echo "ERROR: include/rust-package.mk not found"
    exit 1
fi

# 确认旧依赖已经删除
if grep -q 'rust/host' "$SMARTDNS_MAKEFILE"; then
    echo "ERROR: obsolete rust/host dependency still exists"
    exit 1
fi

echo "========== SmartDNS feed dump error =========="
if [ -f logs/feeds/packages/net/smartdns/dump.txt ]; then
    cat logs/feeds/packages/net/smartdns/dump.txt
else
    echo "dump.txt not found"
fi


rm -rf package/mosdns
git clone --depth=1 -b v5 \
    https://github.com/sbwml/luci-app-mosdns.git \
    package/mosdns

git clone https://github.com/sirpdboy/luci-app-ddns-go.git package/ddns-go
git clone https://github.com/sbwml/luci-app-openlist2 package/openlist2

git clone https://github.com/w9315273/openwrt-traffic-stats.git package/openwrt-traffic-stats
MAKEFILE="package/openwrt-traffic-stats/openwrt/traffic-stats/Makefile"
test -f "$MAKEFILE" || { echo "[traffic-stats-patch] ERROR: Makefile not found: $MAKEFILE" >&2; exit 1; }

if grep -q 'python3-urllib' "$MAKEFILE"; then
  echo "[traffic-stats-patch] SKIP: python3-urllib already present in $MAKEFILE"
else
  cp -p "$MAKEFILE" "$MAKEFILE.orig"
  sed -i '/^  DEPENDS:=/s/+python3-uuid/+python3-urllib +python3-uuid/' "$MAKEFILE"
  echo "[traffic-stats-patch] APPLIED: added +python3-urllib to $MAKEFILE"
  diff -u "$MAKEFILE.orig" "$MAKEFILE" || true
  rm -f "$MAKEFILE.orig"
fi

# 适配 ImmortalWrt master 的 Rust 构建体系
sed -i '/^[[:space:]]*PKG_BUILD_DEPENDS:=rust\/host$/d' "$MAKEFILE"
sed -i 's|$(TOPDIR)/feeds/packages/lang/rust/rust-package.mk|$(INCLUDE_DIR)/rust-package.mk|' "$MAKEFILE"

# 去掉 --offline，保留 --locked
echo "===== Check --offline before patch ====="
grep -n -- '--offline' "$MAKEFILE" include/rust-package.mk || echo "(none)"

sed -i 's/--offline//g' "$MAKEFILE" include/rust-package.mk

echo "===== Check --offline after patch ====="
if grep -n -- '--offline' "$MAKEFILE" include/rust-package.mk; then
  echo "ERROR: --offline still exists after patch" >&2
  exit 1
else
  echo "OK: --offline removed"
fi
grep -nE 'DEPENDS:=|PKG_BUILD_DEPENDS:=|rust-package\.mk' "$MAKEFILE"

# 克隆新版 AdGuardHome LuCI 插件（主包名为 luci-app-adguardhome-tk）
rm -rf package/luci-app-adguardhome-tk
git clone --depth=1 https://github.com/w9315273/luci-app-adguardhome.git \
    package/luci-app-adguardhome-tk
test -f package/luci-app-adguardhome-tk/Makefile || { echo "ERROR: luci-app-adguardhome-tk Makefile not found" >&2; exit 1; }
git clone https://github.com/w9315273/luci-app-pulse.git package/luci-app-pulse

rm -rf /tmp/dockerman
rm -rf feeds/luci/applications/luci-app-dockerman*
rm -rf package/feeds/luci/luci-app-dockerman*
rm -rf package/luci-app-dockerman* package/luci-lib-docker

git clone https://github.com/lisaac/luci-lib-docker.git package/luci-lib-docker
git clone https://github.com/lisaac/luci-app-dockerman.git /tmp/dockerman
mv /tmp/dockerman/applications/luci-app-dockerman/ feeds/luci/applications/luci-app-dockerman
rm -rf /tmp/dockerman

sed -i 's/^PKG_VERSION:=v/PKG_VERSION:=/' \
  package/luci-lib-docker/collections/luci-lib-docker/Makefile
sed -i 's/^PKG_VERSION:=v/PKG_VERSION:=/' \
  feeds/luci/applications/luci-app-dockerman/Makefile


ls package

echo "-------------------------------------end clone--------------------------------------"

# 针对 grub 编译极慢的压榨优化
if [ -d "package/boot/grub2" ]; then
    # 修改 grub 的 Makefile，在配置中加上禁用不需要的组件，减少无意义的串行编译
    sed -i 's/--disable-werror/--disable-werror --disable-efiemu --disable-grub-emu-usb --disable-nls/g' package/boot/grub2/Makefile
    echo "---------------------------------------- set grub2 finished-----------------------------------------------------"
    # cat package/boot/grub2/Makefile
fi

#./scripts/feeds update -i
