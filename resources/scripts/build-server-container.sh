#!/bin/bash
set -euo pipefail

OWNER=$(stat -c %u:%g /workspace)
trap 'chown -R "$OWNER" /workspace' EXIT
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get -o 'Dpkg::Options::=--path-include=/usr/share/man/*' install -y -qq zip unzip bzip2 xz-utils util-linux curl

# Archive tests compare the bundled codec with upstream 7-Zip. Jammy's p7zip 16
# decodes Unicode names differently and accepts links outside the target folder.
curl -fsSL https://github.com/ip7z/7zip/releases/download/26.06/7z2606-linux-x64.tar.xz -o /tmp/7zip.tar.xz
echo '2b539cf067b2ad48e1baa5093dbaa8818b73542d1222a0ffde9dc5f2922ea62e  /tmp/7zip.tar.xz' | sha256sum -c -
tar -xJf /tmp/7zip.tar.xz -C /tmp 7zzs
install -m 755 /tmp/7zzs /usr/local/bin/7z
7z i | sed -n "1,4p"

# Include the C++ runtime because Rocky Linux 9 has an older libstdc++.
mkdir -p /tmp/detours-link
CXX_ARCHIVE=$(clang++ -print-file-name=libstdc++.a)
test -f "$CXX_ARCHIVE"
ln -s "$CXX_ARCHIVE" /tmp/detours-link/libstdc++.a
run_swift() {
    setpriv --reuid="${OWNER%:*}" --regid="${OWNER#*:}" --clear-groups swift "$@"
}
run_swift test --filter DetoursProcessTests
run_swift test --filter ServerArchiveOperationsTests
run_swift build -c release --product detours-server -Xswiftc -static-stdlib -Xswiftc -L/tmp/detours-link \
    -Xlinker --wrap=hypot -Xlinker --wrap=hypotf
LIBRARIES=$(ldd .build/release/detours-server)
echo "$LIBRARIES"
if [[ "$LIBRARIES" == *libstdc++* ]]; then
    echo "ERROR The Linux helper requires an external C++ runtime" >&2
    exit 1
fi
