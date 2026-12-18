# welcome
# echo Life is short, play more!
life-progress-cli

export ZSH="$HOME/.oh-my-zsh"

# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
# ZSH_THEME="spaceship"

# load plugins
plugins=(
	git
	vi-mode
	zsh-autosuggestions
	autojump
)

source $ZSH/oh-my-zsh.sh

# User configuration

# Codex uses the Metarouter provider without storing its API key in config.toml.
# alias v=nvim
# alias vi=nvim
alias nvm=fnm
alias v=nvim
alias proxy_on="export https_proxy=http://127.0.0.1:7891 http_proxy=http://127.0.0.1:7891 all_proxy=socks5://127.0.0.1:7891"
alias proxy_off="export http_proxy=''; export https_proxy=''; export all_prosy=''"
alias signme="git config --local user.name 'liwuhou' && git config --local user.email 'hugewilliam@foxmail.com'"
alias rr="nr run"
alias rb="nr run build"
alias r="nr run"
alias "v."="nvim ."
alias h="herdr"
# omp 模型组合预设（overlay，不改全局配置；预设文件在 ~/.dotfiles/omp/presets/）
alias o="omp"
alias oc="omp -c"
alias or="omp -r"
alias ou="omp update"
alias ompq="omp --config ~/.dotfiles/omp/presets/qwen.yml"
alias ompg="omp --config ~/.dotfiles/omp/presets/gpt.yml"
alias ompk="omp --config ~/.dotfiles/omp/presets/kimi.yml"
alias ompc="omp --config ~/.dotfiles/omp/presets/cheap.yml"

# 终端内 Codex CLI 也走同一把 key（GUI 版由 LaunchAgent 注入）
export METAROUTER_API_KEY="$(~/.dotfiles/omp/scripts/metarouter-key.sh 2>/dev/null)"

# 切换 metarouter API key（指针文件 ~/.omp/metarouter-key，新 session 生效）
ompkey() {
  local pointer=~/.omp/metarouter-key
  local -A keys=(default pi/metarouter primary pi/metarouter shupin shupin)
  if [[ $# -eq 0 ]]; then
    echo "active: $(cat "$pointer" 2>/dev/null || echo pi/metarouter)"
    echo "available: ${(k)keys}"
    return
  fi
  local service=${keys[$1]:-$1}
  local key
  # 先校验再写指针：写在前面的旧写法在校验失败时会把指针停在无效服务上，
  # 之后 omp 与每个新 shell 都静默拿到空 key（表现为 omp 完全不可用）。
  if ! key=$(~/.dotfiles/omp/scripts/metarouter-key.sh "$service" 2>/dev/null) || [[ -z "$key" ]]; then
    echo "warning: keychain 读取失败: $service（指针文件未改动，仍是 $(cat "$pointer" 2>/dev/null || echo pi/metarouter)）" >&2
    return 1
  fi
  echo "$service" > "$pointer"
  echo "metarouter key -> $service（omp 新 session 生效）"
  # 同步兜底文件（0600）：SSH 会话 / 重启后 keychain 未解锁时 omp 靠它取 key
  local fallback=~/.omp/metarouter-key-value
  if (umask 077; printf '%s\n%s\n' "$service" "$key" > "$fallback") && chmod 600 "$fallback"; then
    echo "兜底文件已更新（~/.omp/metarouter-key-value，供 SSH/重启后使用）"
  fi
  launchctl setenv METAROUTER_API_KEY "$key" && echo "codex env 已同步（重启 Codex 生效）"
}


export XIAOE_REGISTRY="http://111.230.199.61:6888/"
export PATH="$HOME/.local/bin:$PATH"

# pnpm
export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
# pnpm end

# mongodb
export PATH="$HOME/Opt/mongodb/bin:$HOME/Opt/mongosh/bin:$PATH"
# mongodb end

# proxy 
proxy_on

#rs proxy
export RUSTUP_DIST_SERVER="https://rsproxy.cn" 
export RUSTUP_UPDATE_ROOT="https://rsproxy.cn/rustup"

#opencode
export PATH="$HOME/opencode:$PATH"

# fnm init
export PATH="$HOME/Library/Application Support/fnm:$PATH"
eval "$(fnm env --use-on-cd)"

# pyenv
export PYENV_ROOT="${PYENV_ROOT:-$HOME/.pyenv}"
export PATH="$PYENV_ROOT/shims:$PATH"

# starship
eval "$(starship init zsh)"

# init
# brew install bat
if [ "$(command -v bat)" ]; then
	unalias -m 'cat'
	alias cat='bat --theme="Visual Studio Dark+"'
fi
# cargo install exa
if [ "$(command -v exa)" ]; then
	unalias -m 'll'
	unalias -m 'l'
	unalias -m 'la'
	unalias -m 'ls'
	alias ls="exa -G --color auto --icons -a -s type"
	alias ll="exa -l --color always --icons -a -s type"
fi
alias lg="ls -a |grep"

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# Added by Windsurf
export PATH="$HOME/.codeium/windsurf/bin:$PATH"

# Added by Antigravity
export PATH="$HOME/.antigravity/antigravity/bin:$PATH"

if (( $+commands[brew] )); then
  zsh_syntax_highlighting_path="$(brew --prefix zsh-syntax-highlighting 2>/dev/null)/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
  if [[ -r "$zsh_syntax_highlighting_path" ]]; then
    source "$zsh_syntax_highlighting_path"

    # One Dark sets ANSI black (palette 0) == background (#282c34), so the
    # default `comment` style (fg=black,bold) renders invisible. That style is
    # also used for parameter-elision — a bare `$VAR` whose expansion is empty
    # (e.g. `$ENV` when ENV is unset) gets painted with it, so typing `$ENV` at
    # the prompt vanishes. Point it at the One Dark gutter grey (#5c6370, the
    # bright-black slot) instead.
    ZSH_HIGHLIGHT_STYLES[comment]=fg=#5c6370
  fi
  unset zsh_syntax_highlighting_path
fi

if [[ -s "$HOME/.gvm/scripts/gvm" ]]; then
  # GVM scans the current directory tree during initialization; defer that
  # cost until Go/GVM is actually used.
  _gvm_load() {
    unset -f gvm go 2>/dev/null
    source "$HOME/.gvm/scripts/gvm"
  }
  gvm() {
    _gvm_load
    gvm "$@"
  }
  go() {
    _gvm_load
    command go "$@"
  }
fi
export ECLI_REGISTRY_URL="https://cli-tool-registry-1252524126.cos.ap-shanghai.myqcloud.com/ecli/registry.yaml"

# fnm
FNM_PATH="/opt/homebrew/opt/fnm/bin"
if [ -d "$FNM_PATH" ]; then
  eval "$(fnm env --shell zsh)"
fi


# Added by Antigravity CLI installer
export PATH="/Users/leeliu/.local/bin:$PATH"

# CNB CLI
if [[ -r "$HOME/.cnb_token" ]]; then
  export CNB_TOKEN="$(tr -d '[:space:]' < "$HOME/.cnb_token")"
  export CNB_API_ENDPOINT="https://api.cnb.cool"
fi
