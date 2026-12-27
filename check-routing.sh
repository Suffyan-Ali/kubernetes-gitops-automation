#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
rendered=$(mktemp)
trap 'rm -f "$rendered"' EXIT
kubectl kustomize . > "$rendered"
python3 verify-selectors.py < "$rendered"
python3 - "$rendered" <<'CHECK'
import copy
import subprocess
import sys
from pathlib import Path

import yaml

documents = list(yaml.safe_load_all(Path(sys.argv[1]).read_text()))
for case, reason in [('selector', 'Service selector misses Pod labels'), ('port', 'Port mismatch')]:
    test = copy.deepcopy(documents)
    svc = next(doc for doc in test if doc['kind'] == 'Service' and doc['metadata']['name'] == 'nginx-service')
    if case == 'selector':
        svc['spec']['selector']['app'] = 'missing'
    else:
        svc['spec']['ports'][0]['targetPort'] = 65534
    result = subprocess.run([sys.executable, 'verify-selectors.py'], input=yaml.safe_dump_all(test),
                            text=True, capture_output=True, check=False)
    if result.returncode == 0 or reason not in result.stderr:
        raise SystemExit(f'Unexpected result for {case}: {result.stderr}')
    print(f'Rejected simulated {case} mismatch')
CHECK
