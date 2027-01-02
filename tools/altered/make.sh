#!/bin/sh
# build.py with a Python that has numpy, at low priority: sh tools/altered/make.sh ENGINE OUT [...]   PYTHON names one.
set -eu
for one in ${PYTHON:-} python3 /usr/bin/python3 python3.14 python3.13 python3.12 python3.11; do
    if "$one" -c 'import numpy, sys; sys.exit(sys.version_info < (3, 9))' 2>/dev/null; then
        exec nice -n 15 "$one" "$(dirname "$0")/build.py" "$@"
    fi
done
echo "The altered vehicles need a Python 3.9 or newer with numpy. Name one in PYTHON." >&2
exit 1
