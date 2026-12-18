#!/usr/bin/env bash
set -euo pipefail
WORK="$(cd "$(dirname "$0")/.." && pwd)/build-scripts/work/aircrack-ng"
# patch nl_langinfo usage for Android (not available in older NDK)
if grep -q 'nl_langinfo' "$WORK/lib/ce-wpa/libaircrack/console.c"; then
  sed -i 's/#include <langinfo.h>/#if !defined(__ANDROID__)\n#include <langinfo.h>\n#endif/' "$WORK/lib/ce-wpa/libaircrack/console.c"
  sed -i 's/return (strcmp(nl_langinfo(CODESET), "UTF-8") == 0);/#ifdef __ANDROID__\n\treturn 0;\n#else\n\treturn (strcmp(nl_langinfo(CODESET), "UTF-8") == 0);\n#endif/' "$WORK/lib/ce-wpa/libaircrack/console.c"
  echo "patched console.c"
fi
# also check other files
grep -rl "nl_langinfo" "$WORK/lib" "$WORK/src" 2>/dev/null | while read -r f; do
  if grep -q 'nl_langinfo' "$f"; then
    sed -i 's/strcmp(nl_langinfo(CODESET), "UTF-8") == 0/0/' "$f" 2>/dev/null || true
  fi
done
echo "patch done"
