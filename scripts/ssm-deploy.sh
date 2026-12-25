#!/usr/bin/env bash
# Called by protected GitHub Actions deploy job, not inside EC2.
set -euo pipefail
image="${1:?image digest required}"
sha="${2:?commit required}"
instance="${3:?instance id required}"
fault="${4:-false}"
repository="${GITHUB_REPOSITORY,,}"
[[ "$image" == "ghcr.io/$repository"@sha256:* ]] || exit 2
digest=${image#*@sha256:}
[[ "$digest" =~ ^[a-f0-9]{64}$ && "$sha" =~ ^[a-f0-9]{40}$ ]] || exit 2
[[ "$instance" =~ ^i-[a-f0-9]{8,17}$ && ( "$fault" == true || "$fault" == false ) ]] || exit 2
params=$(python3 - "$image" "$sha" "$fault" <<'PYTHON'
import json, sys
image, sha, fault = sys.argv[1:]
print(json.dumps({"commands": [f"/opt/it-inventory/scripts/deploy.sh {image} {sha} {fault}"], "executionTimeout": ["540"]}))
PYTHON
)
command_id=$(aws ssm send-command --instance-ids "$instance" \
  --document-name AWS-RunShellScript --timeout-seconds 60 --parameters "$params" \
  --query 'Command.CommandId' --output text)
echo "SSM command submitted"
for attempt in $(seq 1 120); do
  if result=$(aws ssm get-command-invocation --command-id "$command_id" \
    --instance-id "$instance" --output json 2>&1); then
    status=$(jq -r '.Status' <<<"$result")
    case "$status" in
      Success) jq -r '.StandardOutputContent' <<<"$result"; exit 0 ;;
      Failed|Cancelled|TimedOut|Cancelling)
        jq -r '.Status, .StandardOutputContent, .StandardErrorContent' <<<"$result"
        exit 1 ;;
      Pending|InProgress|Delayed) ;;
      *) echo "Unexpected SSM status: $status"; exit 1 ;;
    esac
  elif [[ "$result" != *InvocationDoesNotExist* ]]; then
    echo "Unable to read SSM invocation; inspect command before retrying"
    exit 1
  fi
  sleep 5
done
echo "Timeout waiting for SSM; verify command state before retrying"
exit 1
