#!/usr/bin/env bash
set -euo pipefail

repository_root="$(cd "$(dirname "$0")/.." && pwd -P)"
cd "${repository_root}"

# GitHub Actions uses this same optional secret for the original Nuvio
# configuration. Never print the contents or replace a populated local file.
if [[ ! -s local.properties && -n "${NUVIO_LOCAL_PROPERTIES_BASE64:-}" ]]; then
    umask 077
    python3 - <<'PY'
import base64
import os
from pathlib import Path

encoded = ''.join(os.environ['NUVIO_LOCAL_PROPERTIES_BASE64'].split())
try:
    data = base64.b64decode(encoded, validate=True)
except ValueError:
    raise SystemExit('NUVIO_LOCAL_PROPERTIES_BASE64 is not valid base64.')
Path('local.properties').write_bytes(data)
PY
fi
touch local.properties

# The official server publishes its client configuration at this HTTPS URL.
# Keep explicitly supplied settings intact and never log the key.
python3 - <<'PY'
import json
import os
import re
import urllib.parse
import urllib.request
from pathlib import Path

properties = {}
for raw in Path('local.properties').read_text(encoding='iso-8859-1').splitlines():
    line = raw.strip()
    if not line or line.startswith(('#', '!')):
        continue
    match = re.match(r'([^\s=:]+)\s*(?:[=:]\s*)?(.*)', line)
    if match:
        properties[match.group(1)] = match.group(2).strip()

required = ('NUVIO_SUPABASE_URL', 'NUVIO_SUPABASE_ANON_KEY')
missing = [key for key in required if not properties.get(key) and not os.environ.get(key, '').strip()]
if len(missing) == len(required):
    url = 'https://api.nuvio.tv/.well-known/nuvio'
    try:
        with urllib.request.urlopen(url, timeout=15) as response:
            if urllib.parse.urlsplit(response.url).netloc != 'api.nuvio.tv' or urllib.parse.urlsplit(response.url).scheme != 'https':
                raise ValueError('unexpected discovery redirect')
            document = json.load(response)
        backend = document.get('backend_url', '').strip()
        key = document.get('publishable_key', '').strip()
        parsed = urllib.parse.urlsplit(backend)
        if (document.get('version') != 1 or document.get('service', '').lower() != 'nuvio'
                or parsed.scheme != 'https' or parsed.netloc != 'api.nuvio.tv'
                or parsed.query or parsed.fragment or parsed.path not in ('', '/')
                or not document.get('capabilities', {}).get('email_password_auth')
                or not key or key.startswith('sb_secret_')
                or any(c in backend + key for c in '\r\n')):
            raise ValueError('invalid official client configuration')
    except Exception as error:
        raise SystemExit('Could not retrieve the official Nuvio account configuration: ' + str(error))
    with Path('local.properties').open('a', encoding='utf-8') as file:
        file.write('\nNUVIO_SUPABASE_URL=' + backend + '\nNUVIO_SUPABASE_ANON_KEY=' + key + '\n')
    print('Official Nuvio client configuration loaded (key not displayed).')
elif missing:
    raise SystemExit('Missing Nuvio account configuration: ' + ', '.join(missing) +
                     '. Supply both values for a custom backend, or neither for the official backend.')
else:
    print('Nuvio account configuration is present (values not displayed).')
PY
