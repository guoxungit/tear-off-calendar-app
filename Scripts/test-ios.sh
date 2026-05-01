#!/bin/sh
set -eu

PROJECT_PATH="${PROJECT_PATH:-TearOffCalendar.xcodeproj}"
SCHEME="${SCHEME:-TearOffCalendar}"
DESTINATION="${DESTINATION:-platform=iOS Simulator,name=iPhone 17 Pro}"
DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

export DEVELOPER_DIR

exec xcodebuild test \
  -project "$PROJECT_PATH" \
  -scheme "$SCHEME" \
  -destination "$DESTINATION" \
  "$@"
