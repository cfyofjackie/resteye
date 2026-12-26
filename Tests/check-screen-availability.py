"""Run macOS availability checks against the current ReminderModel source."""
from pathlib import Path
import subprocess

root = Path(__file__).resolve().parents[1]
output = root / ".build/verification"
output.mkdir(parents=True, exist_ok=True)
sources = ["ReminderModel.swift", "MascotChoice.swift", "ScreenAvailability.swift", "ScreenAvailabilityMonitor.swift", "BlinkReminderClock.swift",
           "EyeRestSession.swift", "FullscreenReminderPolicy.swift", "FullscreenDetector.swift",
           "IdleActivityPolicy.swift", "ReminderPlacement.swift"]
binary = output / "screen-availability-checks"
subprocess.run(["swiftc", "-parse-as-library",
                *[str(root / "Sources/RestEye" / name) for name in sources],
                str(root / "Tests/ScreenAvailabilityChecks.swift"), "-o", str(binary)], check=True)
subprocess.run([str(binary)], check=True)
