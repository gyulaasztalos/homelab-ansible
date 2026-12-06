#!/bin/bash
[ ${RESTIC_CONFIG} ] || . /etc/restic/env.sh

export POST_COMMANDS_SUCCESS="/usr/local/bin/restic_notification.sh prune_success"
export POST_COMMANDS_FAILURE="/usr/local/bin/restic_notification.sh prune_failure"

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

  if [ -n "${RESTIC_FORGET_ARGS:-}" ]
  then
    echo Forget about old snapshots based on RESTIC_FORGET_ARGS = ${RESTIC_FORGET_ARGS}
    restic forget ${RESTIC_FORGET_ARGS}
  fi

  echo Starting prune at "$(date +"%Y-%m-%d %H:%M:%S")"

  set +e
  if ! restic --repo="${RESTIC_REPOSITORY}" prune ${RESTIC_PRUNE_ARGS:-}
  then
    set -e
    run_commands "${POST_COMMANDS_FAILURE:-}"
    exit
  else
    set -e
  fi

  echo Prune successful

  end="$(date +%s)"
  echo Finished prune at "$(date +"%Y-%m-%d %H:%M:%S")" after $((end-start)) seconds

  run_commands "${POST_COMMANDS_SUCCESS:-}"
}

trap run_exit_commands EXIT
main "$@"
