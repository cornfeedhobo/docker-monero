#!/usr/bin/env bash

set -eu

if [[ -n "${DEBUG:+1}" ]]; then
	set -x
fi

monero_tag="$(< VERSION)"
monero_commit_id="$(< COMMIT)"

docker_tag="${1:-${monero_tag}}"

build_script=(
	docker
	build
	--progress=plain
	--build-arg="MONERO_TAG=${monero_tag}"
	--build_arg="MONERO_COMMIT_ID=${monero_commit_id}"
	--tag="cornfeedhobo/monero:${docker_tag}"
	.
)

sed \
	-e "s/[[:space:]]\+-/ \\\\\n    -/g" \
	-e "s/[[:space:]]\+\./ \\\\\n    \./" \
	<<<"${build_script[*]}"

echo 'Are you ready to proceed?'

select confirm in 'Yes' 'No'; do
	case $confirm in
		Yes)
			# shellcheck disable=2048
			exec ${build_script[*]}
			;;
		*)
			exit
			;;
	esac
done
