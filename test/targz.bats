#!/usr/bin/env bats
# ============================================================
#   test/targz.bats — tests for the tar.gz/AppImage installer
#   (lib/targz.sh)
#
#   Function level: lib/common.sh + lib/disk.sh + lib/targz.sh
#   are sourced into the test shell with a sandbox HOME (the
#   registry lands inside it). Real, tiny tar.gz fixtures are
#   built with the system tar inside the sandbox; df is a PATH
#   stub (deterministic free space) and `sudo` is overridden as
#   a logging stub that NEVER executes — so the /opt,
#   /usr/local/bin and /usr/share/applications destinations of
#   the install flow are only ever reached on paper, and the
#   tests assert the logged commands instead.
#
#   The pure helpers sanitize_app_name / desktop_escape_path /
#   guess_version / name_from_archive are covered by
#   test/appmgmt.bats and test/common.bats — not repeated here.
# ============================================================

setup() {
    TEST_HOME="$(mktemp -d)"
    export HOME="$TEST_HOME"
    # CI runners export XDG_* — force HOME-based paths so tests stay hermetic
    unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME
    # Copy ONLY the entry script + lib/ modules: the repo carries ~700MB of
    # website build artifacts (website/node_modules, website/.next), which a
    # full-tree cp would drag into every setup. The CLI entry script sources
    # everything it needs from its own lib/ directory.
    mkdir -p "$TEST_HOME/uo-tree/lib"
    cp "$BATS_TEST_DIRNAME/../ubuntu-optimizer.sh" "$TEST_HOME/uo-tree/"
    cp "$BATS_TEST_DIRNAME"/../lib/*.sh "$TEST_HOME/uo-tree/lib/"
    chmod +x "$TEST_HOME/uo-tree/ubuntu-optimizer.sh"
    cd "$TEST_HOME/uo-tree" || fail "cannot cd into the copied tree"

    STUB_BIN="$TEST_HOME/stub-bin"
    mkdir -p "$STUB_BIN"

    # df stub — _disk_avail_mb reads the avail column in KB (env-tunable)
    cat > "$STUB_BIN/df" << 'EOF'
#!/usr/bin/env bash
printf 'Avail\n%s\n' "${UO_DF_AVAIL_KB:-4194304}"
EOF
    chmod +x "$STUB_BIN/df"

    SUDO_LOG="$TEST_HOME/sudo-calls.log"
    : > "$SUDO_LOG"

    # apparmor_parser stub (a real file) — the v7.18.5 pre-flight runs
    # `command -v apparmor_parser`; tests that reach the install step prefix
    # PATH with $STUB_BIN so this is found. A test may rename it away to
    # simulate "AppArmor userspace not installed".
    printf '#!/usr/bin/env bash\nexit 0\n' > "$STUB_BIN/apparmor_parser"
    chmod +x "$STUB_BIN/apparmor_parser"

    # This container has no AppArmor kernel interface — point the pre-flight
    # at a fixture dir (override APPARMOR_SYSFS per-test to simulate absence)
    mkdir -p "$TEST_HOME/aa-sysfs"
    export APPARMOR_SYSFS="$TEST_HOME/aa-sysfs"

    # abi fixture dir — appimage_abi_line emits `abi <abi/4.0>,` only when a
    # file named 4.0 exists here (override APPARMOR_ABI_DIR per-test to
    # simulate an older AppArmor with no abi/4.0)
    mkdir -p "$TEST_HOME/aa-abi"
    : > "$TEST_HOME/aa-abi/4.0"
    export APPARMOR_ABI_DIR="$TEST_HOME/aa-abi"

    # shellcheck source=/dev/null
    source "$TEST_HOME/uo-tree/lib/common.sh"
    # shellcheck source=/dev/null
    source "$TEST_HOME/uo-tree/lib/disk.sh"
    # shellcheck source=/dev/null
    source "$TEST_HOME/uo-tree/lib/targz.sh"
    # appmgmt.sh — _desktop_exec_path is part of the v7.18.4 name resolver
    # shellcheck source=/dev/null
    source "$TEST_HOME/uo-tree/lib/appmgmt.sh"
    SCRIPT_DIR="$TEST_HOME/uo-tree"

    # sudo stub: logs every privileged call, executes nothing, always succeeds
    sudo() {
        printf 'sudo %s\n' "$*" >> "$SUDO_LOG"
        return 0
    }
}

teardown() {
    [ -n "${TEST_HOME:-}" ] && rm -rf "$TEST_HOME"
}

run_uo() {
    UO_AUTO_UPDATE=0 bash "$TEST_HOME/uo-tree/ubuntu-optimizer.sh" --no-log "$@"
}

# Build a real tar.gz fixture: a single top-level folder with a working
# executable script, a readme and an icon (the archive is created in place)
make_fixture() {   # $1=parent dir  $2=top-level folder name
    mkdir -p "$1/$2"
    printf '#!/usr/bin/env bash\necho hello-from-fixture\n' > "$1/$2/mytool"
    chmod +x "$1/$2/mytool"
    printf 'readme\n' > "$1/$2/README.md"
    printf '\x89PNG\r\n' > "$1/$2/icon.png"
    (cd "$1" && tar czf "$2.tar.gz" "$2")
}

# ---------- pick_executable ----------

@test "pick_executable prefers an AppImage then an exact name match" {
    local pkg="$TEST_HOME/pkg1" rc=0
    mkdir -p "$pkg"
    printf 'x' > "$pkg/tool.bin";        chmod +x "$pkg/tool.bin"
    printf 'x' > "$pkg/MyTool.AppImage"; chmod +x "$pkg/MyTool.AppImage"
    # direct call (not `run`) so the SELECTED_EXEC side effect stays observable
    pick_executable "$pkg" "mytool" > /dev/null 2>&1 || rc=$?
    [ "$rc" -eq 0 ]
    [ "$SELECTED_EXEC" = "$pkg/MyTool.AppImage" ]

    pkg="$TEST_HOME/pkg2"
    mkdir -p "$pkg"
    printf 'x' > "$pkg/helper"; chmod +x "$pkg/helper"
    printf 'x' > "$pkg/mytool"; chmod +x "$pkg/mytool"
    rc=0
    pick_executable "$pkg" "mytool" > /dev/null 2>&1 || rc=$?
    [ "$rc" -eq 0 ]
    [ "$SELECTED_EXEC" = "$pkg/mytool" ]
}

@test "pick_executable falls back to the only candidate and fails when none exists" {
    local pkg="$TEST_HOME/pkg3" rc=0
    mkdir -p "$pkg/sub"
    printf 'x' > "$pkg/data.txt"                      # not executable
    printf 'x' > "$pkg/sub/only-run"; chmod +x "$pkg/sub/only-run"
    pick_executable "$pkg" "somethingelse" > /dev/null 2>&1 || rc=$?
    [ "$rc" -eq 0 ]
    [ "$SELECTED_EXEC" = "$pkg/sub/only-run" ]

    # nothing executable in the package at all → cancel with empty result
    pkg="$TEST_HOME/pkg4"
    mkdir -p "$pkg"
    printf 'x' > "$pkg/readme.md"
    SELECTED_EXEC="stale-from-elsewhere"
    rc=0
    pick_executable "$pkg" "mytool" > /dev/null 2>&1 || rc=$?
    [ "$rc" -eq 1 ]
    [ -z "$SELECTED_EXEC" ]
}

@test "pick_executable resolves ambiguity interactively or via UO_AUTO" {
    local pkg="$TEST_HOME/pkg5" rc=0
    mkdir -p "$pkg"
    printf 'x' > "$pkg/alpha"; chmod +x "$pkg/alpha"
    printf 'x' > "$pkg/beta";  chmod +x "$pkg/beta"

    # UO_AUTO=1 picks the first sorted candidate
    UO_AUTO=1 pick_executable "$pkg" "mytool" > /dev/null 2>&1 || rc=$?
    [ "$rc" -eq 0 ]
    [ "$SELECTED_EXEC" = "$pkg/alpha" ]

    # interactive: the user picks number 2
    rc=0
    pick_executable "$pkg" "mytool" < <(printf '2\n') > /dev/null 2>&1 || rc=$?
    [ "$rc" -eq 0 ]
    [ "$SELECTED_EXEC" = "$pkg/beta" ]

    # EOF (Ctrl+D) cancels
    rc=0
    pick_executable "$pkg" "mytool" < /dev/null > /dev/null 2>&1 || rc=$?
    [ "$rc" -eq 1 ]
}

# ---------- lib_pkg_candidates ----------

@test "lib_pkg_candidates maps known missing libraries to deb candidates" {
    run lib_pkg_candidates libfuse.so.2
    [ "$output" = "libfuse2t64 libfuse2" ]
    run lib_pkg_candidates libwebkit2gtk-4.1.so.0
    [ "$output" = "libwebkit2gtk-4.1-0" ]
    run lib_pkg_candidates libgtk-3.so.0
    [ "$output" = "libgtk-3-0t64 libgtk-3-0" ]
    # an unknown library maps to nothing
    run lib_pkg_candidates libtotally-unknown.so.9
    [ -z "$output" ]
}

# ---------- binary_lib_walk / binary_missing_libs (readelf, never ldd) ----------
#
# The dependency check must never execute the inspected binary (the old
# `ldd` probe ran its dynamic loader). The stubs below mirror real tool
# output closely enough to exercise the whole static resolution chain:
# readelf -d emits canned NEEDED/RUNPATH sections keyed on the file's
# basename, ldconfig -p a cache that only knows libc.so.6 and libdep.so.3.

write_readelf_env() {
    cat > "$STUB_BIN/readelf" << 'EOF'
#!/usr/bin/env bash
[ "${1:-}" = "-d" ] || exit 0
case "${2##*/}" in
    app)         printf ' (NEEDED)  Shared library: [libc.so.6]\n (NEEDED)  Shared library: [libfoo.so.1]\n (NEEDED)  Shared library: [libbar.so.2]\n (RUNPATH)  Library runpath: [$ORIGIN/lib]\n' ;;
    libfoo.so.1) printf ' (NEEDED)  Shared library: [libdep.so.3]\n' ;;
esac
exit 0
EOF
    chmod +x "$STUB_BIN/readelf"
    cat > "$STUB_BIN/ldconfig" << 'EOF'
#!/usr/bin/env bash
[ "${1:-}" = "-p" ] || exit 0
printf '        libc.so.6 (libc6,x86-64) => /usr/lib/x86_64-linux-gnu/libc.so.6\n'
printf '        libdep.so.3 (libc6,x86-64) => /usr/lib/x86_64-linux-gnu/libdep.so.3\n'
exit 0
EOF
    chmod +x "$STUB_BIN/ldconfig"
}

make_walk_fixture() {   # $1=dir — an "app" whose bundled libfoo.so.1 lives in ./lib
    mkdir -p "$1/lib"
    : > "$1/lib/libfoo.so.1"
    : > "$1/app"
}

@test "binary_lib_walk: cache, \$ORIGIN rpath and transitive NEEDED, resolved or flagged" {
    write_readelf_env
    make_walk_fixture "$TEST_HOME/appdir"
    PATH="$STUB_BIN:$PATH" run binary_lib_walk "$TEST_HOME/appdir/app"
    [ "$status" -eq 0 ]
    # four unique libraries: libc (cache), libfoo (rpath bundle), libbar
    # (nowhere), libdep (pulled transitively through libfoo, cache)
    [ "$(wc -l <<< "$output")" -eq 4 ]
    grep -qF $'libc.so.6\t/usr/lib/x86_64-linux-gnu/libc.so.6' <<< "$output"
    grep -qF $'libfoo.so.1\t'"$TEST_HOME/appdir/lib/libfoo.so.1" <<< "$output"
    grep -qF $'libdep.so.3\t/usr/lib/x86_64-linux-gnu/libdep.so.3' <<< "$output"
    grep -qF $'libbar.so.2\t' <<< "$output"
}

@test "binary_missing_libs: only the library that resolves nowhere is reported" {
    write_readelf_env
    make_walk_fixture "$TEST_HOME/appdir"
    PATH="$STUB_BIN:$PATH" run binary_missing_libs "$TEST_HOME/appdir/app"
    [ "$status" -eq 0 ]
    [ "$output" = "libbar.so.2" ]
}

@test "binary_missing_libs: scripts, static binaries and a missing readelf are empty, never errors" {
    write_readelf_env
    printf '#!/bin/sh\necho hi\n' > "$TEST_HOME/launcher"
    PATH="$STUB_BIN:$PATH" run binary_missing_libs "$TEST_HOME/launcher"
    [ "$status" -eq 0 ]
    [ -z "$output" ]
    # the stub prints no dynamic section for anything but app/libfoo — a
    # static binary reads the same way
    printf 'ELF-but-no-dynamic-section' > "$TEST_HOME/static-bin"
    PATH="$STUB_BIN:$PATH" run binary_missing_libs "$TEST_HOME/static-bin"
    [ "$status" -eq 0 ]
    [ -z "$output" ]
    # machines without binutils degrade to "nothing missing"
    mkdir -p "$TEST_HOME/no-tools"
    out=$(PATH="$TEST_HOME/no-tools" binary_missing_libs "$TEST_HOME/appdir/app")
    [ -z "$out" ]
}

@test "fix_binary_deps: resolves the .bin sibling, maps candidates, installs, re-verifies" {
    # readelf keyed on the .bin sibling: one missing library, libfuse.so.2
    cat > "$STUB_BIN/readelf" << 'EOF'
#!/usr/bin/env bash
[ "${1:-}" = "-d" ] || exit 0
case "${2##*/}" in
    myapp.bin) printf ' (NEEDED)  Shared library: [libfuse.so.2]\n' ;;
esac
exit 0
EOF
    chmod +x "$STUB_BIN/readelf"
    # the cache gains libfuse.so.2 only after the deb is installed
    cat > "$STUB_BIN/ldconfig" << 'EOF'
#!/usr/bin/env bash
[ "${1:-}" = "-p" ] || exit 0
[ -f "$FUSE_NOW_PRESENT" ] && printf '        libfuse.so.2 (libc6,x86-64) => /lib/x86_64-linux-gnu/libfuse.so.2\n'
exit 0
EOF
    chmod +x "$STUB_BIN/ldconfig"
    printf '#!/usr/bin/env bash\nexit 0\n' > "$STUB_BIN/apt-cache"
    chmod +x "$STUB_BIN/apt-cache"

    mkdir -p "$TEST_HOME/appdir"
    printf '#!/usr/bin/env bash\nexec "$0.bin" "$@"\n' > "$TEST_HOME/appdir/myapp"
    : > "$TEST_HOME/appdir/myapp.bin"

    FUSE_NOW_PRESENT="$TEST_HOME/fuse-present"
    export FUSE_NOW_PRESENT
    MSG_LOG="$TEST_HOME/msg.log"; : > "$MSG_LOG"
    warn()    { printf '%s\n' "$*" >> "$MSG_LOG"; }
    success() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    failure() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    info()    { printf '%s\n' "$*" >> "$MSG_LOG"; }
    sudo() {
        printf 'sudo %s\n' "$*" >> "$SUDO_LOG"
        case "$*" in "apt install -y libfuse2t64"*) : > "$FUSE_NOW_PRESENT" ;; esac
        return 0
    }

    PATH="$STUB_BIN:$PATH" run fix_binary_deps "$TEST_HOME/appdir/myapp"
    [ "$status" -eq 0 ]
    grep -q "These libraries are missing from the system:" "$MSG_LOG"
    grep -q "• libfuse.so.2" <<< "$output"
    grep -q "Installed: libfuse2t64" "$MSG_LOG"
    grep -q "All dependencies are satisfied." "$MSG_LOG"
    grep -q "sudo apt install -y libfuse2t64" "$SUDO_LOG"
}

# ---------- targz_install_from_file (the shared engine) ----------

@test "targz_install_from_file installs a real fixture with every privileged step intercepted" {
    make_fixture "$TEST_HOME/fixtures" "MyTool-1.2.3"
    local fixture="$TEST_HOME/fixtures/MyTool-1.2.3.tar.gz"

    PATH="$STUB_BIN:$PATH" run targz_install_from_file "$fixture" "mytool" < /dev/null
    [ "$status" -eq 0 ]
    [[ "$output" == *"Extracted."* ]]
    [[ "$output" == *"Main executable: "* ]]
    [[ "$output" == *"mytool installed/updated."* ]]

    # every privileged step was logged, never executed
    grep -q "^sudo mv .*MyTool-1.2.3 /opt/mytool$" "$SUDO_LOG"
    grep -q "^sudo ln -sf /opt/mytool/mytool /usr/local/bin/mytool$" "$SUDO_LOG"
    grep -q "^sudo tee /usr/share/applications/mytool.desktop" "$SUDO_LOG"
    grep -q "^sudo chown -R" "$SUDO_LOG"

    # the registry row is complete (version guessed from the file name)
    grep -q "^mytool|1.2.3|/opt/mytool|/opt/mytool/mytool|/usr/share/applications/mytool.desktop|MyTool-1.2.3.tar.gz$" "$REGISTRY_DB"

    # nothing leaked outside the sandbox
    [ ! -e /opt/mytool ]
    [ ! -e /usr/local/bin/mytool ]
}

@test "targz_install_from_file rejects an invalid name and a corrupt archive" {
    make_fixture "$TEST_HOME/fixtures" "MyTool-1.2.3"
    local fixture="$TEST_HOME/fixtures/MyTool-1.2.3.tar.gz"

    # a name that sanitizes to nothing never reaches the extraction
    PATH="$STUB_BIN:$PATH" run targz_install_from_file "$fixture" "!!!"
    [ "$status" -eq 1 ]
    [[ "$output" == *"Invalid app name."* ]]
    ! grep -q "^sudo mv" "$SUDO_LOG"

    # a broken archive fails with a clear message
    printf 'definitely not a tar archive\n' > "$TEST_HOME/broken.tar.gz"
    PATH="$STUB_BIN:$PATH" run targz_install_from_file "$TEST_HOME/broken.tar.gz" "mytool"
    [ "$status" -eq 1 ]
    [[ "$output" == *"Failed to extract:"* ]]
}

@test "targz_install_from_file aborts before extraction when disk space is short" {
    make_fixture "$TEST_HOME/fixtures" "MyTool-1.2.3"
    # 102400 KB = 100 MB free — below the 500 MB install guard
    UO_DF_AVAIL_KB=102400 PATH="$STUB_BIN:$PATH" \
        run targz_install_from_file "$TEST_HOME/fixtures/MyTool-1.2.3.tar.gz" "mytool"
    [ "$status" -eq 1 ]
    [[ "$output" == *"Insufficient disk space: 100MB free (need 500MB)."* ]]
    # the guard fires before any extraction work
    [[ "$output" != *"Extracting..."* ]]
}

# ---------- install_targz / install_targz_cli ----------

@test "install_targz validates path extension and name before installing" {
    make_fixture "$TEST_HOME/fixtures" "MyTool-1.2.3"
    local fixture="$TEST_HOME/fixtures/MyTool-1.2.3.tar.gz"

    # EOF at the path prompt cancels quietly
    PATH="$STUB_BIN:$PATH" run install_targz < /dev/null
    [ "$status" -eq 1 ]

    # a non-archive extension is rejected
    : > "$TEST_HOME/notarchive.txt"
    PATH="$STUB_BIN:$PATH" run install_targz < <(printf '%s\n' "$TEST_HOME/notarchive.txt" "mytool")
    [ "$status" -eq 1 ]
    [[ "$output" == *"The file extension must be .tar.gz or .tgz."* ]]

    # a name that sanitizes to nothing is rejected
    PATH="$STUB_BIN:$PATH" run install_targz < <(printf '%s\n' "$fixture" "!!!")
    [ "$status" -eq 1 ]
    [[ "$output" == *"Invalid app name (only letters, digits, - and _)."* ]]
    ! grep -q "^sudo mv" "$SUDO_LOG"
}

@test "install_targz_cli derives the app name from the archive file name" {
    # "mytool-1.2.3-linux-amd64.tar.gz" → derived name "mytool"
    make_fixture "$TEST_HOME/dl" "mytool-1.2.3-linux-amd64"
    local fixture="$TEST_HOME/dl/mytool-1.2.3-linux-amd64.tar.gz"
    PATH="$STUB_BIN:$PATH" run install_targz_cli "$fixture" "" < /dev/null
    [ "$status" -eq 0 ]
    [[ "$output" == *"Name derived from the file: mytool"* ]]
    [[ "$output" == *"mytool installed/updated."* ]]
    grep -q "^mytool|" "$REGISTRY_DB"

    # an archive whose name carries no app word is a hard error with the hint
    make_fixture "$TEST_HOME/dl2" "1.2.3-linux-amd64"
    PATH="$STUB_BIN:$PATH" run install_targz_cli "$TEST_HOME/dl2/1.2.3-linux-amd64.tar.gz" "" < /dev/null
    [ "$status" -eq 1 ]
    [[ "$output" == *"The app name could not be derived from the file name."* ]]
    [[ "$output" == *"Specify it explicitly: --install-targz <file> <name>"* ]]
}

# ---------- CLI level ----------

@test "cli: --install-targz rejects bad input before anything privileged" {
    # the parser itself refuses a missing file
    run run_uo --install-targz "$TEST_HOME/missing.tar.gz"
    [ "$status" -eq 1 ]
    [[ "$output" == *"File not found:"* ]]

    # an existing file with a wrong extension fails in the CLI front-end
    : > "$TEST_HOME/notarchive.zip"
    run run_uo --install-targz "$TEST_HOME/notarchive.zip"
    [ "$status" -eq 1 ]
    [[ "$output" == *"The file extension must be .tar.gz or .tgz."* ]]
}

# ---------- AppImage launch-failure hardening (v7.18.1) ----------

@test "appimage_ensure_fuse: passes through when libfuse2 is already present" {
    appimage_has_fuse() { return 0; }
    run appimage_ensure_fuse
    [ "$status" -eq 0 ]
    ! grep -q "sudo apt install" "$SUDO_LOG"
}

@test "appimage_ensure_fuse: refuses honestly when libfuse2 cannot be installed" {
    appimage_has_fuse() { return 1; }   # the apt stub never really installs
    sudo() { printf 'sudo %s\n' "$*" >> "$SUDO_LOG"; return 1; }   # apt fails both times
    run appimage_ensure_fuse
    [ "$status" -eq 1 ]
    [[ "$output" == *"libfuse2 is still missing"* ]]
    grep -q "sudo apt install -y libfuse2t64" "$SUDO_LOG"
    grep -q "sudo apt install -y libfuse2$" "$SUDO_LOG"
}

@test "appimage_print_launch_hint: always tells the user how to see the hidden error" {
    INFO_LOG="$TEST_HOME/info.log"
    info() { printf '%s\n' "$*" >> "$INFO_LOG"; }
    run appimage_print_launch_hint "myapp"
    [ "$status" -eq 0 ]
    grep -q "run it once in a terminal — 'myapp'" "$INFO_LOG"
    # the hint must point at the permanent fix, not just --no-sandbox
    grep -q "uo --fix-appimage-sandbox" "$INFO_LOG"
}

# ---------- AppImage sandbox doctor (v7.18.2) ----------

@test "appimage_userns_profile_body: emits the documented Ubuntu 23.10+ profile" {
    run appimage_userns_profile_body "uo-appimage-zcode" "/opt/zcode/ZCode.AppImage"
    [ "$status" -eq 0 ]
    [[ "$output" == *"abi <abi/4.0>,"* ]]   # include-style — reads /etc/apparmor.d/abi/4.0
    ! grep -q "^abi 4.0," <<< "$output"     # v7.18.2–v7.18.5 bug: bare form = "Could not open '4.0'"
    [[ "$output" == *"include <tunables/global>"* ]]
    [[ "$output" == *"profile uo-appimage-zcode \"/opt/zcode/ZCode.AppImage\" flags=(unconfined)"* ]]
    [[ "$output" == *"  userns,"* ]]
    [[ "$output" == *"include if exists <local/uo-appimage-zcode>"* ]]
}

@test "appimage_abi_line: include-style abi when abi/4.0 exists, nothing without it" {
    # abi/4.0 present (Ubuntu 24.04+ — the fixture from setup)
    APPARMOR_ABI_DIR="$TEST_HOME/aa-abi" run appimage_abi_line
    [ "$status" -eq 0 ]
    [ "$output" = "abi <abi/4.0>," ]

    # no abi dir at all (AppArmor 3.x) — empty output, no abi line in profiles
    APPARMOR_ABI_DIR="$TEST_HOME/no-abi-dir" run appimage_abi_line
    [ "$status" -eq 0 ]
    [ -z "$output" ]

    # a newer abi directory wins when 4.0 is absent (future-proofing)
    mkdir -p "$TEST_HOME/aa-abi-new"
    : > "$TEST_HOME/aa-abi-new/5.0"
    APPARMOR_ABI_DIR="$TEST_HOME/aa-abi-new" run appimage_abi_line
    [ "$status" -eq 0 ]
    [ "$output" = "abi <abi/5.0>," ]
}

@test "appimage_userns_profile_body: parsers without abi/4.0 get no abi line" {
    mkdir -p "$TEST_HOME/no-abi-dir"
    APPARMOR_ABI_DIR="$TEST_HOME/no-abi-dir" \
        run appimage_userns_profile_body "uo-appimage-old" "/opt/old/App.AppImage"
    [ "$status" -eq 0 ]
    [[ "$output" == "include <tunables/global>"* ]]   # include is now the first line
    [[ "$output" != *"abi"* ]]
    [[ "$output" == *"  userns,"* ]]
    [[ "$output" == *"profile uo-appimage-old \"/opt/old/App.AppImage\" flags=(unconfined)"* ]]
}

@test "appimage_write_userns_profile: produces the exact profile file" {
    local dest="$TEST_HOME/uo-appimage-test"
    run appimage_write_userns_profile "$dest" "uo-appimage-test" "/x/Test.AppImage"
    [ "$status" -eq 0 ]
    grep -q "abi <abi/4.0>," "$dest"
    grep -q "profile uo-appimage-test \"/x/Test.AppImage\" flags=(unconfined)" "$dest"
    grep -q "  userns," "$dest"
}

@test "appimage_fix_sandbox: rejects missing files and non-AppImage paths" {
    MSG_LOG="$TEST_HOME/msg.log"
    failure() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    run appimage_fix_sandbox ""
    [ "$status" -eq 1 ]
    grep -q "Usage: uo --fix-appimage-sandbox" "$MSG_LOG"

    : > "$MSG_LOG"
    run appimage_fix_sandbox "$TEST_HOME/missing.AppImage"
    [ "$status" -eq 1 ]
    grep -q "File not found" "$MSG_LOG"

    : > "$TEST_HOME/notapp.txt"
    : > "$MSG_LOG"
    run appimage_fix_sandbox "$TEST_HOME/notapp.txt"
    [ "$status" -eq 1 ]
    grep -q "Not an AppImage" "$MSG_LOG"
}

@test "appimage_fix_sandbox: installs the profile via sudo (install + parser logged)" {
    sanitize_app_name() { printf '%s' "${1//[^a-zA-Z0-9._-]/-}"; }
    header() { :; }
    info() { :; }
    success() { :; }
    confirm_action() { return 0; }
    local app="$TEST_HOME/ZCode.AppImage"
    : > "$app"
    PATH="$STUB_BIN:$PATH" run appimage_fix_sandbox "$app"
    [ "$status" -eq 0 ]
    grep -q "sudo install -m 0644" "$SUDO_LOG"
    grep -q "sudo apparmor_parser -r /etc/apparmor.d/uo-appimage-ZCode" "$SUDO_LOG"
}

@test "appimage_fix_sandbox: dry-run shows the profile but never touches sudo" {
    sanitize_app_name() { printf '%s' "${1//[^a-zA-Z0-9._-]/-}"; }
    header() { :; }
    MSG_LOG="$TEST_HOME/msg.log"
    info() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    warn() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    success() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    local app="$TEST_HOME/Other.AppImage"
    : > "$app"
    DRY_RUN=1 run appimage_fix_sandbox "$app"
    [ "$status" -eq 0 ]
    # the profile body is printed raw to stdout — captured by bats `run`
    [[ "$output" == *"profile uo-appimage-Other \"$TEST_HOME/Other.AppImage\" flags=(unconfined)"* ]]
    grep -q "dry-run.*apparmor_parser -r /etc/apparmor.d/uo-appimage-Other" "$MSG_LOG"
    [ ! -s "$SUDO_LOG" ]
}

@test "appimage_fix_sandbox: parser failure falls back to honest guidance" {
    sanitize_app_name() { printf '%s' "${1//[^a-zA-Z0-9._-]/-}"; }
    header() { :; }
    info() { :; }
    success() { :; }
    MSG_LOG="$TEST_HOME/msg.log"
    failure() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    confirm_action() { return 0; }
    sudo() { return 1; }   # both install and parser fail
    local app="$TEST_HOME/Fail.AppImage"
    : > "$app"
    PATH="$STUB_BIN:$PATH" run appimage_fix_sandbox "$app"
    [ "$status" -eq 1 ]
    grep -q "Could not install the AppArmor profile" "$MSG_LOG"
}

@test "appimage_fix_sandbox: refuses honestly when AppArmor userspace is missing" {
    sanitize_app_name() { printf '%s' "${1//[^a-zA-Z0-9._-]/-}"; }
    MSG_LOG="$TEST_HOME/msg.log"
    failure() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    info() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    local app="$TEST_HOME/NoAA.AppImage"
    : > "$app"
    command() {   # no apparmor_parser anywhere — even if the runner has one
        if [ "$1" = "-v" ] && [ "$2" = "apparmor_parser" ]; then return 1; fi
        builtin command "$@"
    }
    run appimage_fix_sandbox "$app"
    [ "$status" -eq 1 ]
    grep -q "AppArmor userspace tools are not installed" "$MSG_LOG"
    grep -q "sudo apt install apparmor" "$MSG_LOG"
    [ ! -s "$SUDO_LOG" ]   # nothing privileged was attempted
}

@test "appimage_fix_sandbox: refuses honestly when the AppArmor kernel interface is missing" {
    sanitize_app_name() { printf '%s' "${1//[^a-zA-Z0-9._-]/-}"; }
    MSG_LOG="$TEST_HOME/msg.log"
    failure() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    info() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    local app="$TEST_HOME/NoKernel.AppImage"
    : > "$app"
    APPARMOR_SYSFS="$TEST_HOME/nowhere" PATH="$STUB_BIN:$PATH" run appimage_fix_sandbox "$app"
    [ "$status" -eq 1 ]
    grep -q "AppArmor is not enabled in this kernel" "$MSG_LOG"
    grep -q "WSL2, containers and some VMs" "$MSG_LOG"
    [ ! -s "$SUDO_LOG" ]
}

@test "appimage_fix_sandbox: shows the real parser error instead of swallowing it" {
    # v7.18.4 failed on a real machine with `2>/dev/null` eating the cause
    sanitize_app_name() { printf '%s' "${1//[^a-zA-Z0-9._-]/-}"; }
    header() { :; }
    success() { :; }
    confirm_action() { return 0; }
    MSG_LOG="$TEST_HOME/msg.log"
    failure() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    info() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    warn() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    sudo() {
        printf 'sudo %s\n' "$*" >> "$SUDO_LOG"
        if [ "$1" = "apparmor_parser" ]; then printf 'profile syntax error at line 5\n'; return 1; fi
        return 0
    }
    local app="$TEST_HOME/BrokenProfile.AppImage"
    : > "$app"
    PATH="$STUB_BIN:$PATH" run appimage_fix_sandbox "$app"
    [ "$status" -eq 1 ]
    grep -q "Could not install the AppArmor profile" "$MSG_LOG"
    grep -q "profile syntax error at line 5" "$MSG_LOG"
    grep -q "profile file WAS written" "$MSG_LOG"
    grep -q "sudo rm /etc/apparmor.d/uo-appimage-BrokenProfile" "$MSG_LOG"
}

@test "appimage_fix_sandbox: multi-match message names the typed query, not the winner" {
    sanitize_app_name() { printf '%s' "${1//[^a-zA-Z0-9._-]/-}"; }
    header() { :; }
    success() { :; }
    confirm_action() { return 0; }
    MSG_LOG="$TEST_HOME/msg.log"
    warn() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    info() { :; }
    mkdir -p "$TEST_HOME/Applications"
    : > "$TEST_HOME/Applications/zcode-a.AppImage"
    : > "$TEST_HOME/Applications/zcode-b.AppImage"
    touch -d '2020-01-01' "$TEST_HOME/Applications/zcode-a.AppImage"
    touch -d '2030-01-01' "$TEST_HOME/Applications/zcode-b.AppImage"
    PATH="$STUB_BIN:$PATH" run appimage_fix_sandbox "zcode"
    [ "$status" -eq 0 ]
    grep -q "Several AppImages match 'zcode'" "$MSG_LOG"
    ! grep -q "match '/" "$MSG_LOG"
    grep -q "apparmor_parser -r /etc/apparmor.d/uo-appimage-zcode-b" "$SUDO_LOG"
}

@test "cli: --fix-appimage-sandbox requires a path argument" {
    run run_uo --fix-appimage-sandbox
    [ "$status" -eq 1 ]
    [[ "$output" == *"requires a path"* ]]
}

@test "cli: --fix-appimage-sandbox end-to-end — the path reaches the function (v7.18.3 wiring fix)" {
    # regression: the dispatcher calls functions arg-less, so the flag once
    # parked the path in the action label and the function saw an empty arg
    local app="$TEST_HOME/E2E.AppImage"
    : > "$app"
    run run_uo --fix-appimage-sandbox "$app" --dry-run
    [ "$status" -eq 0 ]
    [[ "$output" == *"profile uo-appimage-E2E \"$TEST_HOME/E2E.AppImage\" flags=(unconfined)"* ]]
    [[ "$output" == *"dry-run"* ]]
}

@test "appimage_fix_sandbox: resolves a bare command name through PATH" {
    sanitize_app_name() { printf '%s' "${1//[^a-zA-Z0-9._-]/-}"; }
    header() { :; }
    info() { :; }
    success() { :; }
    confirm_action() { return 0; }
    local app="$TEST_HOME/ZCode.AppImage"
    : > "$app"
    command() {   # stand-in for `command -v zcode` on the user's machine
        if [ "$1" = "-v" ] && [ "$2" = "zcode" ]; then printf '%s\n' "$app"; return 0; fi
        if [ "$1" = "-v" ] && [ "$2" = "apparmor_parser" ]; then printf '%s\n' "$STUB_BIN/apparmor_parser"; return 0; fi
        return 1
    }
    run appimage_fix_sandbox "zcode"
    [ "$status" -eq 0 ]
    grep -q "sudo apparmor_parser -r /etc/apparmor.d/uo-appimage-ZCode" "$SUDO_LOG"
}

# ---------- v7.18.4: name resolution + duplicate menu-entry diagnosis ----------

@test "appimage_find_desktop_entries: matches Exec targets and Name= lines (case-insensitive)" {
    local ad="$TEST_HOME/.local/share/applications"
    mkdir -p "$ad"
    printf '[Desktop Entry]\nName=ZCode\nExec=%s/Apps/ZCode.AppImage %%U\nType=Application\n' "$TEST_HOME" > "$ad/zcode.desktop"
    printf '[Desktop Entry]\nName=Helper\nExec=%s/Apps/zcode-helper.AppImage\nType=Application\n' "$TEST_HOME" > "$ad/other.desktop"
    printf '[Desktop Entry]\nName=Nothing\nExec=/usr/bin/nothing\nType=Application\n' > "$ad/noise.desktop"
    run appimage_find_desktop_entries "zcode"
    [ "$status" -eq 0 ]
    [[ "$output" == *"$ad/zcode.desktop"* ]]
    [[ "$output" == *"$ad/other.desktop"* ]]
    [[ "$output" != *"noise.desktop"* ]]
}

@test "appimage_resolve_name: finds the AppImage behind a GUI-only desktop entry" {
    # the user's exact shape: ZCode has NO terminal command, only a menu icon
    local apps="$TEST_HOME/Apps"
    mkdir -p "$apps"
    : > "$apps/ZCode.AppImage"
    local ad="$TEST_HOME/.local/share/applications"
    mkdir -p "$ad"
    printf '[Desktop Entry]\nName=ZCode\nExec=%s/ZCode.AppImage %%U\nType=Application\n' "$apps" > "$ad/zcode.desktop"
    run appimage_resolve_name "zcode"
    [ "$status" -eq 0 ]
    [ "$(basename "$output")" = "ZCode.AppImage" ]
}

@test "appimage_resolve_name: case-insensitive match in common AppImage folders" {
    mkdir -p "$TEST_HOME/Applications"
    : > "$TEST_HOME/Applications/zcode-1.2.3.AppImage"
    run appimage_resolve_name "zcode"
    [ "$status" -eq 0 ]
    [[ "$output" == *"/Applications/zcode-1.2.3.AppImage"* ]]
}

@test "appimage_resolve_name: chases a wrapper script to its inner AppImage" {
    local apps="$TEST_HOME/Apps"
    mkdir -p "$apps"
    : > "$apps/Real.AppImage"
    local bin="$TEST_HOME/bin"
    mkdir -p "$bin"
    printf '#!/usr/bin/env bash\nexec "%s/Real.AppImage" "$@"\n' "$apps" > "$bin/zcode"
    chmod +x "$bin/zcode"
    command() {   # command -v zcode → the wrapper script
        if [ "$1" = "-v" ] && [ "$2" = "zcode" ]; then printf '%s\n' "$bin/zcode"; return 0; fi
        return 1
    }
    run appimage_resolve_name "zcode"
    [ "$status" -eq 0 ]
    [[ "$output" == *"/Real.AppImage"* ]]
}

@test "appimage_fix_sandbox: never prints an empty 'File not found' (v7.18.4)" {
    # regression: the dispatcher calls arg-less, so ${1:-} once printed nothing
    sanitize_app_name() { printf '%s' "${1//[^a-zA-Z0-9._-]/-}"; }
    MSG_LOG="$TEST_HOME/msg.log"
    failure() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    info() { :; }
    warn() { :; }
    run appimage_fix_sandbox "ghost-app"
    [ "$status" -eq 1 ]
    grep -q "File not found: ghost-app" "$MSG_LOG"
    ! grep -q "File not found: $" "$MSG_LOG"
}

@test "appimage_fix_sandbox: diagnoses stale menu entries behind an unresolvable name" {
    sanitize_app_name() { printf '%s' "${1//[^a-zA-Z0-9._-]/-}"; }
    MSG_LOG="$TEST_HOME/msg.log"
    failure() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    info() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    warn() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    local ad="$TEST_HOME/.local/share/applications"
    mkdir -p "$ad"
    printf '[Desktop Entry]\nName=ZCode\nExec=%s/gone/ZCode.AppImage %%U\nType=Application\n' "$TEST_HOME" > "$ad/zcode-old.desktop"
    run appimage_fix_sandbox "zcode"
    [ "$status" -eq 1 ]
    grep -q "Stale menu entry.*zcode-old.desktop" "$MSG_LOG"
    grep -q "target is gone" "$MSG_LOG"
    grep -q "File not found: zcode" "$MSG_LOG"
}

@test "appimage_fix_sandbox: warns about duplicate menu entries, newest AppImage wins" {
    sanitize_app_name() { printf '%s' "${1//[^a-zA-Z0-9._-]/-}"; }
    header() { :; }
    info() { :; }
    success() { :; }
    confirm_action() { return 0; }
    MSG_LOG="$TEST_HOME/msg.log"
    warn() { printf '%s\n' "$*" >> "$MSG_LOG"; }
    local apps="$TEST_HOME/Apps"
    mkdir -p "$apps"
    : > "$apps/zcode-1.0.AppImage"
    : > "$apps/zcode-2.0.AppImage"
    touch -d '2020-01-01' "$apps/zcode-1.0.AppImage"   # deterministic mtimes:
    touch -d '2030-01-01' "$apps/zcode-2.0.AppImage"   # newest must win
    local ad="$TEST_HOME/.local/share/applications"
    mkdir -p "$ad"
    printf '[Desktop Entry]\nName=ZCode\nExec=%s/zcode-1.0.AppImage\nType=Application\n' "$apps" > "$ad/zcode-old.desktop"
    printf '[Desktop Entry]\nName=ZCode\nExec=%s/zcode-2.0.AppImage\nType=Application\n' "$apps" > "$ad/zcode-new.desktop"
    PATH="$STUB_BIN:$PATH" run appimage_fix_sandbox "zcode"
    [ "$status" -eq 0 ]
    grep -q "menu entries mention 'zcode'" "$MSG_LOG"
    grep -q "sudo install -m 0644" "$SUDO_LOG"
    grep -q "apparmor_parser -r /etc/apparmor.d/uo-appimage-zcode-2.0" "$SUDO_LOG"
}

@test "cli: --fix-appimage-sandbox resolves a GUI-only app name end-to-end (v7.18.4)" {
    # the real entry script must find ZCode through its menu entry alone
    local apps="$TEST_HOME/Apps"
    mkdir -p "$apps"
    : > "$apps/ZCode.AppImage"
    local ad="$TEST_HOME/.local/share/applications"
    mkdir -p "$ad"
    printf '[Desktop Entry]\nName=ZCode\nExec=%s/ZCode.AppImage %%U\nType=Application\n' "$apps" > "$ad/zcode.desktop"
    run run_uo --fix-appimage-sandbox zcode --dry-run
    [ "$status" -eq 0 ]
    [[ "$output" == *"profile uo-appimage-ZCode \"$apps/ZCode.AppImage\" flags=(unconfined)"* ]]
    [[ "$output" == *"dry-run"* ]]
}

@test "appimage_install_from_file: warns about an ARM-only AppImage on an x86 machine" {
    # minimal aarch64 ELF header (e_machine = 0xB7) — file(1) classifies it
    ARM_ELF="$TEST_HOME/arm-app.AppImage"
    printf '\x7fELF\x02\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\xb7\x00ARM' > "$ARM_ELF"
    file -b "$ARM_ELF" | grep -qi aarch64 || skip "file(1) did not classify the fixture"
    [ "$(uname -m)" = "x86_64" ] || skip "this runner is not x86_64"
    INFO_LOG="$TEST_HOME/info.log"
    : > "$INFO_LOG"
    info() { printf '%s\n' "$*" >> "$INFO_LOG"; }
    warn() { printf '%s\n' "$*" >> "$INFO_LOG"; }
    confirm_action() { return 1; }   # decline the "install anyway" question
    run appimage_install_from_file "$ARM_ELF" "armapp"
    [ "$status" -eq 0 ]
    grep -q "built for ARM" "$INFO_LOG"
    grep -q "Cancelled — nothing was installed" "$INFO_LOG"
}

# ---------- appimage_squashfs_offset / appimage_extract_icon ----------
#
# The icon must come out of the AppImage WITHOUT the AppImage ever running
# (the old flow executed it with --appimage-extract). The unsquashfs stub
# mimics the real tool closely enough to prove the static flow: "-s -o N"
# validates a superblock at N — only the true magic offset passes — and
# extraction mode unpacks a canned tree into -d.

# runtime junk, a decoy 'hsqs' inside it (4096-aligned — alignment alone
# would pick the WRONG spot), then the real image at 8192
make_appimage_fixture() {   # $1=path
    { head -c 4096 /dev/zero; printf 'hsqs'; head -c 4092 /dev/zero; printf 'hsqs-real-image-data'; } > "$1"
}

write_unsquashfs_stub() {   # $1=the one offset whose superblock validates
    cat > "$STUB_BIN/unsquashfs" << EOF
#!/usr/bin/env bash
printf 'unsquashfs %s\n' "\$*" >> "\$UNSQUASHFS_LOG"
mode=""; off=""; dest=""
while [ \$# -gt 0 ]; do
    case "\$1" in
        -s) mode=probe ;;
        -o) off="\$2"; shift ;;
        -d) dest="\$2"; shift ;;
    esac
    shift
done
if [ "\$mode" = "probe" ]; then
    [ "\$off" = "$1" ] && exit 0
    exit 1
fi
# the real tool unpacks straight into -d DIR (no extra nesting)
mkdir -p "\$dest/usr/share/icons/hicolor/512x512/apps"
printf 'tiny'   > "\$dest/tiny.png"
printf 'bigger' > "\$dest/usr/share/icons/hicolor/512x512/apps/app.png"
exit 0
EOF
    chmod +x "$STUB_BIN/unsquashfs"
}

@test "appimage_squashfs_offset: superblock validation skips decoy magic bytes" {
    AI="$TEST_HOME/app.AppImage"
    make_appimage_fixture "$AI"
    write_unsquashfs_stub 8192
    UNSQUASHFS_LOG="$TEST_HOME/unsquashfs.log"; : > "$UNSQUASHFS_LOG"
    export UNSQUASHFS_LOG
    PATH="$STUB_BIN:$PATH" run appimage_squashfs_offset "$AI"
    [ "$status" -eq 0 ]
    [ "$output" = "8192" ]
    # the decoy at 4096 was probed and rejected before the real image won
    grep -q -- "-s -o 4096" "$UNSQUASHFS_LOG"
    grep -q -- "-s -o 8192" "$UNSQUASHFS_LOG"
}

@test "appimage_squashfs_offset: no squashfs → empty output, never an error" {
    printf 'plain-elf-junk-without-any-magic' > "$TEST_HOME/notan.AppImage"
    PATH="$STUB_BIN:$PATH" run appimage_squashfs_offset "$TEST_HOME/notan.AppImage"
    [ "$status" -eq 0 ]
    [ -z "$output" ]
}

@test "appimage_extract_icon: unpacks statically and picks the largest png" {
    AI="$TEST_HOME/app.AppImage"
    make_appimage_fixture "$AI"
    write_unsquashfs_stub 8192
    UNSQUASHFS_LOG="$TEST_HOME/unsquashfs.log"; : > "$UNSQUASHFS_LOG"
    export UNSQUASHFS_LOG
    WORK="$TEST_HOME/work"; mkdir -p "$WORK"
    PATH="$STUB_BIN:$PATH" run appimage_extract_icon "$AI" "$WORK"
    [ "$status" -eq 0 ]
    [ "$output" = "$WORK/root/usr/share/icons/hicolor/512x512/apps/app.png" ]
    # extraction used the computed offset — the AppImage itself never ran
    grep -q -- "-o 8192 -d $WORK/root $AI" "$UNSQUASHFS_LOG"
    ! grep -q -- "--appimage-extract" "$UNSQUASHFS_LOG"
}

@test "appimage_extract_icon: no unsquashfs anywhere → no icon, the install still continues" {
    printf 'junk' > "$TEST_HOME/app.AppImage"
    command() {   # neither check finds the tool, apt cannot help either
        if [ "$1" = "-v" ] && [ "$2" = "unsquashfs" ]; then return 1; fi
        builtin command "$@"
    }
    run appimage_extract_icon "$TEST_HOME/app.AppImage" "$TEST_HOME/work"
    [ "$status" -eq 0 ]
    [ -z "$output" ]
    grep -q "sudo apt install -y squashfs-tools" "$SUDO_LOG"
}
