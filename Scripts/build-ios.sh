#!/bin/sh
set -eu

PROJECT_PATH="${PROJECT_PATH:-TearOffCalendar.xcodeproj}"
SCHEME="${SCHEME:-TearOffCalendar}"
DESTINATION="${DESTINATION:-generic/platform=iOS Simulator}"
DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

export DEVELOPER_DIR

exec xcodebuild build \
  -project "$PROJECT_PATH" \
  -scheme "$SCHEME" \
  -destination "$DESTINATION" \
  "$@"
