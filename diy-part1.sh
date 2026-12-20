#!/bin/bash
#
# diy-part1.sh — RTL9617C：仅集成 OpenClash + AdGuard Home Lite
#

set -o pipefail

echo "=========================================="
echo "拉取可选插件 (diy-part1.sh - RTL9617C)"
echo "=========================================="

# 修复 crysister/rtl9617c-immortalwrt 上游 image/Makefile 中的包名拼写错误
IMG_MK="target/linux/rtl9617c/image/Makefile"
if [ -f "$IMG_MK" ] && grep -qw 'conntrack-tools' "$IMG_MK"; then
  sed -i 's/\bconntrack-tools\b/conntrack/g' "$IMG_MK"
  echo "✅ 已修正 $IMG_MK 中的 conntrack-tools -> conntrack"
fi

PKG_DIR="package/custom"
mkdir -p "$PKG_DIR"

clone() {  # clone <url> <dir> [branch]
  local url="$1" dir="$2" br="$3"
  [ -d "$dir" ] && { echo "已存在，跳过: $dir"; return 0; }
  echo "--- git clone $url -> $dir ---"
  if [ -n "$br" ]; then
    git clone --depth 1 -b "$br" "$url" "$dir" 2>&1 | tail -3
  else
    git clone --depth 1 "$url" "$dir" 2>&1 | tail -3
  fi
  if [ -d "$dir" ]; then
    echo "✅ 克隆成功: $dir"
    return 0
  fi
  echo "::error::克隆失败: $url"
  return 1
}

# ---------------------------------------------------------
# 插件开关
# ---------------------------------------------------------
ADD_OPENCLASH=true
ADD_ADGUARDHOME_LITE=true

# ---------------------------------------------------------
# OpenClash（vernesong/OpenClash）
# 仓库结构：根目录下有 luci-app-openclash/，需挪到 package/custom
# ---------------------------------------------------------
if [ "$ADD_OPENCLASH" = "true" ]; then
  echo "::warning::OpenClash 依赖 bash/ruby/ruby-yaml 等，编译时间会明显变长"
  if clone https://github.com/vernesong/OpenClash "$PKG_DIR/OpenClash" master; then
    rm -rf "$PKG_DIR/luci-app-openclash"
    mv "$PKG_DIR/OpenClash/luci-app-openclash" "$PKG_DIR/luci-app-openclash"
    rm -rf "$PKG_DIR/OpenClash"
    if [ ! -f "$PKG_DIR/luci-app-openclash/Makefile" ]; then
      echo "::error::luci-app-openclash/Makefile 不存在"
      exit 1
    fi
    echo "✅ 已就绪: luci-app-openclash"
  else
    echo "::error::OpenClash 拉取失败"
    exit 1
  fi
fi

# ---------------------------------------------------------
# AdGuard Home Lite（Ozero-top/luci-app-adguardhome-lite）
# 源码在 src/luci-app-adguardhome-lite/，需拷到 package/custom
# ---------------------------------------------------------
if [ "$ADD_ADGUARDHOME_LITE" = "true" ]; then
  AGH_TMP="$(mktemp -d)/agh-lite"
  if clone https://github.com/Ozero-top/luci-app-adguardhome-lite "$AGH_TMP" main \
     && [ -f "$AGH_TMP/src/luci-app-adguardhome-lite/Makefile" ]; then
    rm -rf "$PKG_DIR/luci-app-adguardhome-lite"
    cp -r "$AGH_TMP/src/luci-app-adguardhome-lite" "$PKG_DIR/luci-app-adguardhome-lite"
    # VERSION 文件与 Makefile 同目录，必须一起拷贝
    if [ -f "$AGH_TMP/src/luci-app-adguardhome-lite/VERSION" ]; then
      cp -f "$AGH_TMP/src/luci-app-adguardhome-lite/VERSION" \
            "$PKG_DIR/luci-app-adguardhome-lite/VERSION"
    fi
    echo "✅ 已就绪: luci-app-adguardhome-lite"
  else
    echo "::error::luci-app-adguardhome-lite 拉取失败或目录结构变化"
    rm -rf "$AGH_TMP"
    exit 1
  fi
  rm -rf "$AGH_TMP"
fi

# ---------------------------------------------------------
# 校验
# ---------------------------------------------------------
if [ "$ADD_OPENCLASH" = "true" ] && [ ! -f "$PKG_DIR/luci-app-openclash/Makefile" ]; then
  echo "::error::luci-app-openclash 未拉到"
  exit 1
fi
if [ "$ADD_ADGUARDHOME_LITE" = "true" ] && [ ! -f "$PKG_DIR/luci-app-adguardhome-lite/Makefile" ]; then
  echo "::error::luci-app-adguardhome-lite 未拉到"
  exit 1
fi

echo "=========================================="
echo "diy-part1.sh 完成"
echo "=========================================="
