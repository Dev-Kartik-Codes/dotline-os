#!/usr/bin/env python3
"""Allow offline Anaconda installations from containers-storage: bootc sources.

Fedora 45 Anaconda 45.30 hardcodes BootcSourceModule.network_required -> True,
which blocks both interactive GUI installs (when network adapter is disconnected)
and automated offline cmdline installs even when the complete payload image is
already embedded locally in /var/lib/containers/storage.
"""

from __future__ import annotations

import glob
import os
import shutil
import subprocess
import sys


OLD_SNIPPET = """    def network_required(self):
        \"\"\"Does the source require a network?

        :return: True or False
        \"\"\"
        return True
"""

NEW_SNIPPET = """    def network_required(self):
        \"\"\"Does the source require a network?

        Local containers-storage: payloads do not require network access.

        :return: True or False
        \"\"\"
        return not (self._configuration.sourceImgRef or "").startswith("containers-storage:")
"""


def main() -> int:
    paths = glob.glob(
        "/usr/lib*/python*/site-packages/pyanaconda/modules/payloads/source/bootc/bootc.py"
    )
    if len(paths) != 1:
        raise RuntimeError(f"Expected exactly 1 Anaconda bootc.py, found: {paths}")

    target = paths[0]
    content = open(target, encoding="utf-8").read()
    if NEW_SNIPPET in content:
        print(f"Already patched: {target}")
    elif OLD_SNIPPET in content:
        updated = content.replace(OLD_SNIPPET, NEW_SNIPPET, 1)
        with open(target, "w", encoding="utf-8") as fh:
            fh.write(updated)
        cache_dir = os.path.join(os.path.dirname(target), "__pycache__")
        if os.path.isdir(cache_dir):
            shutil.rmtree(cache_dir)
        subprocess.check_call([sys.executable, "-m", "compileall", "-q", "-f", target])
        subprocess.check_call([sys.executable, "-O", "-m", "compileall", "-q", "-f", target])
        print(f"Patched: {target}")
    else:
        raise RuntimeError(
            f"Unexpected BootcSourceModule.network_required implementation in {target}"
        )

    # Self-test both offline and online transports.
    from pyanaconda.modules.payloads.source.bootc.bootc import BootcSourceModule

    mod = BootcSourceModule()
    mod.configuration.sourceImgRef = "containers-storage:ghcr.io/dev-kartik-codes/dotline-core:45"
    assert mod.network_required is False, "Expected network_required=False for containers-storage:"
    mod.configuration.sourceImgRef = "registry:ghcr.io/dev-kartik-codes/dotline-core:45"
    assert mod.network_required is True, "Expected network_required=True for registry:"
    print("PATCHED_BOOTC_NETWORK_REQUIRED_OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
