#!/bin/sh
set -e

# if thrown flags immediately,
# assume they want to run the blockchain daemon
if [ "$(printf '%s' "$1" | cut -c 1)" = '-' ]; then
	set -- monerod "$@"
fi

# if they are running the blockchain daemon,
# make efficient use of memory
if [ "$1" = 'monerod' ] && numactl --interleave=all true > /dev/null 2>&1; then
	set -- numactl --interleave=all "$@"
fi

# otherwise, don't get in their way
exec "$@"
