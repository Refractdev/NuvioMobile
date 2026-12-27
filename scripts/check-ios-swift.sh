#!/usr/bin/env bash
set -euo pipefail

repository_root="$(cd "$(dirname "$0")/.." && pwd -P)"
cd "${repository_root}"

echo "Checking Swift syntax in the iOS application and widget..."
while IFS= read -r -d '' source; do
    xcrun swiftc -frontend -parse "${source}"
done < <(find iosApp/iosApp iosApp/DownloadsWidgetExtension -name '*.swift' -print0)

# Check the exact string-to-C-pointer code that previously failed only after
# the much longer Kotlin/Native build. This does not type-check the whole app.
probe_dir="$(mktemp -d "${TMPDIR:-/tmp}/nuvio-swift-probe.XXXXXX")"
probe="${probe_dir}/probe.swift"
trap 'rm -rf "${probe_dir}"' EXIT
python3 - "${probe}" <<'PY'
from pathlib import Path
import sys

source = Path("iosApp/iosApp/Player/AudioSyncNativeBridge.swift").read_text()
start = source.index('        let strings = [encoder, decoder, joiner, tokens, provider,')
end_marker = '        guard strings.allSatisfy({ $0 != nil }) else { return nil }'
end = source.index(end_marker, start) + len(end_marker)
snippet = source[start:end]
player_source = Path("iosApp/iosApp/Player/MPVPlayerBridge.swift").read_text()
player_start = player_source.index('        var cargs = makeCArgs(command, args).map { argument in')
player_end = player_source.index('        defer { for ptr in cargs', player_start)
player_snippet = player_source[player_start:player_end]
Path(sys.argv[1]).write_text(
    'import Foundation\n'
    'func check(encoder: String, decoder: String, joiner: String, tokens: String, provider: String) -> Bool? {\n'
    + snippet + '\n    return true\n}\n'
    'func makeCArgs(_ command: String, _ args: [String?]) -> [String?] { [command] + args + [nil] }\n'
    'func checkPlayer(command: String, args: [String?]) -> [UnsafePointer<CChar>?] {\n'
    + player_snippet + '\n    return cargs\n}\n'
)
PY
xcrun swiftc -typecheck "${probe}"
echo "Swift syntax and C-string conversion checks passed."
