"""Run the standalone macOS checks against the production Swift sources."""
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
session = ["EyeRestSession.swift", "BlinkReminderClock.swift"]
model = session + [
    "ReminderModel.swift", "MascotChoice.swift", "ScreenAvailability.swift",
    "ScreenAvailabilityMonitor.swift", "FullscreenReminderPolicy.swift",
    "FullscreenDetector.swift", "IdleActivityPolicy.swift", "ReminderPlacement.swift",
]
suites = {
    "ScreenAvailabilityChecks": model,
    "PauseAndUpdateChecks": model + ["AppUpdater.swift"],
    "ReminderSchedulingChecks": model,
    "ExtendedRestChecks": session,
    "IdleActivityChecks": ["IdleActivityPolicy.swift"],
    "OnboardingPresentationChecks": ["OnboardingPresentationPolicy.swift"],
    "MascotMotionChecks": ["MascotMotion.swift"],
    "NotchGazeMotionChecks": ["NotchGazeMotion.swift"],
}

with tempfile.TemporaryDirectory(prefix="rest-eye-checks-") as directory:
    output = Path(directory)
    for name, sources in suites.items():
        binary = output / name
        subprocess.run(
            ["swiftc", "-parse-as-library", "-warnings-as-errors",
             "-module-cache-path", str(output / "module-cache"),
             *[str(root / "Sources/RestEye" / source) for source in sources],
             str(root / "Tests" / f"{name}.swift"), "-o", str(binary)],
            check=True,
        )
        subprocess.run([str(binary)], check=True)
