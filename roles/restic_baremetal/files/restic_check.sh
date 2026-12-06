#!/bin/bash
[ ${RESTIC_CONFIG} ] || . /etc/restic/env.sh

export POST_COMMANDS_SUCCESS="/usr/local/bin/restic_notification.sh check_success"
export POST_COMMANDS_FAILURE="/usr/local/bin/restic_notification.sh check_failure"

set -euo pipefail

function run_commands
{
  COMMANDS=$1
  while IFS= read -r cmd
  do
    echo $cmd && eval $cmd
  done < <(printf '%s\n' "$COMMANDS")
}

function run_exit_commands
{
  set +e
  set +o pipefail
  run_commands "${POST_COMMANDS_EXIT:-}"
}

function main
{
  run_commands "${PRE_COMMANDS:-}"

  start=$(date +%s)
  echo Starting check at "$(date +"%Y-%m-%d %H:%M:%S")"

  set +e
  if ! restic --repo="${RESTIC_REPOSITORY}" check ${RESTIC_CHECK_ARGS:-}
  then
    set -e
    run_commands "${POST_COMMANDS_FAILURE:-}"
    exit
  else
    set -e
  fi

  echo Check successful

  end="$(date +%s)"
  echo Finished check at "$(date +"%Y-%m-%d %H:%M:%S")" after $((end-start)) seconds

  run_commands "${POST_COMMANDS_SUCCESS:-}"
}

trap run_exit_commands EXIT
main "$@"
