"""Stage an isolated Android profiler without changing the normal project or package."""
from pathlib import Path
import shutil
root = Path(__file__).resolve().parents[2]
stage = root / "build/m7/soak/project"
stage.mkdir(exist_ok=True, parents=True)
for name in ("assets", "scenes", "scripts"):
    shutil.copytree(root/name, stage/name, dirs_exist_ok=True)
for name in ("project.godot", "default_bus_layout.tres"):
    shutil.copyfile(root/name, stage/name)
shutil.copyfile(root/"tests/device/thermal_runner.gd", stage/"scripts/ui/boot.gd")
preset = (root/"export_presets.cfg").read_text()
preset = preset.replace("com.nurheli.demolitionking.debug", "com.error302.demolitionking.profile")
preset = preset.replace("Demolition King Debug", "DK Thermal QA")
(stage/"export_presets.cfg").write_text(preset)
