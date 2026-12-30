"""Collect final process usage even for jobs shorter than a sampling interval."""
import json
import os
import sys

pid = os.posix_spawnp(sys.argv[2], sys.argv[2:], os.environ)
_, status, usage = os.wait4(pid, 0)
with open(sys.argv[1], "w", encoding="utf-8") as output:
    json.dump({"cpu_s": usage.ru_utime + usage.ru_stime,
               "rss_mb": usage.ru_maxrss / (1048576 if sys.platform == "darwin" else 1024)}, output)
sys.exit(os.waitstatus_to_exitcode(status))
