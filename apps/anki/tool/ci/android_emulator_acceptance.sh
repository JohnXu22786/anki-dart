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
    timeout "$remaining" adb -s emulator-5554 shell "$@"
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

# Grant only this disposable GitHub Actions emulator's target app its
# existing reminder permissions. Local acceptance keeps the original test
# invocations and requires the operator to supply any needed permissions.
ci_reminder_setup=false
if [[ "${GITHUB_ACTIONS:-}" == true && "${CI:-}" == true ]]; then
  ci_reminder_setup=true
fi
serial=emulator-5554
verify_emulator() {
  local kernel boot devices
  devices="$(adb devices | awk 'NR > 1 && NF { print $1 }')"
  if [[ "$devices" != "$serial" ]]; then
    echo 'Refusing reminder permission mutations: exactly one CI emulator required.' >&2
    return 1
  fi
  [[ "$(adb -s "$serial" get-state)" == device ]]
  kernel="$(adb -s "$serial" shell getprop ro.kernel.qemu | tr -d '\r\n')"
  boot="$(adb -s "$serial" shell getprop ro.boot.qemu | tr -d '\r\n')"
  if [[ "$kernel" != 1 && "$boot" != 1 ]] ||
     [[ -n "$kernel" && "$kernel" != 1 ]] ||
     [[ -n "$boot" && "$boot" != 1 ]]; then
    echo 'Refusing reminder permission mutations: emulator identity not proven.' >&2
    return 1
  fi
}
grant_reminder_permissions() {
  verify_emulator
  # Gradle's connected test cleanup can uninstall the target package.
  # Verify this exact user-0 package and UID before any permission mutation.
  local package_path package_uid
  package_path="$(adb -s "$serial" shell pm path --user 0 net.anki.anki_app | tr -d '\r')"
  package_uid="$(adb -s "$serial" shell cmd package list packages -U --user 0 net.anki.anki_app | tr -d '\r')"
  if [[ "$package_path" != package:* ]] ||
     ! grep -Eq '^package:net\.anki\.anki_app uid:[0-9]+$' <<< "$package_uid"; then
    echo 'Refusing reminder permission setup: exact target package/UID absent.' >&2
    return 1
  fi
  adb -s "$serial" shell appops set net.anki.anki_app SCHEDULE_EXACT_ALARM allow
  adb -s "$serial" shell pm grant net.anki.anki_app android.permission.POST_NOTIFICATIONS
}
if [[ "$ci_reminder_setup" == true ]]; then
  verify_emulator
  apk=apps/anki/build/app/outputs/flutter-apk/app-debug.apk
  sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
  [[ -n "$sdk" && -f "$apk" ]]
  aapt="$(find "$sdk/build-tools" -maxdepth 2 -type f -name aapt | sort -V | tail -n 1)"
  [[ -x "$aapt" ]]
  badging="$("$aapt" dump badging "$apk")"
  if ! grep -Eq "^package: name='net\.anki\.anki_app' " <<< "$badging"; then
    echo 'Refusing reminder permission setup: unexpected app APK identity.' >&2
    exit 1
  fi
  adb -s "$serial" install -r "$apk"
  grant_reminder_permissions
fi

# Preserve the existing native instrumentation smoke before the Flutter journey.
(
  cd apps/anki/android
  if [[ "$ci_reminder_setup" == true ]]; then
    ANDROID_SERIAL="$serial" gradle :app:connectedDebugAndroidTest
  else
    gradle :app:connectedDebugAndroidTest
  fi
)
if [[ "$ci_reminder_setup" == true ]]; then
  # connectedDebugAndroidTest removed the package on the actual API-35
  # emulator. Reinstall only the same verified APK before the next grant.
  verify_emulator
  adb -s "$serial" install -r "$apk"
  grant_reminder_permissions
fi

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
