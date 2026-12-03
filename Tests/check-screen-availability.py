"""Run macOS availability checks against the current ReminderModel source."""
from pathlib import Path
import subprocess

root = Path(__file__).resolve().parents[1]
output = root / ".build/verification"
output.mkdir(parents=True, exist_ok=True)
source = (root / "Sources/RestEye/main.swift").read_text()
model = source[source.index("@MainActor final class ReminderModel"):source.index("\nstruct MenuView:")]
generated = output / "ReminderModel-under-test.swift"
generated.write_text("import AppKit\nimport SwiftUI\nimport Combine\n" + model)
sources = ["MascotChoice.swift", "ScreenAvailability.swift", "ScreenAvailabilityMonitor.swift", "BlinkReminderClock.swift",
           "EyeRestSession.swift", "FullscreenReminderPolicy.swift", "FullscreenDetector.swift",
           "ReminderPlacement.swift"]
binary = output / "screen-availability-checks"
subprocess.run(["swiftc", "-parse-as-library", str(generated),
                *[str(root / "Sources/RestEye" / name) for name in sources],
                str(root / "Tests/ScreenAvailabilityChecks.swift"), "-o", str(binary)], check=True)
subprocess.run([str(binary)], check=True)
