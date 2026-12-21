# Shared by Bash and Zsh. Return only known directory names.
supported_platforms() {
    printf 'Supported systems: macOS, Bluefin and Ubuntu.\n'
}

dotfiles_platform() {
    case "$1" in
        Darwin|darwin*) printf 'macos\n' ;;
        Linux|linux*) linux_platform "${2:-/etc/os-release}" ;;
        *) return 1 ;;
    esac
}

linux_platform() {
    local release_file=${1:-/etc/os-release} ID='' ID_LIKE='' NAME=''
    [[ -r "$release_file" ]] || return 1
    # os-release is a shell-compatible file provided by the operating system.
    # shellcheck source=/etc/os-release
    source "$release_file" || return 1
    case "$ID:$NAME" in
        *bluefin*|*Bluefin*) printf 'bluefin\n' ;;
        # Keep the existing Ubuntu-family fallback for compatible installations.
        ubuntu:*|debian:*) printf 'ubuntu\n' ;;
        *)
            case " $ID_LIKE " in
                *' ubuntu '*|*' debian '*) printf 'ubuntu\n' ;;
                *) return 1 ;;
            esac
            ;;
    esac
}
