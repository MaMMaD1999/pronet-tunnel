#!/usr/bin/env bash
set -euo pipefail

case "${1:-}" in
    '') launcher_only=false ;;
    --launcher-only) launcher_only=true ;;
    *) printf 'Usage: install.sh [--launcher-only]\n' >&2; exit 2 ;;
esac

as_root=()
if (( EUID != 0 )); then
    as_root=(sudo)
fi

scratch=$(mktemp -d)
trap 'rm -f -- "$scratch/pronet" "$scratch/pronet.sh" "$scratch/SHA256.txt"; rmdir -- "$scratch"' EXIT

cat > "$scratch/pronet" <<'LAUNCHER'
#!/usr/bin/env bash
if (( EUID == 0 )); then
    exec /bin/bash /root/pronet.sh "$@"
fi
exec sudo /bin/bash /root/pronet.sh "$@"
LAUNCHER

launcher=/usr/local/bin/pronet
if "${as_root[@]}" test -L "$launcher" || "${as_root[@]}" test -e "$launcher"; then
    if "${as_root[@]}" test -L "$launcher" || ! "${as_root[@]}" cmp -s "$scratch/pronet" "$launcher"; then
        printf 'An existing command at %s differs. Move it before installing.\n' "$launcher" >&2
        exit 1
    fi
fi

if "$launcher_only"; then
    "${as_root[@]}" test -f /root/pronet.sh
else
    base=https://raw.githubusercontent.com/MaMMaD1999/pronet-tunnel/main
    curl -fsSLo "$scratch/pronet.sh" "$base/pronet.sh"
    curl -fsSLo "$scratch/SHA256.txt" "$base/SHA256.txt"
    (cd "$scratch" && sha256sum -c SHA256.txt)
    bash -n "$scratch/pronet.sh"
    "${as_root[@]}" install -m 0755 "$scratch/pronet.sh" /root/pronet.sh
fi

"${as_root[@]}" install -m 0755 "$scratch/pronet" "$launcher"
if "$launcher_only"; then
    printf 'Installed %s\n' "$launcher"
else
    "$launcher"
fi
