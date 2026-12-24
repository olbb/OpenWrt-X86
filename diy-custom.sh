#./scripts/feeds uninstall ddns-go  smartdns luci-app-ddns-go luci-app-smartdns
rm -rf feeds/luci/applications/luci-app-ddns-go feeds/luci/applications/luci-app-passwall feeds/luci/applications/luci-app-smartdns 
rm -rf feeds/packages/net/alist feeds/packages/net/ddns-go feeds/packages/net/smartdns
rm -rf feeds/passwall_packages/smartdns

echo "--------------------------------------start clone---------------------------------"
pwd
git clone https://github.com/pymumu/openwrt-smartdns.git feeds/packages/net/smartdns/
git clone https://github.com/pymumu/luci-app-smartdns.git feeds/luci/applications/luci-app-smartdns/
SMARTDNS_MAKEFILE="feeds/packages/net/smartdns/Makefile"

if [ -f "$SMARTDNS_MAKEFILE" ]; then
    sed -i \
        's/$(RUST_ARCH_DEPENDS)/$(RUST_PKG_DEPENDS)/g' \
        "$SMARTDNS_MAKEFILE"

    sed -i \
        's/CC=$(TARGET_CC)/CC="$(TARGET_CC)"/g' \
        "$SMARTDNS_MAKEFILE"
fi
echo "========== SmartDNS Makefile =========="
sed -n '1,240p' feeds/packages/net/smartdns/Makefile

echo "========== SmartDNS feed dump error =========="
if [ -f logs/feeds/packages/net/smartdns/dump.txt ]; then
    cat logs/feeds/packages/net/smartdns/dump.txt
else
    echo "dump.txt not found"
fi

echo "========== SmartDNS dependencies =========="
grep -nE 'rust|PKG_BUILD_DEPENDS|DEPENDS|include' \
    feeds/packages/net/smartdns/Makefile || true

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

grep -n 'DEPENDS:=' "$MAKEFILE"

# 克隆新版 AdGuardHome LuCI 插件
git clone https://github.com/w9315273/luci-app-adguardhome.git \
    package/luci-app-adguardhome-tk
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

./scripts/feeds update -i
