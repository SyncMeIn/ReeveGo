#!/usr/bin/env bash
# Reeve-Go Linux 一句话交互式安装 / 升级 / 卸载脚本
# 设计文档：docs/6.11-Linux一句话交互式一键安装脚本设计方案.md
# 托管仓库：https://github.com/SyncMeIn/ReeveGo
#
# 一句话安装命令：
#   url=https://raw.githubusercontent.com/SyncMeIn/ReeveGo/main/scripts/install-reevego.sh;if [ -f /usr/bin/curl ];then curl -fsSL -o install_reevego.sh "$url";else wget -qO install_reevego.sh "$url";fi;bash install_reevego.sh

set -euo pipefail

REPO="SyncMeIn/ReeveGo"
MANIFEST_URL="https://github.com/${REPO}/releases/latest/download/manifest.json"
DOWNLOAD_BASE="https://github.com/${REPO}/releases/download"
SERVICE_NAME="reeve-go"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"
DEFAULT_MIRRORS=(
  "https://gh-proxy.com/"
  "https://ghproxy.net/"
)
# 可选：配置 Ed25519 发布公钥（格式：<key_id>:<base64_32byte_pubkey>），设置后强制对 sha256sums.txt.sig 执行离线验签（Fail-Closed）
PINNED_RELEASE_PUBKEY="${REEVEGO_RELEASE_PUBKEY:-}"

# CLI 参数状态
ARG_VERSION=""
ARG_MIRROR_ENABLED=0
ARG_MIRROR_PREFIX=""
ARG_ACTION="" # "" | upgrade | uninstall
NON_INTERACTIVE=0

# 运行期环境探测结果
OS_ID=""
OS_NAME=""
OS_FAMILY="" # rhel | debian
PKG_MGR=""   # dnf | yum | apt-get
NOLOGIN_BIN="/usr/sbin/nologin"
ARCH=""
ASSET_BASE=""
SYSTEMD_VER=0
HAS_TPM2=0
TMP_DIR=""

# 采集到的配置项（支持 --non-interactive 通过环境变量覆盖）
INSTALL_DIR="${REEVEGO_INSTALL_DIR:-/opt/reeve-go}"
INSTALL_BIN=""
DATA_DIR="${REEVEGO_DATA_DIR:-/var/lib/reeve-go}"
DOMAIN="${REEVEGO_DOMAIN:-}"
PORT="${REEVEGO_PORT:-8443}"
ALLOW_SELF_UPDATE="${REEVEGO_ALLOW_SELF_UPDATE:-y}"
ALLOW_PRIV_PORT=0
TLS_MODE="${REEVEGO_TLS_MODE:-1}" # 1=acme-dns01, 2=acme-direct, 3=self-signed, 4=behind-proxy
ACME_EMAIL="${REEVEGO_ACME_EMAIL:-}"
ACME_DNS="${REEVEGO_ACME_DNS:-}"
ACME_HTTP_ADDR="${REEVEGO_ACME_HTTP_ADDR:-}"
TRUSTED_PROXIES="${REEVEGO_TRUSTED_PROXIES:-127.0.0.1/32,::1/128}"
PEPPER_MODE="${REEVEGO_PEPPER_MODE:-auto}" # auto | systemd-creds | file | none
PEPPER_FILE="/etc/reeve-go/vault.pepper"
CRED_FILE="/etc/credstore.encrypted/vault.pepper"
ADMIN_USER="${REEVEGO_ADMIN_USER:-admin}"
ADMIN_PASS="${REEVEGO_ADMIN_PASS:-}"
ADMIN_PASS_GENERATED=0
OPEN_FIREWALL="${REEVEGO_OPEN_FIREWALL:-y}"

# 终端颜色
if [[ -t 1 ]]; then
  C_RED='\033[0;31m'
  C_GREEN='\033[0;32m'
  C_YELLOW='\033[1;33m'
  C_BLUE='\033[0;34m'
  C_CYAN='\033[0;36m'
  C_BOLD='\033[1m'
  C_RESET='\033[0m'
else
  C_RED=''; C_GREEN=''; C_YELLOW=''; C_BLUE=''; C_CYAN=''; C_BOLD=''; C_RESET=''
fi

info()    { printf "%b[INFO]%b %s\n" "$C_BLUE" "$C_RESET" "$*"; }
ok()      { printf "%b[OK]%b %s\n" "$C_GREEN" "$C_RESET" "$*"; }
warn()    { printf "%b[WARN]%b %s\n" "$C_YELLOW" "$C_RESET" "$*" >&2; }
err()     { printf "%b[ERROR]%b %s\n" "$C_RED" "$C_RESET" "$*" >&2; }
die()     { err "$*"; exit 1; }
section() { printf "\n%b==> %s%b\n" "${C_BOLD}${C_CYAN}" "$*" "$C_RESET"; }

cleanup() {
  if [[ -n "${TMP_DIR:-}" && -d "${TMP_DIR}" ]]; then
    rm -rf "${TMP_DIR}"
  fi
}
trap cleanup EXIT INT TERM

usage() {
  cat <<'EOF'
Reeve-Go Linux 一键安装 / 升级 / 卸载脚本

用法:
  bash install_reevego.sh [选项]

选项:
  --version <tag>       指定安装/升级版本（例如 v2026.1231.1900），默认最新 Release
  --mirror [prefix]     优先使用国内加速镜像下载产物（可选自定义前缀，如 https://gh-proxy.com/）
  --upgrade             原地升级二进制（保留现有配置与数据）
  --uninstall           卸载 Reeve-Go 服务（默认保留数据目录）
  --non-interactive     非交互模式（从 REEVEGO_* 环境变量读取配置）
  -h, --help            显示本帮助信息
EOF
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --version)
        [[ $# -ge 2 ]] || die "--version 需要指定版本号"
        ARG_VERSION="$2"
        shift 2
        ;;
      --mirror)
        ARG_MIRROR_ENABLED=1
        if [[ $# -ge 2 && "$2" != --* ]]; then
          ARG_MIRROR_PREFIX="${2%/}/"
          shift 2
        else
          shift
        fi
        ;;
      --upgrade)
        ARG_ACTION="upgrade"
        shift
        ;;
      --uninstall)
        ARG_ACTION="uninstall"
        shift
        ;;
      --non-interactive)
        NON_INTERACTIVE=1
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        if [[ -z "$ARG_VERSION" && "$1" == v* ]]; then
          ARG_VERSION="$1"
          shift
        else
          die "未知参数: $1（使用 --help 查看用法）"
        fi
        ;;
    esac
  done
}

# ---- 1. 环境自检 ----

check_root_and_systemd() {
  if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    die "请以 root 身份运行本脚本（例如：sudo bash $0）"
  fi
  if ! command -v systemctl >/dev/null 2>&1 || [[ ! -d /run/systemd/system ]]; then
    die "当前环境未运行 systemd（PID 1 不是 systemd）。若在容器内部署，请直接下载二进制手动启动。"
  fi
  local sv
  sv="$(systemctl --version 2>/dev/null | head -n1 | awk '{print $2}' | sed 's/[^0-9].*//')"
  SYSTEMD_VER="${sv:-0}"
  if [[ -c /dev/tpmrm0 || -c /dev/tpm0 ]]; then
    HAS_TPM2=1
  fi
}

detect_os_and_arch() {
  if [[ ! -f /etc/os-release ]]; then
    die "无法识别操作系统（缺少 /etc/os-release）"
  fi
  # shellcheck disable=SC1091
  source /etc/os-release
  OS_ID="${ID:-unknown}"
  OS_NAME="${PRETTY_NAME:-${NAME:-$OS_ID}}"
  local id_like="${ID_LIKE:-}"

  case "$OS_ID" in
    centos|opencloudos|alinux|aliyun|rhel|rocky|almalinux|anolis|ol|fedora)
      OS_FAMILY="rhel"
      ;;
    debian|ubuntu|deepin|uos|linuxmint|kali)
      OS_FAMILY="debian"
      ;;
    *)
      if [[ "$id_like" == *debian* || "$id_like" == *ubuntu* ]]; then
        OS_FAMILY="debian"
      elif [[ "$id_like" == *rhel* || "$id_like" == *centos* || "$id_like" == *fedora* ]]; then
        OS_FAMILY="rhel"
      else
        die "暂不支持的发行版: ${OS_NAME}（支持 CentOS / OpenCloudOS / Alibaba Cloud Linux / Debian / Ubuntu / Deepin）"
      fi
      ;;
  esac

  if [[ "$OS_FAMILY" == "rhel" ]]; then
    if command -v dnf >/dev/null 2>&1; then
      PKG_MGR="dnf"
    elif command -v yum >/dev/null 2>&1; then
      PKG_MGR="yum"
    else
      die "未找到 dnf 或 yum 包管理器"
    fi
  else
    command -v apt-get >/dev/null 2>&1 || die "未找到 apt-get 包管理器"
    PKG_MGR="apt-get"
  fi

  if [[ -x /usr/sbin/nologin ]]; then
    NOLOGIN_BIN="/usr/sbin/nologin"
  elif [[ -x /sbin/nologin ]]; then
    NOLOGIN_BIN="/sbin/nologin"
  else
    NOLOGIN_BIN="/bin/false"
  fi

  local machine
  machine="$(uname -m)"
  case "$machine" in
    x86_64|amd64)
      ARCH="amd64"
      ASSET_BASE="reeve-go-linux-amd64"
      ;;
    aarch64|arm64)
      ARCH="arm64"
      ASSET_BASE="reeve-go-linux-arm64"
      ;;
    *)
      die "暂不支持的 CPU 架构: ${machine}（仅支持 x86_64 / arm64）"
      ;;
  esac

  ok "系统识别完成: ${OS_NAME} (${OS_FAMILY}/${PKG_MGR}) | 架构: linux-${ARCH} | systemd: ${SYSTEMD_VER}"
}

ensure_dependencies() {
  local missing=()
  if ! command -v curl >/dev/null 2>&1 && ! command -v wget >/dev/null 2>&1; then
    missing+=("curl")
  fi
  if ! command -v xz >/dev/null 2>&1; then
    if [[ "$OS_FAMILY" == "debian" ]]; then
      missing+=("xz-utils")
    else
      missing+=("xz")
    fi
  fi
  if ! command -v openssl >/dev/null 2>&1; then
    missing+=("openssl")
  fi
  if ! command -v sha256sum >/dev/null 2>&1; then
    missing+=("coreutils")
  fi

  if [[ ${#missing[@]} -eq 0 ]]; then
    return 0
  fi

  info "正在安装必要依赖: ${missing[*]} ..."
  if [[ "$PKG_MGR" == "apt-get" ]]; then
    DEBIAN_FRONTEND=noninteractive apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ca-certificates "${missing[@]}"
  else
    "$PKG_MGR" install -y -q ca-certificates "${missing[@]}"
  fi
  ok "依赖安装完成"
}

# ---- 2. HTTP 下载、镜像回退与 SHA-256 强制校验 ----

http_get_file() {
  local url="$1"
  local out="$2"
  local timeout="${3:-30}"
  if command -v curl >/dev/null 2>&1; then
    curl -fL --connect-timeout 10 --max-time "$timeout" -sS -o "$out" "$url"
  else
    wget -q --timeout="$timeout" -O "$out" "$url"
  fi
}

http_get_file_progress() {
  local url="$1"
  local out="$2"
  if command -v curl >/dev/null 2>&1; then
    if [[ -t 1 ]]; then
      curl -fL --connect-timeout 15 --progress-bar -o "$out" "$url"
    else
      curl -fL --connect-timeout 15 -sS -o "$out" "$url"
    fi
  else
    wget --timeout=30 -O "$out" "$url"
  fi
}

build_candidate_urls() {
  local raw_url="$1"
  local urls=()
  if [[ "$ARG_MIRROR_ENABLED" -eq 1 ]]; then
    if [[ -n "$ARG_MIRROR_PREFIX" ]]; then
      urls+=("${ARG_MIRROR_PREFIX}${raw_url}")
    fi
    local m
    for m in "${DEFAULT_MIRRORS[@]}"; do
      [[ "$m" != "$ARG_MIRROR_PREFIX" ]] && urls+=("${m}${raw_url}")
    done
    urls+=("$raw_url")
  else
    urls+=("$raw_url")
    local m
    for m in "${DEFAULT_MIRRORS[@]}"; do
      urls+=("${m}${raw_url}")
    done
  fi
  printf '%s\n' "${urls[@]}"
}

fetch_with_fallback() {
  local raw_url="$1"
  local out="$2"
  local show_progress="${3:-0}"
  local u
  while IFS= read -r u; do
    [[ -z "$u" ]] && continue
    info "尝试下载: ${u}"
    if [[ "$show_progress" -eq 1 ]]; then
      if http_get_file_progress "$u" "$out" 2>/dev/null; then
        return 0
      fi
    else
      if http_get_file "$u" "$out" 30 2>/dev/null; then
        return 0
      fi
    fi
    rm -f "$out"
    warn "下载失败，切换下一个源..."
  done < <(build_candidate_urls "$raw_url")
  return 1
}

# 使用 OpenSSL (>= 1.1.1) 对 sha256sums.txt + sha256sums.txt.sig 执行 Ed25519 离线验签（Fail-Closed）
verify_ed25519_manifest() {
  local manifest_file="$1"
  local sig_file="$2"
  local pubkey_spec="$3"

  if ! openssl pkeyutl -help 2>&1 | grep -q -- '-rawin'; then
    local ossl_ver
    ossl_ver="$(openssl version 2>/dev/null || echo unknown)"
    die "当前系统 OpenSSL (${ossl_ver}) 不支持 Ed25519 -rawin 离线验签（需 OpenSSL >= 1.1.1，CentOS 7 默认 1.0.2 不支持）；请升级 OpenSSL 或在受信任环境中验签后离线部署"
  fi

  local pub_b64="${pubkey_spec#*:}"
  [[ -n "$pub_b64" ]] || die "REEVEGO_RELEASE_PUBKEY 格式无效（应为 <key_id>:<base64_pubkey>）"

  local pub_raw="${TMP_DIR}/release.pub.raw"
  local pub_der="${TMP_DIR}/release.pub.der"
  local pub_pem="${TMP_DIR}/release.pub.pem"
  local sig_raw="${TMP_DIR}/release.sig.raw"

  printf '%s' "$pub_b64" | base64 -d > "$pub_raw" 2>/dev/null || die "发布公钥 Base64 解码失败"
  [[ "$(wc -c < "$pub_raw")" -eq 32 ]] || die "发布公钥长度无效（Ed25519 公钥必须为 32 字节）"

  # 构造 Ed25519 SubjectPublicKeyInfo DER（固定 12 字节 ASN.1 前缀 + 32 字节原始公钥），按 RFC 7468 64 列折行输出 PEM
  printf '\x30\x2a\x30\x05\x06\x03\x2b\x65\x70\x03\x21\x00' > "$pub_der"
  cat "$pub_raw" >> "$pub_der"
  {
    printf '%s\n' '-----BEGIN PUBLIC KEY-----'
    base64 -w 64 "$pub_der" 2>/dev/null || base64 "$pub_der"
    printf '%s\n' '-----END PUBLIC KEY-----'
  } > "$pub_pem"

  tr -d ' \t\r\n' < "$sig_file" | base64 -d > "$sig_raw" 2>/dev/null || die "sha256sums.txt.sig Base64 解码失败"
  [[ "$(wc -c < "$sig_raw")" -eq 64 ]] || die "sha256sums.txt.sig 签名长度无效（必须为 64 字节）"

  if ! openssl pkeyutl -verify -pubin -inkey "$pub_pem" -rawin -in "$manifest_file" -sigfile "$sig_raw" >/dev/null 2>&1; then
    die "Ed25519 签名校验失败（Fail-Closed）：sha256sums.txt 可能被篡改或非官方签发"
  fi
  ok "Ed25519 发布签名校验通过 (${pubkey_spec%%:*})"
}

# 信任锚点下载（官方 github.com 优先；官方不可达时要求 ≥2 个独立镜像返回完全一致内容，严禁轻信单一第三方镜像）
fetch_trusted_metadata() {
  local raw_url="$1"
  local out="$2"
  local label="$3"

  info "从官方源获取信任锚点 ${label}: ${raw_url}"
  if http_get_file "$raw_url" "$out" 30 2>/dev/null; then
    ok "已从官方 github.com 获取 ${label}"
    return 0
  fi
  rm -f "$out"
  warn "官方源不可达，切换至 ≥2 独立镜像交叉验证获取 ${label}..."

  local mirrors=()
  [[ -n "$ARG_MIRROR_PREFIX" ]] && mirrors+=("$ARG_MIRROR_PREFIX")
  local m
  for m in "${DEFAULT_MIRRORS[@]}"; do
    [[ "$m" != "$ARG_MIRROR_PREFIX" ]] && mirrors+=("$m")
  done
  if [[ ${#mirrors[@]} -lt 2 ]]; then
    die "官方源不可达且可用镜像不足 2 个，无法交叉验证 ${label}（Fail-Closed）"
  fi

  local ref_file="" ref_hash="" agreed=0 idx=0
  for m in "${mirrors[@]}"; do
    idx=$((idx + 1))
    local cand="${TMP_DIR}/meta_${idx}.tmp"
    info "交叉验证镜像 #${idx}: ${m}${raw_url}"
    if ! http_get_file "${m}${raw_url}" "$cand" 20 2>/dev/null; then
      rm -f "$cand"
      continue
    fi
    local h
    h="$(sha256sum "$cand" | awk '{print $1}')"
    if [[ -z "$ref_hash" ]]; then
      ref_hash="$h"
      ref_file="$cand"
      agreed=1
    elif [[ "$h" == "$ref_hash" ]]; then
      agreed=$((agreed + 1))
      rm -f "$cand"
      if [[ "$agreed" -ge 2 ]]; then
        mv -f "$ref_file" "$out"
        ok "已通过 2 个独立镜像交叉验证获取 ${label}"
        return 0
      fi
    else
      warn "镜像 #${idx} 返回的 ${label} 哈希与前一镜像不一致，已丢弃！"
      rm -f "$cand"
    fi
  done

  [[ -n "$ref_file" ]] && rm -f "$ref_file"
  return 1
}

# 解析 manifest.json（纯 awk/grep，零 python/jq 依赖）
resolve_release_and_download() {
  local dest_bin="$1"
  TMP_DIR="$(mktemp -d /tmp/reevego-install.XXXXXX)"
  local target_ver="$ARG_VERSION"
  local asset_name="${ASSET_BASE}.xz"
  local expected_sha=""
  local expected_raw_sha=""

  section "获取发布版本与校验清单"
  if [[ -z "$target_ver" ]]; then
    local mf_file="${TMP_DIR}/manifest.json"
    if ! fetch_trusted_metadata "$MANIFEST_URL" "$mf_file" "manifest.json"; then
      die "无法从官方源或双镜像交叉验证获取 manifest.json（Fail-Closed）"
    fi
    target_ver="$(grep -m1 -oE '"version"[[:space:]]*:[[:space:]]*"[^"]+"' "$mf_file" | sed -E 's/.*"([^"]+)"$/\1/' || true)"
    [[ -n "$target_ver" ]] || die "manifest.json 中未解析到有效版本号"
    ok "检测到最新版本: ${target_ver}"
  else
    ok "指定目标版本: ${target_ver}"
  fi

  local sums_url="${DOWNLOAD_BASE}/${target_ver}/sha256sums.txt"
  local sums_file="${TMP_DIR}/sha256sums.txt"
  if ! fetch_trusted_metadata "$sums_url" "$sums_file" "sha256sums.txt"; then
    die "无法从官方源或双镜像交叉验证获取版本 ${target_ver} 的 sha256sums.txt（Fail-Closed，已拒绝无校验安装）"
  fi
  if [[ -n "$PINNED_RELEASE_PUBKEY" ]]; then
    local sig_file="${TMP_DIR}/sha256sums.txt.sig"
    if ! fetch_trusted_metadata "${sums_url}.sig" "$sig_file" "sha256sums.txt.sig"; then
      die "已配置 REEVEGO_RELEASE_PUBKEY，但无法下载 sha256sums.txt.sig（Fail-Closed）"
    fi
    verify_ed25519_manifest "$sums_file" "$sig_file" "$PINNED_RELEASE_PUBKEY"
  fi

  expected_sha="$(awk -v f="${ASSET_BASE}.xz" '$2 == f || $2 == "*"f {print tolower($1); exit}' "$sums_file")"
  if [[ -n "$expected_sha" ]]; then
    asset_name="${ASSET_BASE}.xz"
  else
    expected_sha="$(awk -v f="${ASSET_BASE}" '$2 == f || $2 == "*"f {print tolower($1); exit}' "$sums_file")"
    if [[ -n "$expected_sha" ]]; then
      asset_name="${ASSET_BASE}"
    else
      die "校验清单 sha256sums.txt 中未找到当前平台产物 ${ASSET_BASE}(.xz)"
    fi
  fi
  if [[ ! "$expected_sha" =~ ^[0-9a-f]{64}$ ]]; then
    die "校验清单中的 SHA-256 格式无效: ${expected_sha}"
  fi
  expected_raw_sha="$(awk -v f="${ASSET_BASE}" '$2 == f || $2 == "*"f {print tolower($1); exit}' "$sums_file")"

  section "下载并校验 ${asset_name} (${target_ver})"
  local dl_url="${DOWNLOAD_BASE}/${target_ver}/${asset_name}"
  local dl_file="${TMP_DIR}/${asset_name}"
  if ! fetch_with_fallback "$dl_url" "$dl_file" 1; then
    die "下载 ${asset_name} 失败，请检查网络或使用 --mirror 重试"
  fi

  local actual_sha
  actual_sha="$(sha256sum "$dl_file" | awk '{print tolower($1)}')"
  if [[ "$actual_sha" != "$expected_sha" ]]; then
    rm -f "$dl_file"
    die "SHA-256 校验失败（Fail-Closed）！预期: ${expected_sha}，实际: ${actual_sha}"
  fi
  ok "下载产物 SHA-256 校验通过: ${actual_sha:0:16}..."

  local stage_bin="${TMP_DIR}/reeve-go.bin"
  if [[ "$asset_name" == *.xz ]]; then
    info "正在解压 ${asset_name} ..."
    xz -dc "$dl_file" > "$stage_bin" || die "xz 解压失败"
    if [[ -n "$expected_raw_sha" && "$expected_raw_sha" =~ ^[0-9a-f]{64}$ ]]; then
      local raw_actual
      raw_actual="$(sha256sum "$stage_bin" | awk '{print tolower($1)}')"
      if [[ "$raw_actual" != "$expected_raw_sha" ]]; then
        die "解压后二进制 SHA-256 校验失败！预期: ${expected_raw_sha}，实际: ${raw_actual}"
      fi
      ok "解压后二进制 SHA-256 二次校验通过"
    fi
  else
    mv "$dl_file" "$stage_bin"
  fi

  chmod 0755 "$stage_bin"
  local dest_dir
  dest_dir="$(dirname "$dest_bin")"
  mkdir -p "$dest_dir"
  mv -f "$stage_bin" "${dest_bin}.new"
  mv -f "${dest_bin}.new" "$dest_bin"
  chmod 0755 "$dest_bin"

  # SELinux 上下文修正（RHEL / CentOS / OpenCloudOS / Alibaba）
  if command -v getenforce >/dev/null 2>&1 && [[ "$(getenforce 2>/dev/null || true)" == "Enforcing" ]]; then
    if command -v restorecon >/dev/null 2>&1; then
      restorecon -F "$dest_bin" >/dev/null 2>&1 || true
    fi
    if command -v chcon >/dev/null 2>&1; then
      chcon -t bin_t "$dest_bin" >/dev/null 2>&1 || true
    fi
  fi

  INSTALLED_VERSION="$target_ver"
  ok "已安装二进制至 ${dest_bin} (${INSTALLED_VERSION})"
}

# ---- 3. 交互输入辅助 ----

prompt_default() {
  local prompt="$1"
  local def="$2"
  local val=""
  if [[ "$NON_INTERACTIVE" -eq 1 ]]; then
    printf '%s' "$def"
    return
  fi
  if [[ -n "$def" ]]; then
    read -r -p "${prompt} [默认: ${def}]: " val </dev/tty
    printf '%s' "${val:-$def}"
  else
    read -r -p "${prompt}: " val </dev/tty
    printf '%s' "$val"
  fi
}

prompt_yn() {
  local prompt="$1"
  local def="${2:-y}"
  if [[ "$NON_INTERACTIVE" -eq 1 ]]; then
    [[ "${def,,}" == "y" ]]
    return
  fi
  local hint="[Y/n]"
  [[ "${def,,}" == "n" ]] && hint="[y/N]"
  local ans=""
  read -r -p "${prompt} ${hint}: " ans </dev/tty
  ans="${ans:-$def}"
  [[ "${ans,,}" == "y" || "${ans,,}" == "yes" ]]
}

detect_local_ip() {
  local ip=""
  if command -v hostname >/dev/null 2>&1; then
    ip="$(hostname -I 2>/dev/null | awk '{print $1}')"
  fi
  if [[ -z "$ip" ]] && command -v ip >/dev/null 2>&1; then
    ip="$(ip route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src"){print $(i+1); exit}}')"
  fi
  printf '%s' "${ip:-127.0.0.1}"
}

is_port_in_use() {
  local p="$1"
  if command -v ss >/dev/null 2>&1; then
    ss -tln 2>/dev/null | awk '{print $4}' | grep -qE "(^|:)${p}$"
  elif command -v netstat >/dev/null 2>&1; then
    netstat -tln 2>/dev/null | awk '{print $4}' | grep -qE "(^|:)${p}$"
  else
    return 1
  fi
}

validate_password_strength() {
  local user="$1"
  local pw="$2"
  if [[ ${#pw} -lt 12 ]]; then
    warn "密码长度至少需要 12 位字符"
    return 1
  fi
  local has_u=0 has_l=0 has_d=0 has_s=0
  [[ "$pw" =~ [A-Z] ]] && has_u=1
  [[ "$pw" =~ [a-z] ]] && has_l=1
  [[ "$pw" =~ [0-9] ]] && has_d=1
  [[ "$pw" =~ [^A-Za-z0-9] ]] && has_s=1
  if [[ $((has_u + has_l + has_d + has_s)) -lt 4 ]]; then
    warn "密码必须同时包含大写字母、小写字母、数字和特殊符号"
    return 1
  fi
  if [[ -n "$user" && "${pw,,}" == *"${user,,}"* ]]; then
    warn "密码不能包含用户名 (${user})"
    return 1
  fi
  return 0
}

generate_strong_password() {
  local core
  core="$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9' | head -c 12)"
  printf 'Rg#%s9a!' "$core" | head -c 18
}

# 严格校验目录路径：必须为绝对路径、无 .. 与 shell 元字符、禁止根目录或系统关键目录（防误 chown -R / rm -rf）
validate_safe_dir() {
  local label="$1"
  local raw="$2"
  local p="${raw%/}"
  if [[ -z "$p" || "$p" != /* ]]; then
    warn "${label} 必须是绝对路径（例如 /opt/reeve-go 或 /var/lib/reeve-go）"
    return 1
  fi
  if [[ ! "$p" =~ ^[A-Za-z0-9/_.-]+$ ]] || [[ "$p" == *".."* ]]; then
    warn "${label} 仅允许字母、数字、/、_、.、-，且禁止包含 .. 或空格/引号"
    return 1
  fi
  case "$p" in
    /|/bin|/boot|/dev|/etc|/home|/lib|/lib64|/media|/mnt|/opt|/proc|/root|/run|/sbin|/srv|/sys|/tmp|/usr|/var|/var/lib|/var/log|/www)
      warn "${label} 不能直接指向根目录或系统目录 (${p})，请使用专用子目录"
      return 1
      ;;
  esac
  return 0
}

validate_username() {
  local u="$1"
  if [[ ! "$u" =~ ^[A-Za-z0-9._-]{2,32}$ ]]; then
    warn "用户名仅允许 2~32 位字母、数字、.、_、-"
    return 1
  fi
  return 0
}

validate_domain() {
  local d="$1"
  if [[ "$d" == *".."* ]] || [[ ! "$d" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?)*$ ]]; then
    warn "域名或 IP 格式无效（禁止连续点号、首尾连字符或非法字符）"
    return 1
  fi
  return 0
}

# ---- 4. 账号、Pepper、systemd 与防火墙 ----

ensure_service_user() {
  if ! getent group reevego >/dev/null 2>&1; then
    groupadd -r reevego
  fi
  if ! id -u reevego >/dev/null 2>&1; then
    useradd -r -M -g reevego -s "$NOLOGIN_BIN" -c "Reeve-Go Bastion Service" reevego
    ok "已创建独立低权系统账号: reevego (${NOLOGIN_BIN})"
  else
    ok "独立系统账号 reevego 已存在"
  fi
}

setup_pepper() {
  PEPPER_DIRECTIVE=""
  PEPPER_CLI_ARG=""

  if [[ "$PEPPER_MODE" == "auto" ]]; then
    if [[ "$SYSTEMD_VER" -ge 250 ]] && command -v systemd-creds >/dev/null 2>&1; then
      PEPPER_MODE="systemd-creds"
    else
      PEPPER_MODE="file"
    fi
  fi

  case "$PEPPER_MODE" in
    systemd-creds)
      mkdir -p /etc/credstore.encrypted
      chmod 0700 /etc/credstore.encrypted
      if [[ -f "$CRED_FILE" ]]; then
        ok "检测到既有加密凭据 ${CRED_FILE}，保持复用（避免破坏已绑定的金库）"
      else
        local key_mode="host"
        if [[ "$HAS_TPM2" -eq 1 ]]; then
          if systemd-creds has-tpm2 --quiet >/dev/null 2>&1; then
            key_mode="tpm2"
          fi
        fi
        info "正在生成 32 字节本机 Pepper 并使用 systemd-creds (--with-key=${key_mode}) 密封..."
        head -c 32 /dev/urandom | systemd-creds encrypt --with-key="$key_mode" --name=vault.pepper - "$CRED_FILE"
        chown root:root "$CRED_FILE"
        chmod 0400 "$CRED_FILE"
        ok "已密封本机 Pepper 至 ${CRED_FILE} (key=${key_mode}, root:root 0400)"
      fi
      PEPPER_DIRECTIVE="LoadCredentialEncrypted=vault.pepper:${CRED_FILE}"
      ;;
    file)
      local pdir
      pdir="$(dirname "$PEPPER_FILE")"
      mkdir -p "$pdir"
      chown reevego:reevego "$pdir"
      chmod 0700 "$pdir"
      if [[ -f "$PEPPER_FILE" ]]; then
        ok "检测到既有本机 Pepper 文件 ${PEPPER_FILE}，保持复用"
      else
        head -c 32 /dev/urandom > "$PEPPER_FILE"
        chown reevego:reevego "$PEPPER_FILE"
        chmod 0600 "$PEPPER_FILE"
        ok "已生成独立本机 Pepper 文件: ${PEPPER_FILE} (0600)"
      fi
      PEPPER_CLI_ARG="  --vault-pepper-file ${PEPPER_FILE}"
      ;;
    none)
      warn "已跳过本机 Pepper 绑定（仅由金库主密码保护）"
      ;;
  esac
}

write_systemd_unit() {
  local ext_url="https://${DOMAIN}"
  if [[ "$PORT" != "443" ]]; then
    ext_url="https://${DOMAIN}:${PORT}"
  fi

  local exec_lines=()
  exec_lines+=("${INSTALL_DIR}/reeve-go server \\")
  exec_lines+=("  --external-url ${ext_url} \\")
  exec_lines+=("  --data-dir ${DATA_DIR} \\")

  case "$TLS_MODE" in
    1) # 内置 ACME DNS-01
      exec_lines+=("  --listen :${PORT} \\")
      exec_lines+=("  --auto-tls \\")
      [[ -n "$ACME_EMAIL" ]] && exec_lines+=("  --acme-email ${ACME_EMAIL} \\")
      [[ -n "$ACME_DNS" ]] && exec_lines+=("  --acme-dns ${ACME_DNS} \\")
      ;;
    2) # 内置 ACME 443/80
      exec_lines+=("  --listen :${PORT} \\")
      exec_lines+=("  --auto-tls \\")
      [[ -n "$ACME_EMAIL" ]] && exec_lines+=("  --acme-email ${ACME_EMAIL} \\")
      [[ -n "$ACME_HTTP_ADDR" ]] && exec_lines+=("  --acme-http-addr ${ACME_HTTP_ADDR} \\")
      ;;
    3) # 本地自签
      exec_lines+=("  --listen :${PORT} \\")
      exec_lines+=("  --self-signed \\")
      ;;
    4) # 前置反代
      exec_lines+=("  --listen 127.0.0.1:${PORT} \\")
      exec_lines+=("  --behind-proxy \\")
      exec_lines+=("  --trusted-proxies ${TRUSTED_PROXIES} \\")
      ;;
  esac

  if [[ -n "${PEPPER_CLI_ARG:-}" ]]; then
    exec_lines+=("${PEPPER_CLI_ARG}")
  else
    # 去掉最后一行的续行符
    local last_idx=$(( ${#exec_lines[@]} - 1 ))
    exec_lines[$last_idx]="${exec_lines[$last_idx]% \\}"
  fi

  local rw_paths="${DATA_DIR}"
  if [[ "${ALLOW_SELF_UPDATE,,}" == "y" ]]; then
    rw_paths="${DATA_DIR} ${INSTALL_DIR}"
  fi

  local cap_block=""
  if [[ "$ALLOW_PRIV_PORT" -eq 1 ]]; then
    cap_block="CapabilityBoundingSet=CAP_NET_BIND_SERVICE
AmbientCapabilities=CAP_NET_BIND_SERVICE"
  else
    cap_block="CapabilityBoundingSet="
  fi

  local sandbox_block=""
  if [[ "$SYSTEMD_VER" -ge 232 ]]; then
    sandbox_block="ProtectSystem=strict
ProtectHome=yes
ProtectKernelTunables=yes
ProtectControlGroups=yes
ReadWritePaths=${rw_paths}
RestrictAddressFamilies=AF_INET AF_INET6 AF_UNIX"
  else
    # 兼容 CentOS 7 (systemd 219)
    sandbox_block="ProtectSystem=full
ProtectHome=yes
ReadWriteDirectories=${rw_paths}"
  fi

  {
    cat <<EOF
[Unit]
Description=Reeve-Go AI Bastion Server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=reevego
Group=reevego
ExecStart=$(printf '%s\n' "${exec_lines[@]}")
EOF
    [[ -n "${PEPPER_DIRECTIVE:-}" ]] && printf '%s\n' "$PEPPER_DIRECTIVE"
    cat <<EOF
Restart=on-failure
RestartSec=3s
UMask=0077
LimitCORE=0
NoNewPrivileges=yes
PrivateTmp=yes
PrivateDevices=yes
${sandbox_block}
${cap_block}

[Install]
WantedBy=multi-user.target
EOF
  } > "$SERVICE_FILE"

  chmod 0644 "$SERVICE_FILE"
  ok "已写入 systemd 服务配置: ${SERVICE_FILE}"
}

configure_firewall() {
  [[ "$TLS_MODE" == "4" ]] && return 0
  [[ "${OPEN_FIREWALL,,}" != "y" ]] && return 0

  local ports_to_open=("$PORT")
  if [[ "$TLS_MODE" == "2" && "$ACME_HTTP_ADDR" == ":80" ]]; then
    ports_to_open+=("80")
  fi

  if command -v firewall-cmd >/dev/null 2>&1 && systemctl is-active --quiet firewalld 2>/dev/null; then
    local p
    for p in "${ports_to_open[@]}"; do
      firewall-cmd --permanent --add-port="${p}/tcp" >/dev/null 2>&1 || true
    done
    firewall-cmd --reload >/dev/null 2>&1 || true
    ok "已通过 firewalld 放行端口: ${ports_to_open[*]}"
  elif command -v ufw >/dev/null 2>&1 && ufw status 2>/dev/null | grep -qi "Status: active"; then
    local p
    for p in "${ports_to_open[@]}"; do
      ufw allow "${p}/tcp" >/dev/null 2>&1 || true
    done
    ok "已通过 ufw 放行端口: ${ports_to_open[*]}"
  else
    info "未检测到已启用的 firewalld / ufw，如使用云服务器请记得在安全组放行 TCP ${ports_to_open[*]}"
  fi
}

start_and_verify_service() {
  section "启动服务并健康检查"
  systemctl daemon-reload
  systemctl enable "$SERVICE_NAME" >/dev/null 2>&1
  systemctl restart "$SERVICE_NAME"

  local i
  for i in $(seq 1 15); do
    if systemctl is-active --quiet "$SERVICE_NAME"; then
      if is_port_in_use "$PORT"; then
        if [[ "$TLS_MODE" == "2" && "$ACME_HTTP_ADDR" == ":80" ]] && ! is_port_in_use "80"; then
          sleep 1
          continue
        fi
        ok "Reeve-Go 服务已成功启动并监听端口 ${PORT}"
        return 0
      fi
    fi
    sleep 1
  done

  err "服务未能正常进入监听状态，最近 30 行日志如下："
  journalctl -u "$SERVICE_NAME" -n 30 --no-pager || true
  exit 1
}

# ---- 5. 维护流程（原地升级 / 卸载） ----

detect_existing_paths() {
  if [[ -f "$SERVICE_FILE" ]]; then
    local ex_bin ex_data ex_port ex_ext ex_email ex_dns ex_http ex_proxies
    ex_bin="$(grep -oE 'ExecStart=[^ ]+' "$SERVICE_FILE" | head -n1 | cut -d= -f2 || true)"
    if [[ -n "$ex_bin" ]]; then
      INSTALL_BIN="$ex_bin"
      INSTALL_DIR="$(dirname "$ex_bin")"
    fi
    ex_data="$(grep -oE -- '--data-dir[= ]+[^ \\]+' "$SERVICE_FILE" | head -n1 | sed -E 's/^--data-dir[= ]+//' || true)"
    [[ -n "$ex_data" ]] && DATA_DIR="$ex_data"
    ex_ext="$(grep -oE -- '--external-url[= ]+[^ \\]+' "$SERVICE_FILE" | head -n1 | sed -E 's/^--external-url[= ]+//' || true)"
    if [[ -n "$ex_ext" ]]; then
      local hostport="${ex_ext#https://}"
      hostport="${hostport#http://}"
      hostport="${hostport%%/*}"
      DOMAIN="${hostport%%:*}"
      if [[ "$hostport" == *:* ]]; then
        PORT="${hostport##*:}"
      else
        PORT="443"
      fi
    fi
    ex_port="$(grep -oE -- '--listen[= ]+[^ \\]+' "$SERVICE_FILE" | head -n1 | sed -E 's/.*:([0-9]+)$/\1/' || true)"
    if [[ "$ex_port" =~ ^[0-9]+$ ]]; then
      PORT="$ex_port"
    fi
    if grep -q -- '--behind-proxy' "$SERVICE_FILE"; then
      TLS_MODE="4"
    elif grep -q -- '--self-signed' "$SERVICE_FILE"; then
      TLS_MODE="3"
    elif grep -q -- '--acme-http-addr' "$SERVICE_FILE"; then
      TLS_MODE="2"
    elif grep -q -- '--auto-tls' "$SERVICE_FILE"; then
      TLS_MODE="1"
    fi
    ex_email="$(grep -oE -- '--acme-email[= ]+[^ \\]+' "$SERVICE_FILE" | head -n1 | sed -E 's/^--acme-email[= ]+//' || true)"
    [[ -n "$ex_email" ]] && ACME_EMAIL="$ex_email"
    ex_dns="$(grep -oE -- '--acme-dns[= ]+[^ \\]+' "$SERVICE_FILE" | head -n1 | sed -E 's/^--acme-dns[= ]+//' || true)"
    [[ -n "$ex_dns" ]] && ACME_DNS="$ex_dns"
    ex_http="$(grep -oE -- '--acme-http-addr[= ]+[^ \\]+' "$SERVICE_FILE" | head -n1 | sed -E 's/^--acme-http-addr[= ]+//' || true)"
    [[ -n "$ex_http" ]] && ACME_HTTP_ADDR="$ex_http"
    ex_proxies="$(grep -oE -- '--trusted-proxies[= ]+[^ \\]+' "$SERVICE_FILE" | head -n1 | sed -E 's/^--trusted-proxies[= ]+//' || true)"
    [[ -n "$ex_proxies" ]] && TRUSTED_PROXIES="$ex_proxies"
    if grep -q 'LoadCredentialEncrypted=vault\.pepper' "$SERVICE_FILE"; then
      PEPPER_MODE="systemd-creds"
    elif grep -q -- '--vault-pepper-file' "$SERVICE_FILE"; then
      PEPPER_MODE="file"
    else
      PEPPER_MODE="none"
    fi
  fi
}

do_upgrade() {
  detect_existing_paths
  validate_safe_dir "程序安装目录" "$INSTALL_DIR" || die "检测到异常程序目录: ${INSTALL_DIR}"
  local target_bin="${INSTALL_BIN:-${INSTALL_DIR}/reeve-go}"
  section "原地升级 Reeve-Go (${target_bin})"
  resolve_release_and_download "$target_bin"
  if id -u reevego >/dev/null 2>&1; then
    local owner
    owner="$(stat -c '%U' "$INSTALL_DIR" 2>/dev/null || echo root)"
    if [[ "$owner" == "reevego" ]]; then
      chown reevego:reevego "$target_bin"
    fi
  fi
  if [[ -f "$SERVICE_FILE" ]]; then
    start_and_verify_service
    ok "升级完成并已通过健康检查 (${INSTALLED_VERSION})"
  fi
}

do_uninstall() {
  detect_existing_paths
  validate_safe_dir "程序安装目录" "$INSTALL_DIR" || die "检测到异常程序目录，已中止卸载: ${INSTALL_DIR}"
  validate_safe_dir "数据目录" "$DATA_DIR" || die "检测到异常数据目录，已中止卸载: ${DATA_DIR}"
  section "卸载 Reeve-Go"
  if [[ "$NON_INTERACTIVE" -eq 0 ]]; then
    if ! prompt_yn "确认停止并卸载 Reeve-Go 服务（默认保留数据目录 ${DATA_DIR}）？" "n"; then
      info "已取消卸载"
      exit 0
    fi
  fi
  systemctl stop "$SERVICE_NAME" 2>/dev/null || true
  systemctl disable "$SERVICE_NAME" 2>/dev/null || true
  rm -f "$SERVICE_FILE"
  systemctl daemon-reload
  rm -rf -- "$INSTALL_DIR"
  ok "已卸载 systemd 服务与程序目录 (${INSTALL_DIR})"
  warn "数据目录 ${DATA_DIR}、本机 Pepper 以及既有防火墙放行规则默认已保留，防止误删金库或影响同机其他服务。"

  if [[ "$NON_INTERACTIVE" -eq 0 ]]; then
    local confirm=""
    read -r -p "如需连同数据库与本机 Pepper 彻底清空，请输入 DELETE（直接回车保留）: " confirm </dev/tty
    if [[ "$confirm" == "DELETE" ]]; then
      rm -rf -- "$DATA_DIR" "$PEPPER_FILE" "$CRED_FILE"
      ok "已彻底删除数据目录与 Pepper 文件"
    fi
  fi
}

# ---- 6. 交互式向导主流程 ----

interactive_wizard() {
  section "Reeve-Go 交互式部署向导"
  local local_ip
  local_ip="$(detect_local_ip)"

  while true; do
    INSTALL_DIR="$(prompt_default "1) 程序安装目录" "$INSTALL_DIR")"
    INSTALL_DIR="${INSTALL_DIR%/}"
    if validate_safe_dir "程序安装目录" "$INSTALL_DIR"; then
      break
    fi
    [[ "$NON_INTERACTIVE" -eq 1 ]] && die "程序安装目录不合法: ${INSTALL_DIR}"
  done

  while true; do
    DATA_DIR="$(prompt_default "2) 数据存储目录（数据库/密钥/证书）" "$DATA_DIR")"
    DATA_DIR="${DATA_DIR%/}"
    if validate_safe_dir "数据存储目录" "$DATA_DIR"; then
      if [[ "$DATA_DIR" == "$INSTALL_DIR" ]]; then
        warn "数据目录不能与程序安装目录相同，请分开存放"
      else
        break
      fi
    fi
    [[ "$NON_INTERACTIVE" -eq 1 ]] && die "数据存储目录不合法: ${DATA_DIR}"
  done

  printf "\n%b提示：%b使用 Passkey/WebAuthn 强认证与 ACME 自动证书必须填写域名（裸 IP 仅支持自签 + TOTP）。\n" "$C_YELLOW" "$C_RESET"
  while true; do
    DOMAIN="$(prompt_default "3) 对外访问域名或 IP" "${DOMAIN:-$local_ip}")"
    DOMAIN="${DOMAIN#https://}"
    DOMAIN="${DOMAIN#http://}"
    DOMAIN="${DOMAIN%%/*}"
    DOMAIN="${DOMAIN%%:*}"
    if [[ -n "$DOMAIN" ]] && validate_domain "$DOMAIN"; then
      break
    fi
    [[ "$NON_INTERACTIVE" -eq 1 ]] && die "访问域名或 IP 不合法: ${DOMAIN}"
  done

  while true; do
    PORT="$(prompt_default "4) 监听端口（推荐 1024~65535 非特权端口，零特权运行）" "$PORT")"
    if [[ ! "$PORT" =~ ^[0-9]+$ ]] || [[ "$PORT" -lt 1 || "$PORT" -gt 65535 ]]; then
      warn "端口必须是 1~65535 的数字"
      continue
    fi
    if is_port_in_use "$PORT"; then
      warn "端口 ${PORT} 当前已被占用，请更换端口"
      [[ "$NON_INTERACTIVE" -eq 1 ]] && die "端口 ${PORT} 已被占用"
      continue
    fi
    if [[ "$PORT" -lt 1024 ]]; then
      if prompt_yn "端口 ${PORT} < 1024 需授予 CAP_NET_BIND_SERVICE 能力，确认使用吗？" "n"; then
        ALLOW_PRIV_PORT=1
        break
      fi
      continue
    fi
    ALLOW_PRIV_PORT=0
    break
  done

  if prompt_yn "5) 是否允许在 Web 控制台一键在线自升级？（选 N 则二进制目录只读，仅由脚本升级）" "$ALLOW_SELF_UPDATE"; then
    ALLOW_SELF_UPDATE="y"
  else
    ALLOW_SELF_UPDATE="n"
  fi

  section "选择 HTTPS 接入模式"
  if [[ "$NON_INTERACTIVE" -eq 0 ]]; then
    cat <<'EOF'
  1) 内置 ACME DNS-01 自动签发与热续签（推荐：非 443 端口直连公网/内网域名，免 Nginx）
  2) 内置 ACME 443/80 自动签发（公网 443 或 80 端口可达）
  3) 本地自签 HTTPS 证书（--self-signed，适合纯内网快速体验）
  4) 前置 Nginx / Caddy 反向代理（--behind-proxy，仅监听 127.0.0.1）
EOF
    TLS_MODE="$(prompt_default "请选择接入模式 [1-4]" "$TLS_MODE")"
  fi
  case "$TLS_MODE" in
    1)
      ACME_EMAIL="$(prompt_default "ACME 证书到期提醒邮箱（可选，直接回车跳过）" "$ACME_EMAIL")"
      if [[ "$NON_INTERACTIVE" -eq 0 ]]; then
        printf "  可选 DNS 提供商: 1) 稍后在 Web 控制台金库绑定(推荐，零明文)  2) alidns  3) esa  4) cloudflare\n"
        local dns_choice
        dns_choice="$(prompt_default "选择 DNS 提供商 [1-4]" "1")"
        case "$dns_choice" in
          2) ACME_DNS="alidns" ;;
          3) ACME_DNS="esa" ;;
          4) ACME_DNS="cloudflare" ;;
          *) ACME_DNS="" ;;
        esac
      fi
      ;;
    2)
      ACME_EMAIL="$(prompt_default "ACME 证书到期提醒邮箱（可选）" "$ACME_EMAIL")"
      if [[ "$PORT" != "443" ]] && prompt_yn "是否监听 :80 用于 ACME HTTP-01 验证并自动 301 跳转 HTTPS？" "y"; then
        ACME_HTTP_ADDR=":80"
        ALLOW_PRIV_PORT=1
      fi
      ;;
    3) ;;
    4)
      TRUSTED_PROXIES="$(prompt_default "可信反向代理 CIDR 列表" "$TRUSTED_PROXIES")"
      ;;
    *)
      die "无效的 HTTPS 模式选项: ${TLS_MODE}"
      ;;
  esac

  section "配置本机 Pepper 凭据绑定档位"
  if [[ "$NON_INTERACTIVE" -eq 0 ]]; then
    if [[ "$SYSTEMD_VER" -ge 250 ]] && command -v systemd-creds >/dev/null 2>&1; then
      local key_hint="宿主机主密钥 host 模式"
      [[ "$HAS_TPM2" -eq 1 ]] && key_hint="TPM2 硬件密封（若不可用自动回退 host 模式）"
      printf "  检测到 systemd %s，支持 LoadCredentialEncrypted=（%s）。\n" "$SYSTEMD_VER" "$key_hint"
      printf "  1) systemd-creds 加密凭据绑定（强烈推荐，reevego/www 账号均不可读磁盘密文）\n"
      printf "  2) 独立目录 0600 文件 (/etc/reeve-go/vault.pepper)\n"
      printf "  3) 暂不启用\n"
      local pm
      pm="$(prompt_default "请选择 Pepper 绑定档位 [1-3]" "1")"
      case "$pm" in
        1) PEPPER_MODE="systemd-creds" ;;
        2) PEPPER_MODE="file" ;;
        3) PEPPER_MODE="none" ;;
        *) PEPPER_MODE="systemd-creds" ;;
      esac
    else
      printf "  当前 systemd 版本 (%s) < 250，自动推荐独立目录 0600 Pepper 文件。\n" "$SYSTEMD_VER"
      if prompt_yn "是否启用独立目录本机 Pepper (/etc/reeve-go/vault.pepper)？" "y"; then
        PEPPER_MODE="file"
      else
        PEPPER_MODE="none"
      fi
    fi
  fi

  if [[ ! -f "${DATA_DIR}/reevego.db" ]]; then
    section "初始化首个堡垒机管理员账号"
    while true; do
      ADMIN_USER="$(prompt_default "管理员用户名" "$ADMIN_USER")"
      if validate_username "$ADMIN_USER"; then
        break
      fi
      [[ "$NON_INTERACTIVE" -eq 1 ]] && die "管理员用户名不合法: ${ADMIN_USER}"
    done
    if [[ -z "$ADMIN_PASS" ]]; then
      if [[ "$NON_INTERACTIVE" -eq 1 ]] || prompt_yn "是否自动生成 18 位高强度随机管理员密码？（推荐）" "y"; then
        ADMIN_PASS="$(generate_strong_password)"
        ADMIN_PASS_GENERATED=1
      else
        while true; do
          local pw1="" pw2=""
          read -r -s -p "请输入管理员密码（>=12 位，含大小写+数字+符号，不含用户名）: " pw1 </dev/tty
          printf "\n"
          if ! validate_password_strength "$ADMIN_USER" "$pw1"; then
            continue
          fi
          read -r -s -p "请再次输入密码确认: " pw2 </dev/tty
          printf "\n"
          if [[ "$pw1" != "$pw2" ]]; then
            warn "两次输入密码不一致，请重试"
            continue
          fi
          ADMIN_PASS="$pw1"
          break
        done
      fi
    fi
  else
    info "检测到既有数据库 ${DATA_DIR}/reevego.db，跳过初始管理员创建"
  fi

  if [[ "$TLS_MODE" != "4" ]]; then
    if prompt_yn "是否自动放行本机防火墙 (firewalld/ufw) 端口 ${PORT}？" "$OPEN_FIREWALL"; then
      OPEN_FIREWALL="y"
    else
      OPEN_FIREWALL="n"
    fi
  fi

  local ext_url="https://${DOMAIN}"
  [[ "$PORT" != "443" ]] && ext_url="https://${DOMAIN}:${PORT}"

  section "配置摘要确认"
  cat <<EOF
  操作系统     : ${OS_NAME} (linux-${ARCH}, systemd ${SYSTEMD_VER})
  程序目录     : ${INSTALL_DIR} (Web 在线自升级: ${ALLOW_SELF_UPDATE})
  数据目录     : ${DATA_DIR}
  访问地址     : ${ext_url}
  监听端口     : ${PORT} (TLS 模式: ${TLS_MODE})
  本机 Pepper  : ${PEPPER_MODE}
  运行账号     : reevego (非 root 独立低权账号)
EOF
  if [[ "$NON_INTERACTIVE" -eq 0 ]]; then
    prompt_yn "确认开始安装并启动服务？" "y" || { info "已取消安装"; exit 0; }
  fi
}

print_finish_banner() {
  local ext_url="https://${DOMAIN}"
  [[ "$PORT" != "443" ]] && ext_url="https://${DOMAIN}:${PORT}"

  printf "\n%b==============================================================%b\n" "$C_GREEN" "$C_RESET"
  printf "%b  Reeve-Go 安装并启动成功！(%s)%b\n" "${C_BOLD}${C_GREEN}" "${INSTALLED_VERSION}" "$C_RESET"
  printf "%b==============================================================%b\n" "$C_GREEN" "$C_RESET"
  printf "  控制台地址 : %b%s%b\n" "$C_CYAN" "$ext_url" "$C_RESET"
  if [[ -n "$ADMIN_PASS" ]]; then
    printf "  管理员账号 : %b%s%b\n" "$C_BOLD" "$ADMIN_USER" "$C_RESET"
    if [[ "$ADMIN_PASS_GENERATED" -eq 1 ]]; then
      printf "  随机密码   : %b%s%b  %b(仅显示一次，请立即保存)%b\n" "${C_BOLD}${C_YELLOW}" "$ADMIN_PASS" "$C_RESET" "$C_RED" "$C_RESET"
    fi
  fi
  printf "\n  常用管理命令:\n"
  printf "    查看状态 : systemctl status %s\n" "$SERVICE_NAME"
  printf "    查看日志 : journalctl -u %s -f\n" "$SERVICE_NAME"
  printf "    原地升级 : bash install_reevego.sh --upgrade\n"
  printf "    卸载服务 : bash install_reevego.sh --uninstall\n"

  if [[ "$TLS_MODE" == "4" ]]; then
    cat <<EOF

  Nginx 反向代理参考片段（反代至 127.0.0.1:${PORT}）:
    location / {
      proxy_pass http://127.0.0.1:${PORT};
      proxy_http_version 1.1;
      proxy_set_header Host \$host;
      proxy_set_header X-Real-IP \$remote_addr;
      proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
      proxy_set_header X-Forwarded-Proto \$scheme;
      proxy_set_header Upgrade \$http_upgrade;
      proxy_set_header Connection "upgrade";
      proxy_read_timeout 3600s;
    }
EOF
  fi

  cat <<'EOF'

  首次登录安全建议:
    1. 登录后按引导设置并解锁「金库主密码」（凭据零明文加密核心）。
    2. 前往「个人安全」绑定至少 2 把 Passkey（或 TOTP）并离线抄录一次性恢复码。
    3. 如选择 ACME DNS-01 暂未配凭据，请在「服务凭据」添加云厂商 DNS 凭据后一键签发正式 HTTPS 证书。
EOF
  printf "%b==============================================================%b\n\n" "$C_GREEN" "$C_RESET"
}

main() {
  parse_args "$@"
  check_root_and_systemd
  detect_os_and_arch
  ensure_dependencies

  if [[ "$ARG_ACTION" == "upgrade" ]]; then
    do_upgrade
    exit 0
  fi
  if [[ "$ARG_ACTION" == "uninstall" ]]; then
    do_uninstall
    exit 0
  fi

  if [[ -f "$SERVICE_FILE" ]]; then
    detect_existing_paths
    if [[ "$NON_INTERACTIVE" -eq 1 ]]; then
      if [[ "${REEVEGO_FORCE_RECONFIGURE:-0}" != "1" ]]; then
        die "检测到已安装服务 ${SERVICE_FILE}，非交互模式默认拒绝覆盖现有配置（升级请用 --upgrade，强制重配请设 REEVEGO_FORCE_RECONFIGURE=1）"
      fi
    else
      section "检测到已安装的 Reeve-Go 服务 (${SERVICE_FILE})"
      cat <<'EOF'
  1) 原地升级二进制（保留现有配置、数据库与管理员）
  2) 重新配置 systemd 参数（保留现有数据库）
  3) 卸载 Reeve-Go 服务
  4) 退出
EOF
      local act
      act="$(prompt_default "请选择操作 [1-4]" "1")"
      case "$act" in
        1) do_upgrade; exit 0 ;;
        2) ;;
        3) do_uninstall; exit 0 ;;
        *) info "已退出"; exit 0 ;;
      esac
    fi
  fi

  interactive_wizard
  validate_safe_dir "程序安装目录" "$INSTALL_DIR" || die "程序安装目录不合法"
  validate_safe_dir "数据存储目录" "$DATA_DIR" || die "数据存储目录不合法"
  resolve_release_and_download "${INSTALL_DIR}/reeve-go"

  section "配置独立运行账号与目录权限"
  ensure_service_user
  mkdir -p "$DATA_DIR"
  chown -R reevego:reevego "$DATA_DIR"
  chmod 0700 "$DATA_DIR"
  if [[ "${ALLOW_SELF_UPDATE,,}" == "y" ]]; then
    chown -R reevego:reevego "$INSTALL_DIR"
  else
    chown -R root:root "$INSTALL_DIR"
  fi
  chmod 0755 "$INSTALL_DIR" "${INSTALL_DIR}/reeve-go"

  setup_pepper

  if [[ ! -f "${DATA_DIR}/reevego.db" && -n "$ADMIN_PASS" ]]; then
    validate_username "$ADMIN_USER" || die "管理员用户名不合法"
    section "初始化首个管理员账号 (${ADMIN_USER})"
    # 通过环境变量向单引号子 shell 传参，彻底杜绝路径/用户名包含特殊字符时的命令注入
    printf '%s\n' "$ADMIN_PASS" | env \
      REEVEGO_INIT_BIN="${INSTALL_DIR}/reeve-go" \
      REEVEGO_INIT_DATA="${DATA_DIR}" \
      REEVEGO_INIT_USER="${ADMIN_USER}" \
      su -s /bin/sh reevego -c 'exec "$REEVEGO_INIT_BIN" server init --data-dir "$REEVEGO_INIT_DATA" --username "$REEVEGO_INIT_USER" --stdin'
    chmod 0700 "$DATA_DIR"
    ok "管理员账号 ${ADMIN_USER} 初始化完成（属主 reevego:reevego）"
  fi

  write_systemd_unit
  configure_firewall
  start_and_verify_service
  print_finish_banner
}

main "$@"
