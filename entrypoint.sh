#!/bin/bash
set -e

USER_HOME="/home/${USERNAME}"
AGENT_DIR="$USER_HOME/.pi/agent"
MODELS_JSON="$AGENT_DIR/models.json"

# --- Align the in-container user with the host user (volume UID/GID consolidation) ---
# Files in the bind-mounted /workspace are owned by whatever UID/GID the container
# user has. If that doesn't match the host user, the host can't read/write the files
# the agent creates (and vice versa). Resolve the target IDs and remap the user
# before anything else touches the volume. Precedence:
#   1. HOST_UID / HOST_GID env (set by docker-compose / yolobox-redeploy.sh), else
#   2. the current owner of the /workspace mount (skipped when root-owned), else
#   3. keep the image default (1000).
CURRENT_UID="$(id -u "${USERNAME}")"
CURRENT_GID="$(id -g "${USERNAME}")"

TARGET_UID="${HOST_UID:-}"
TARGET_GID="${HOST_GID:-}"

if [ -d /workspace ]; then
    WS_UID="$(stat -c '%u' /workspace 2>/dev/null || echo "")"
    WS_GID="$(stat -c '%g' /workspace 2>/dev/null || echo "")"
    [ -z "$TARGET_UID" ] && [ -n "$WS_UID" ] && [ "$WS_UID" != "0" ] && TARGET_UID="$WS_UID"
    [ -z "$TARGET_GID" ] && [ -n "$WS_GID" ] && [ "$WS_GID" != "0" ] && TARGET_GID="$WS_GID"
fi

TARGET_UID="${TARGET_UID:-$CURRENT_UID}"
TARGET_GID="${TARGET_GID:-$CURRENT_GID}"

if [ "$TARGET_GID" != "$CURRENT_GID" ]; then
    echo "entrypoint: remapping ${USERNAME} GID ${CURRENT_GID} -> ${TARGET_GID}"
    groupmod -g "$TARGET_GID" "${USERNAME}" 2>/dev/null \
        || echo "entrypoint: warning - could not set GID ${TARGET_GID} (already in use?)" >&2
fi
if [ "$TARGET_UID" != "$CURRENT_UID" ]; then
    echo "entrypoint: remapping ${USERNAME} UID ${CURRENT_UID} -> ${TARGET_UID}"
    usermod -u "$TARGET_UID" "${USERNAME}" 2>/dev/null \
        || echo "entrypoint: warning - could not set UID ${TARGET_UID} (already in use?)" >&2
fi

# Reconcile home ownership with the user's effective UID/GID by STATE, not by
# event: an image built with different IDs, a chown interrupted on an earlier
# boot, or a persisted store seeded from another box can all leave the user
# (e.g. 1001) and its home (1000/1000) out of sync even when no remap happens
# this boot. Only mismatched files are touched, so this is cheap when clean.
EFFECTIVE_UID="$(id -u "${USERNAME}")"
EFFECTIVE_GID="$(id -g "${USERNAME}")"
find "$USER_HOME" -xdev \( ! -uid "$EFFECTIVE_UID" -o ! -gid "$EFFECTIVE_GID" \) \
    -exec chown -h "${EFFECTIVE_UID}:${EFFECTIVE_GID}" {} + 2>/dev/null || true

# When a remap actually happened this boot, also re-own /workspace files written
# under the previous UID/GID (the volume can hold files from many owners, so it
# is only safe to move the ones we know belonged to the old identity).
if [ "$EFFECTIVE_UID" != "$CURRENT_UID" ] || [ "$EFFECTIVE_GID" != "$CURRENT_GID" ]; then
    find /workspace -xdev \( -uid "$CURRENT_UID" -o -gid "$CURRENT_GID" \) \
        -exec chown -h "${EFFECTIVE_UID}:${EFFECTIVE_GID}" {} + 2>/dev/null || true
fi

# Ensure the workspace root itself is owned by the (possibly remapped) user.
chown "${USERNAME}:${USERNAME}" /workspace 2>/dev/null || true

# Persist selected home files/dirs on the /workspace volume by symlinking them
# from $USER_HOME into /workspace/.home. /workspace is a host-mounted volume, so
# this can only happen at container start (not during image build).
#
# On first run we seed the persistent copy from whatever was baked into the image
# (e.g. .tmux.conf, .bash_history, .pi, .tmux/tpm), then replace the home path with
# a symlink. On later runs the persistent copy already exists and is reused as-is.
WORKSPACE_HOME="/workspace/.home"
# Files that may not exist until a tool creates them (dangling symlink is fine).
LINK_FILES=(.tmux.conf .claude.json .bash_history)
# Directories: ensure the symlink target exists so tools can write into it.
LINK_DIRS=(.tmux .pi .claude .local/share/tmux/resurrect)

# Image-owned parts of ~/.pi: every direct child of these directories in the image.
PI_SHIPPED_PARENTS=(agent/extensions agent/skills)
PI_SHIPPED_LIST=".yolobox-shipped"
PI_SHIPPED_STAMP=".yolobox-shipped-stamp"

list_shipped_pi() {
    local root="$1" parent entry
    for parent in "${PI_SHIPPED_PARENTS[@]}"; do
        for entry in "$root/$parent"/*; do
            if [ -L "$entry" ] || [ -d "$entry" ]; then
                echo "$parent/$(basename "$entry")"
            fi
        done
    done
    return 0
}

# A link the image ships into its extension store (Dockerfile: PI_EXTENSIONS), as opposed to a
# link someone else made (lifecycle skills), which is never touched.
is_image_link() {
    [ -L "$1" ] || return 1
    case "$(readlink "$1")" in
        "${PI_EXTENSIONS:-/opt/yolobox/pi-extensions}"/*) return 0 ;;
    esac
    return 1
}

stamp_shipped_pi() {
    local root="$1" parent
    for parent in "${PI_SHIPPED_PARENTS[@]}"; do
        if [ -d "$root/$parent" ]; then
            find "$root/$parent" -printf "$parent/%P %s %T@\n"
        fi
    done | sort | sha1sum | cut -d' ' -f1
}

# Bring image-owned ~/.pi content from a new container's image copy ($1) into the persisted
# copy ($2). A shipped link (an extension) is put in place as a link, replacing an older copied
# directory; a shipped directory (a skill) is copied over; items an earlier image shipped and
# this one does not are removed. Links someone else made, and anything not on the shipped
# lists, are left alone.
refresh_shipped_pi() {
    local src="$1" dst="$2" stamp name keep
    stamp="$(stamp_shipped_pi "$src")"
    if [ -f "$dst/$PI_SHIPPED_STAMP" ] && [ "$(cat "$dst/$PI_SHIPPED_STAMP")" = "$stamp" ]; then
        return 0
    fi
    echo "entrypoint: refreshing image-owned ~/.pi content (extensions, shipped skills)"
    local new_list
    new_list="$(list_shipped_pi "$src")"
    while IFS= read -r name; do
        [ -n "$name" ] || continue
        if [ -L "$dst/$name" ] && ! is_image_link "$dst/$name"; then continue; fi
        if [ -L "$src/$name" ]; then
            if [ "$(readlink "$dst/$name" 2>/dev/null)" = "$(readlink "$src/$name")" ]; then continue; fi
            mkdir -p "$(dirname "$dst/$name")"
            rm -rf "${dst:?}/$name"
            cp -a "$src/$name" "$dst/$name"
            continue
        fi
        keep=""
        if [ -f "$dst/$name/config.json" ]; then
            keep="$(mktemp)"
            cp -p "$dst/$name/config.json" "$keep"
        fi
        mkdir -p "$(dirname "$dst/$name")"
        rm -rf "${dst:?}/$name"
        cp -a "$src/$name" "$dst/$name"
        if [ -n "$keep" ]; then mv "$keep" "$dst/$name/config.json"; fi
    done <<< "$new_list"
    if [ -f "$dst/$PI_SHIPPED_LIST" ]; then
        while IFS= read -r name; do
            case "$name" in
                *..*) continue ;;
                agent/extensions/?*|agent/skills/?*) ;;
                *) continue ;;
            esac
            if grep -qxF -- "$name" <<< "$new_list"; then continue; fi
            if [ -L "$dst/$name" ] && ! is_image_link "$dst/$name"; then continue; fi
            echo "entrypoint: removing $name (no longer shipped by the image)"
            rm -rf "${dst:?}/$name"
        done < "$dst/$PI_SHIPPED_LIST"
    fi
    printf '%s\n' "$new_list" > "$dst/$PI_SHIPPED_LIST"
    echo "$stamp" > "$dst/$PI_SHIPPED_STAMP"
}

link_persisted_item() {
    local item="$1" kind="$2"
    local src="$USER_HOME/$item"
    local dst="$WORKSPACE_HOME/$item"

    # Ensure parent dirs exist for nested items (e.g. .local/share/tmux/resurrect).
    mkdir -p "$(dirname "$dst")" "$(dirname "$src")"

    if [ ! -e "$dst" ]; then
        if [ -e "$src" ] && [ ! -L "$src" ]; then
            # Seed persistent copy from the image-baked content.
            if [ "$item" = ".pi" ]; then
                stamp_shipped_pi "$src" > "$src/$PI_SHIPPED_STAMP"
                list_shipped_pi "$src" > "$src/$PI_SHIPPED_LIST"
            fi
            mv "$src" "$dst"
        elif [ "$kind" = "dir" ]; then
            mkdir -p "$dst"
        fi
    elif [ "$item" = ".pi" ] && [ -d "$src" ] && [ ! -L "$src" ]; then
        # New container on an existing workspace: the image copy may be newer.
        refresh_shipped_pi "$src" "$dst"
    fi

    # Replace any real file/dir/stale symlink in the home dir with the symlink.
    [ ! -L "$src" ] && rm -rf "$src"
    ln -sfn "$dst" "$src"

    # For nested items, ensure the home-side parent chain we created is owned by
    # the user (mkdir as root would otherwise leave root-owned dirs).
    case "$item" in
        */*) chown -R "${USERNAME}:${USERNAME}" "$USER_HOME/${item%%/*}" 2>/dev/null || true ;;
    esac
}

mkdir -p "$WORKSPACE_HOME"
for item in "${LINK_FILES[@]}"; do link_persisted_item "$item" file; done
for item in "${LINK_DIRS[@]}";  do link_persisted_item "$item" dir;  done
# Copies seeded by an image built from a CRLF clone stay in the workspace across rebuilds.
yolobox-strip-crlf "$WORKSPACE_HOME/.tmux.conf" "$WORKSPACE_HOME/.bash_history" 2>&1 | sed 's/^/entrypoint: /'
chown -R "${USERNAME}:${USERNAME}" "$WORKSPACE_HOME"
for item in "${LINK_FILES[@]}" "${LINK_DIRS[@]}"; do
    chown -h "${USERNAME}:${USERNAME}" "$USER_HOME/$item" 2>/dev/null || true
done

if [ "${INSTALL_PI}" = "true" ]; then
    mkdir -p "$AGENT_DIR"
    
    # LLM_ENDPOINT is the base URL without /v1 (e.g., http://127.0.0.1:8001)
    # We'll auto-discover models from the /v1/models endpoint
    if [ -n "${LLM_ENDPOINT}" ]; then
        # Remove trailing slash if present
        LLM_ENDPOINT="${LLM_ENDPOINT%/}"

        # Transport for the generated provider. Defaults to the built-in
        # openai-completions. Set LLM_API=anthropic-no-timeout for a slow endpoint
        # (big model on slow hardware) that speaks the Anthropic Messages protocol;
        # that api is provided by the anthropic-no-timeout extension.
        LLM_API="${LLM_API:-openai-completions}"

        echo "entrypoint: fetching models from ${LLM_ENDPOINT}/v1/models (api=${LLM_API})"
        
        # Fetch models from OpenAI-compatible endpoint (include API key if provided)
        CURL_ARGS=(--max-time 10 -s "${LLM_ENDPOINT}/v1/models")
        if [ -n "${LLM_API_KEY:-}" ]; then
            CURL_ARGS+=(-H "Authorization: Bearer ${LLM_API_KEY}")
        fi
        MODELS_RESPONSE=$(curl "${CURL_ARGS[@]}" 2>/dev/null || echo "")
        
        if [ -n "${MODELS_RESPONSE}" ] && echo "${MODELS_RESPONSE}" | jq -e '.data' >/dev/null 2>&1; then
            # Successfully fetched models - generate the "work" provider using ${LLM_API}
            echo "entrypoint: discovered $(echo "${MODELS_RESPONSE}" | jq '.data | length') models"

            # Generate models.json with discovered models under the selected api.
            # maxTokens is set explicitly: the anthropic-no-timeout transport derives its
            # request max_tokens from model.maxTokens, so leaving it unset breaks that api.
            # Note: baseUrl does NOT include /v1 - the SDK adds it internally
            cat > "$MODELS_JSON" << EOF
{
  "providers": {
    "work": {
      "baseUrl": "${LLM_ENDPOINT}",
      "api": "${LLM_API}",
      "apiKey": "${LLM_API_KEY:-not-needed-for-local}",
      "models": $(echo "${MODELS_RESPONSE}" | jq '[.data[] | {
        id: .id,
        name: (.id | split("/") | .[-1]),
        reasoning: false,
        input: ["text", "image"],
        cost: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0 },
        contextWindow: (.context_window // 131072),
        maxTokens: 8192
      }]')
    }
  }
}
EOF
            echo "entrypoint: generated $MODELS_JSON with discovered models"
        else
            echo "entrypoint: warning - failed to fetch models from ${LLM_ENDPOINT}/v1/models" >&2
            echo "entrypoint: check LLM_ENDPOINT is correct, server is running, and API key is valid" >&2
            # Fall through to default config
        fi
    fi
    
    # If models.json doesn't exist yet, create a default config
    if [ ! -f "$MODELS_JSON" ]; then
        echo "entrypoint: could not auto-discover models, creating default config"
        cat > "$MODELS_JSON" << 'EOF'
{
  "providers": {
    "work": {
      "baseUrl": "http://localhost:11434",
      "api": "openai-completions",
      "apiKey": "not-needed",
      "models": [
        {
          "id": "default",
          "name": "Default Model",
          "reasoning": false,
          "input": ["text", "image"],
          "cost": { "input": 0, "output": 0, "cacheRead": 0, "cacheWrite": 0 },
          "contextWindow": 32000,
          "maxTokens": 8192
        }
      ]
    }
  }
}
EOF
        echo "entrypoint: created default $MODELS_JSON - edit to configure your models"
    fi

    # pi-subagents extension: subagents spawn as isolated `pi` processes, so they need to be
    # told which local model to use and (when the model's api comes from an extension) which
    # provider extension to load. Generate its config.json from the discovered model + transport.
    SUBAGENT_EXT_DIR="$AGENT_DIR/extensions/pi-subagents"
    if [ -f "$SUBAGENT_EXT_DIR/index.ts" ]; then
        SUBAGENT_MODEL_ID="$(echo "${MODELS_RESPONSE:-}" | jq -r '.data[0].id // empty' 2>/dev/null || echo "")"
        # No discovery this start: models.json may still list real models from an earlier one.
        if [ -z "$SUBAGENT_MODEL_ID" ]; then
            SUBAGENT_MODEL_ID="$(jq -r '.providers.work.models[0].id // empty' "$MODELS_JSON" 2>/dev/null || echo "")"
        fi
        [ -z "$SUBAGENT_MODEL_ID" ] && SUBAGENT_MODEL_ID="default"
        if [ "${LLM_API:-openai-completions}" = "anthropic-no-timeout" ]; then
            SUBAGENT_EXTRA='["anthropic-no-timeout"]'
        else
            SUBAGENT_EXTRA='[]'
        fi
        # If the combined pi-searxng extension is built, point the web_search/web_fetch
        # tools at it (both map to the same entry so the child loads it once).
        SUBAGENT_TOOLEXT='{}'
        if [ -f "$AGENT_DIR/extensions/pi-searxng/dist/index.js" ]; then
            SUBAGENT_TOOLEXT='{"internet_search":"pi-searxng/dist/index.js","web_fetch":"pi-searxng/dist/index.js"}'
        fi
        echo "entrypoint: writing pi-subagents config (model=work/${SUBAGENT_MODEL_ID}, extraExtensions=${SUBAGENT_EXTRA}, toolExtensions=${SUBAGENT_TOOLEXT})"
        jq -n \
          --arg model "work/${SUBAGENT_MODEL_ID}" \
          --argjson extra "${SUBAGENT_EXTRA}" \
          --argjson te "${SUBAGENT_TOOLEXT}" \
          '{maxConcurrency: 4, modelOverride: $model, extraExtensions: $extra, toolExtensions: $te}' \
          > "$SUBAGENT_EXT_DIR/config.json"
    fi

    # pi-searxng: write config.json from SEARXNG_URL. SSH logins don't inherit the container
    # env, so the extension can't rely on $SEARXNG_URL at runtime — bake it into the config.
    SEARXNG_EXT_DIR="$AGENT_DIR/extensions/pi-searxng"
    if [ -f "$SEARXNG_EXT_DIR/dist/index.js" ] && [ -n "${SEARXNG_URL:-}" ]; then
        echo "entrypoint: writing pi-searxng config (searxngUrl=${SEARXNG_URL%/})"
        jq -n --arg url "${SEARXNG_URL%/}" '{searxngUrl: $url}' > "$SEARXNG_EXT_DIR/config.json"
    fi

    # $USER_HOME/.pi is a symlink into the persisted /workspace/.home (see linking above).
    # `chown -R` does NOT traverse a symlinked top-level argument, so chowning the symlink
    # is a no-op on the real files: models.json (and any dir mkdir'd here by root) would stay
    # root-owned and unreadable by $USERNAME once chmod 600'd. Chown the real target instead.
    chown -R "${USERNAME}:${USERNAME}" "$WORKSPACE_HOME/.pi"
    chmod 600 "$MODELS_JSON"
fi

# --- Claude Code local-LLM settings (optional, gated by CLAUDE_LOCAL_LLM) ---
# When CLAUDE_LOCAL_LLM=true, point Claude Code at a local Anthropic Messages-compatible
# endpoint by generating ~/.claude/settings.json. Base URL / token default to the same
# LLM_ENDPOINT / LLM_API_KEY used for pi (override with CLAUDE_BASE_URL / CLAUDE_AUTH_TOKEN).
# The model defaults to the first model discovered at the endpoint (override with CLAUDE_MODEL).
# ANTHROPIC_BASE_URL must NOT include /v1 - Claude Code appends it.
if [ "${CLAUDE_LOCAL_LLM:-}" = "true" ]; then
    CLAUDE_DIR="$USER_HOME/.claude"
    CLAUDE_SETTINGS="$CLAUDE_DIR/settings.json"
    mkdir -p "$CLAUDE_DIR"

    CC_BASE_URL="${CLAUDE_BASE_URL:-${LLM_ENDPOINT:-}}"
    CC_BASE_URL="${CC_BASE_URL%/}"
    CC_TOKEN="${CLAUDE_AUTH_TOKEN:-${LLM_API_KEY:-not-needed}}"
    CC_MODEL="${CLAUDE_MODEL:-}"

    # Auto-discover the model id from the endpoint when not set explicitly.
    if [ -z "$CC_MODEL" ] && [ -n "$CC_BASE_URL" ]; then
        DISC_ARGS=(--max-time 10 -s "${CC_BASE_URL}/v1/models")
        [ "$CC_TOKEN" != "not-needed" ] && DISC_ARGS+=(-H "Authorization: Bearer ${CC_TOKEN}")
        CC_MODEL="$(curl "${DISC_ARGS[@]}" 2>/dev/null | jq -r '.data[0].id // empty' 2>/dev/null || echo "")"
    fi

    if [ -z "$CC_BASE_URL" ] || [ -z "$CC_MODEL" ]; then
        echo "entrypoint: warning - CLAUDE_LOCAL_LLM=true but base URL or model could not be resolved; skipping settings.json" >&2
        echo "entrypoint: set CLAUDE_BASE_URL/LLM_ENDPOINT and CLAUDE_MODEL (or ensure {base}/v1/models is reachable)" >&2
    else
        echo "entrypoint: writing Claude Code local-LLM settings (model=${CC_MODEL}, base=${CC_BASE_URL})"
        cat > "$CLAUDE_SETTINGS" << EOF
{
  "env": {
    "ANTHROPIC_BASE_URL": "${CC_BASE_URL}",
    "ANTHROPIC_AUTH_TOKEN": "${CC_TOKEN}",
    "ANTHROPIC_MODEL": "${CC_MODEL}",
    "ANTHROPIC_SMALL_FAST_MODEL": "${CC_MODEL}",
    "ANTHROPIC_DEFAULT_OPUS_MODEL": "${CC_MODEL}",
    "ANTHROPIC_DEFAULT_SONNET_MODEL": "${CC_MODEL}",
    "ANTHROPIC_DEFAULT_HAIKU_MODEL": "${CC_MODEL}",
    "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1"
  },
  "theme": "dark",
  "skipDangerousModePermissionPrompt": true
}
EOF
        # Chown the file directly (not -R on the symlinked ~/.claude) and lock it down
        # since it holds the auth token.
        chown "${USERNAME}:${USERNAME}" "$CLAUDE_SETTINGS"
        chmod 600 "$CLAUDE_SETTINGS"
    fi
fi

# --- Browser MCP servers and the box-browser skill (with the browser stack) ---
# Registered for Claude Code (~/.claude.json, user scope) and pi (~/.pi/agent/mcp.json), both
# `mcpServers` maps. Without the stack, only entries this block made (command browser-mcp) and its
# skill links are removed; nothing else in those files is touched.
BROWSER_SKILL=/opt/yolobox/skills/box-browser

edit_mcp_json() {   # edit_mcp_json <file> <jq filter>
    local file="$1" filter="$2" tmp
    [ -e "$file" ] || [ -L "$file" ] || return 0
    [ -s "$file" ] || echo '{}' > "$file"
    tmp="$(mktemp)"
    if jq "$filter" "$file" > "$tmp" 2>/dev/null; then
        cat "$tmp" > "$file"
    else
        echo "entrypoint: warning - $file is not valid JSON; browser MCP servers not updated there" >&2
    fi
    rm -f "$tmp"
    chown "${USERNAME}:${USERNAME}" "$file"
}

MCP_FILES=("$USER_HOME/.claude.json")
command -v pi >/dev/null 2>&1 && MCP_FILES+=("$USER_HOME/.pi/agent/mcp.json")
SKILL_DIRS=("$USER_HOME/.claude/skills")
command -v pi >/dev/null 2>&1 && SKILL_DIRS+=("$USER_HOME/.pi/agent/skills")

if [ "${INSTALL_BROWSER:-false}" = "true" ]; then
    for f in "${MCP_FILES[@]}"; do
        if [ ! -s "$f" ]; then echo '{}' > "$f"; chmod 600 "$f"; fi
        edit_mcp_json "$f" '.mcpServers.playwright = {"type":"stdio","command":"browser-mcp","args":["playwright"],"env":{}}
            | .mcpServers["chrome-devtools"] = {"type":"stdio","command":"browser-mcp","args":["devtools"],"env":{}}'
    done
    for d in "${SKILL_DIRS[@]}"; do
        mkdir -p "$d"
        ln -sfn "$BROWSER_SKILL" "$d/box-browser"
        chown -h "${USERNAME}:${USERNAME}" "$d" "$d/box-browser"
    done
else
    for f in "${MCP_FILES[@]}"; do
        if [ -s "$f" ] && jq -e '[.mcpServers // {} | .[] | select(.command == "browser-mcp")] | length > 0' "$f" >/dev/null 2>&1; then
            edit_mcp_json "$f" '.mcpServers |= with_entries(select(.value.command != "browser-mcp"))'
        fi
    done
    for d in "${SKILL_DIRS[@]}"; do
        if [ "$(readlink "$d/box-browser" 2>/dev/null)" = "$BROWSER_SKILL" ]; then rm -f "$d/box-browser"; fi
    done
fi

# --- Project-lifecycle skills (optional, gated by LIFECYCLE_SKILLS) ---
# The settings file lets a manual `lifecycle-skills-update` in an SSH session, which does not
# inherit this environment, use the same repository and ref.
if [ "${LIFECYCLE_SKILLS:-false}" = "true" ]; then
    mkdir -p /etc/yolobox
    {
        printf 'LIFECYCLE_SKILLS_REPO=%q\n' "${LIFECYCLE_SKILLS_REPO:-}"
        printf 'LIFECYCLE_SKILLS_REF=%q\n' "${LIFECYCLE_SKILLS_REF:-}"
    } > /etc/yolobox/lifecycle-skills.env
    chmod 644 /etc/yolobox/lifecycle-skills.env
    if ! su - "${USERNAME}" -c /usr/local/bin/lifecycle-skills-update; then
        echo "entrypoint: warning - lifecycle skills not updated (see the message above)" >&2
        echo "entrypoint: run 'lifecycle-skills-update' in the box to retry" >&2
    fi
fi

# --- SSH host keys ---
# Kept with the workspace, so a box keeps its SSH identity across rebuilds and recreates and a new
# workspace gets its own. They are copied into /etc/ssh rather than used in place because sshd
# refuses keys others can read, and some host mounts (Docker Desktop's Windows folders) do not keep
# Unix permissions.
HOST_KEYS=/workspace/.ssh-host-keys
mkdir -p "$HOST_KEYS"
chown root:root "$HOST_KEYS"
chmod 700 "$HOST_KEYS"
rm -f /etc/ssh/ssh_host_*
cp "$HOST_KEYS"/ssh_host_* /etc/ssh/ 2>/dev/null || true
# Generates only the key types the workspace does not have yet.
if [ -n "$(ssh-keygen -A)" ]; then
    echo "entrypoint: generated new SSH host keys in $HOST_KEYS"
fi
cp /etc/ssh/ssh_host_* "$HOST_KEYS"/
chown root:root /etc/ssh/ssh_host_* "$HOST_KEYS"/ssh_host_*
chmod 600 /etc/ssh/ssh_host_*_key "$HOST_KEYS"/ssh_host_*_key
chmod 644 /etc/ssh/ssh_host_*_key.pub "$HOST_KEYS"/ssh_host_*_key.pub

exec "$@"
