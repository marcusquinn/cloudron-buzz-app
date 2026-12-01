#!/bin/bash
# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: 2026 Marcus Quinn

set -euo pipefail

readonly RUN_DIR="/run/buzz"
readonly STORAGE_ENDPOINT="http://127.0.0.1:9100"
readonly S3_CURL_CONFIG="${RUN_DIR}/s3/curl.conf"
readonly S3_BUCKET="buzz-data"
readonly FEATURE_ENABLED="true"
readonly ADMIN_HOST_FILE="/app/data/config/admin-host"
# The relay is public, so the admin API must always require NIP-98 signatures.
readonly ADMIN_AUTH_MODE="nip98"
readonly FQDN_PATTERN='^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$'
readonly PUSH_ENABLED_FILE="/app/data/config/push-enabled"
# Block's public gateway, exactly as upstream's deploy/compose template pins it.
readonly PUSH_GATEWAY_DELIVERY_URL="https://push.buzz.xyz/v1/deliveries/apns"

log() {
	local message="$1"
	printf "==> %s\n" "$message"
	return 0
}

warn() {
	local message="$1"
	printf "WARNING: %s\n" "$message" >&2
	return 0
}

# Prints the opted-in deployment-admin host only while it is still a Cloudron
# alias of this app. Anything else leaves the admin surface disabled.
configured_admin_host() {
	local host=""
	local alias_domain=""
	local alias_domains=()

	[[ -e "$ADMIN_HOST_FILE" || -L "$ADMIN_HOST_FILE" ]] || return 0
	if [[ -L "$ADMIN_HOST_FILE" || ! -f "$ADMIN_HOST_FILE" ]]; then
		warn "Ignoring ${ADMIN_HOST_FILE}: not a regular file. Run buzz-ctl admin-disable."
		return 0
	fi
	host=$(<"$ADMIN_HOST_FILE")
	host="${host//[[:space:]]/}"
	if [[ ! "$host" =~ $FQDN_PATTERN || "$host" == "${CLOUDRON_APP_DOMAIN:-}" ]]; then
		warn "Ignoring ${ADMIN_HOST_FILE}: not a valid alias domain. Run buzz-ctl admin-disable."
		return 0
	fi
	IFS=',' read -r -a alias_domains <<<"${CLOUDRON_ALIAS_DOMAINS:-}"
	for alias_domain in "${alias_domains[@]}"; do
		alias_domain="${alias_domain//[[:space:]]/}"
		if [[ "${alias_domain,,}" == "$host" ]]; then
			printf "%s" "$host"
			return 0
		fi
	done
	warn "Deployment-admin host ${host} is no longer a Cloudron alias of this app; the admin dashboard stays disabled. Re-add the alias or run buzz-ctl admin-disable."
	return 0
}

# Succeeds only when the operator opted in with buzz-ctl push-enable.
push_opted_in() {
	[[ -e "$PUSH_ENABLED_FILE" || -L "$PUSH_ENABLED_FILE" ]] || return 1
	if [[ -L "$PUSH_ENABLED_FILE" || ! -f "$PUSH_ENABLED_FILE" ]]; then
		warn "Ignoring ${PUSH_ENABLED_FILE}: not a regular file; mobile push stays disabled. Run buzz-ctl push-disable."
		return 1
	fi
	return 0
}

fail() {
	local message="$1"
	printf "ERROR: %s\n" "$message" >&2
	return 1
}

read_secret() {
	local file_path="$1"
	local label="$2"
	local value=""
	if [[ -L "$file_path" || ! -s "$file_path" ]]; then
		fail "${label} file is unavailable" || return 1
	fi
	value=$(<"$file_path")
	printf "%s" "$value"
	return 0
}

validate_service_urls() {
	case "${CLOUDRON_POSTGRESQL_URL:-}" in
	postgres://* | postgresql://*) ;;
	*) fail "CLOUDRON_POSTGRESQL_URL is missing or invalid" || return 1 ;;
	esac
	case "${CLOUDRON_REDIS_URL:-}" in
	redis://* | rediss://*) ;;
	*) fail "CLOUDRON_REDIS_URL is missing or invalid" || return 1 ;;
	esac
	return 0
}

# Signed S3 request; credentials stay in a private curl config, never argv.
# Prints only the HTTP status code.
s3_status() {
	local method="$1"
	local path="$2"
	local method_args=(--request "$method")
	# --request HEAD would wait for a body that never arrives; --head does not.
	[[ "$method" != HEAD ]] || method_args=(--head)
	curl --silent --max-time 10 --output /dev/null --write-out '%{http_code}' \
		--config "$S3_CURL_CONFIG" --aws-sigv4 "aws:amz:us-east-1:s3" \
		"${method_args[@]}" "${STORAGE_ENDPOINT}${path}" || return 1
	return 0
}

ensure_private_bucket() {
	local access_key="$1"
	local secret_key="$2"
	local attempt=0
	local max_attempts=90
	local code=""

	while ((attempt < max_attempts)); do
		if curl --fail --silent --show-error --max-time 2 "${STORAGE_ENDPOINT}/health/ready" >/dev/null 2>&1; then
			break
		fi
		((attempt += 1))
		sleep 1
	done
	if ((attempt >= max_attempts)); then
		fail "RustFS did not become ready within ${max_attempts} seconds" || return 1
	fi

	umask 077
	# Generated keys are hex; anything else could break curl config quoting.
	[[ "$access_key" =~ ^[0-9a-f]+$ && "$secret_key" =~ ^[0-9a-f]+$ ]] || { fail "RustFS credentials must be hexadecimal" || return 1; }
	[[ ! -L "$S3_CURL_CONFIG" ]] || { fail "Refusing symlinked S3 client config" || return 1; }
	printf 'user = "%s:%s"\n' "$access_key" "$secret_key" >"$S3_CURL_CONFIG" || return 1

	code=$(s3_status HEAD "/${S3_BUCKET}") || code=""
	if [[ "$code" == 404 ]]; then
		code=$(s3_status PUT "/${S3_BUCKET}") || code=""
	fi
	[[ "$code" == 200 ]] || { fail "Could not create the private Buzz object-storage bucket (HTTP ${code:-none})" || return 1; }
	# Remove any bucket policy; no policy means owner-only access.
	code=$(s3_status DELETE "/${S3_BUCKET}?policy") || code=""
	[[ "$code" == 204 || "$code" == 200 || "$code" == 404 ]] || { fail "Could not enforce the private Buzz bucket policy (HTTP ${code:-none})" || return 1; }
	code=$(curl --silent --max-time 10 --output /dev/null --write-out '%{http_code}' "${STORAGE_ENDPOINT}/${S3_BUCKET}") || code=""
	[[ "$code" == 403 ]] || { fail "Buzz bucket must refuse anonymous access (HTTP ${code:-none})" || return 1; }
	return 0
}

main() {
	local relay_private_key=""
	local owner_public_key=""
	local git_hook_secret=""
	local storage_access_key=""
	local storage_secret_key=""
	local admin_host=""

	validate_service_urls || return 1
	relay_private_key=$(read_secret /app/data/config/relay-private-key "relay private key") || return 1
	owner_public_key=$(read_secret /app/data/config/owner-public-key "owner public key") || return 1
	git_hook_secret=$(read_secret /app/data/config/git-hook-hmac-secret "Git hook HMAC secret") || return 1

	[[ ! -L /run/buzz/storage.json ]] || return 1
	[[ "$(jq -er '.active' /run/buzz/storage.json)" == rustfs ]] || { fail "No verified active object store" || return 1; }
	storage_access_key=$(read_secret /app/data/config/rustfs-access-key "RustFS access key") || return 1
	storage_secret_key=$(read_secret /app/data/config/rustfs-secret-key "RustFS secret key") || return 1

	export DATABASE_URL="${CLOUDRON_POSTGRESQL_URL}"
	export REDIS_URL="${CLOUDRON_REDIS_URL}"
	export RELAY_URL="wss://${CLOUDRON_APP_DOMAIN}"
	export BUZZ_PAIRING_RELAY_URL="wss://${CLOUDRON_APP_DOMAIN}/pair"
	export BUZZ_BIND_ADDR="127.0.0.1:3001"
	export BUZZ_HEALTH_PORT="8080"
	export BUZZ_METRICS_PORT="9102"
	export BUZZ_RELAY_PRIVATE_KEY="$relay_private_key"
	export RELAY_OWNER_PUBKEY="$owner_public_key"
	export BUZZ_REQUIRE_AUTH_TOKEN="$FEATURE_ENABLED"
	export BUZZ_REQUIRE_RELAY_MEMBERSHIP="$FEATURE_ENABLED"
	export BUZZ_ALLOW_NIP_OA_AUTH="$FEATURE_ENABLED"
	export BUZZ_CORS_ORIGINS="https://${CLOUDRON_APP_DOMAIN},tauri://localhost,http://tauri.localhost,https://tauri.localhost"
	export BUZZ_AUTO_MIGRATE="$FEATURE_ENABLED"
	export BUZZ_AUDIT_ENABLED="$FEATURE_ENABLED"
	export BUZZ_HUDDLE_AUDIO_AVAILABLE="$FEATURE_ENABLED"
	export BUZZ_MESH="off"
	export BUZZ_SERVE_GIT_WEB_GUI="$FEATURE_ENABLED"
	export BUZZ_WEB_DIR="/srv/buzz/web"
	export BUZZ_ADMIN_WEB_DIR="/srv/buzz/admin-web"
	export BUZZ_USAGE_METRICS_PER_COMMUNITY="off"
	export BUZZ_GIT_REPO_PATH="${RUN_DIR}/git-repos"
	export BUZZ_GIT_PACK_CACHE_PATH="${RUN_DIR}/git-pack-cache"
	export BUZZ_GIT_PACK_CACHE_MAX_BYTES="1073741824"
	export BUZZ_GIT_HOOK_HMAC_SECRET="$git_hook_secret"
	export BUZZ_GIT_CONFORMANCE_PROBE="$FEATURE_ENABLED"
	export BUZZ_S3_ENDPOINT="$STORAGE_ENDPOINT"
	export BUZZ_S3_ACCESS_KEY="$storage_access_key"
	export BUZZ_S3_SECRET_KEY="$storage_secret_key"
	export BUZZ_S3_BUCKET="$S3_BUCKET"
	export BUZZ_S3_REGION="us-east-1"
	export BUZZ_MEDIA_BASE_URL="https://${CLOUDRON_APP_DOMAIN}/media"
	export RUST_LOG="${RUST_LOG:-buzz_relay=info,buzz_db=info,buzz_media=info}"
	export HOME="$RUN_DIR"

	# Container environment overrides must never select the admin surface or
	# its authentication mode. The package never sets RELAY_OPERATOR_PUBKEYS:
	# any value disables owner-fallback Operator access.
	unset BUZZ_ADMIN_HOST BUZZ_ADMIN_AUTH BUZZ_ADMIN_TOKEN
	admin_host=$(configured_admin_host)
	if [[ -n "$admin_host" ]]; then
		export BUZZ_ADMIN_HOST="$admin_host"
		export BUZZ_ADMIN_AUTH="$ADMIN_AUTH_MODE"
		log "Deployment-admin dashboard enabled at https://${admin_host} (NIP-98)"
	else
		log "Deployment-admin host disabled"
	fi

	# Mobile push is an operator opt-in through buzz-ctl. Container environment
	# overrides must never enable it or redirect deliveries to another gateway.
	unset BUZZ_PUSH_ENABLED BUZZ_PUSH_GATEWAY_DELIVERY_URL BUZZ_PUSH_EXECUTOR_KEY_ID BUZZ_PUSH_GATEWAY_TIMEOUT_MS
	if push_opted_in; then
		export BUZZ_PUSH_ENABLED="$FEATURE_ENABLED"
		export BUZZ_PUSH_GATEWAY_DELIVERY_URL="$PUSH_GATEWAY_DELIVERY_URL"
		log "Mobile push enabled through ${PUSH_GATEWAY_DELIVERY_URL}"
	else
		export BUZZ_PUSH_ENABLED="false"
		export BUZZ_PUSH_GATEWAY_DELIVERY_URL=""
		log "Mobile push disabled"
	fi

	ensure_private_bucket "$storage_access_key" "$storage_secret_key" || return 1
	log "Launching Buzz relay at wss://${CLOUDRON_APP_DOMAIN}"
	return 0
}

main "$@"
exec /app/code/bin/buzz-relay
