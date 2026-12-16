#!/usr/bin/env bash
set -euo pipefail

# Wait for Android's property service, package manager, and activity manager.
# Keep polling bounded so an offline or incompatible emulator fails the job.
bash -euo pipefail -c '
  deadline=$((SECONDS + 300))
  boot_output="not checked"
  package_output="not checked"
  activity_output="not checked"

  probe() {
    local remaining=$((deadline - SECONDS))
    ((remaining > 0)) || return 124
    timeout "$remaining" adb shell "$@"
  }

  while ((SECONDS < deadline)); do
    if boot_output=$(probe getprop sys.boot_completed) && [[ "$boot_output" == 1* ]]; then
      boot_ready=true
    else
      boot_ready=false
    fi
    if package_output=$(probe pm path android) && [[ "$package_output" == *package:* ]]; then
      package_ready=true
    else
      package_ready=false
    fi
    if activity_output=$(probe service check activity) && [[ "$activity_output" == *"Service activity: found"* ]]; then
      activity_ready=true
    else
      activity_ready=false
    fi

    if [[ "$boot_ready" == true && "$package_ready" == true && "$activity_ready" == true ]]; then
      exit 0
    fi
    remaining=$((deadline - SECONDS))
    if ((remaining > 0)); then
      if ((remaining > 5)); then remaining=5; fi
      sleep "$remaining"
    fi
  done

  printf "Android emulator services did not become ready within 300 seconds.\n" >&2
  printf "boot property: %s\npackage path: %s\nactivity service: %s\n" \
    "$boot_output" "$package_output" "$activity_output" >&2
  exit 1
'

# Preserve the existing native instrumentation smoke before the Flutter journey.
(
  cd apps/anki/android
  gradle :app:connectedDebugAndroidTest
)

# Keep Flutter's real status as the script status. The classifier only adds a
# diagnostic: an early VM disconnect is distinct from an assertion once the
# isolated-Core acceptance journey has started.
log_file=$(mktemp)
trap 'rm -f "$log_file"' EXIT
set +e
(
  cd apps/anki
  flutter test integration_test/platform_acceptance_journey_test.dart \
    --device-id emulator-5554
) 2>&1 | tee "$log_file"
pipeline_status=("${PIPESTATUS[@]}")
flutter_status=${pipeline_status[0]}
tee_status=${pipeline_status[1]}
set -e
python3 apps/anki/tool/ci/classify_android_acceptance.py "$log_file" "$flutter_status" || true
if ((tee_status != 0)); then
  printf "Could not capture the complete Flutter acceptance log (tee exit %s).\n" "$tee_status" >&2
  if ((flutter_status == 0)); then exit "$tee_status"; fi
fi
exit "$flutter_status"
