# Neon Foundry Racing

This Godot project contains approved game content. Develop and review assets in the original Neon Foundry Racing workshop before bringing them here.

The first playable scene is the Foundry / 01 starter garage with the rear lounge, front workshop, and empty SD-02 cradle. Use WASD and mouse on desktop. On Android, move with the left thumb, look with the right thumb, and tap Low View to lower the camera.

## Open the project

Open `project.godot` and run the main scene. The branded launch screen leads to the main menu. Select **Enter Garage** to load the starter garage. The garage was verified with Godot 4.7.2. The Android preset targets ARM64 and retains the garage review renderer. Export with matching Godot templates and a local Android SDK/signing identity. Create the ignored `build/` directory before exporting to `build/Neon-Foundry-Racing.apk`.

Scene files are under `scenes/garage`, scripts under `scripts/garage`, and the approved runtime models under `assets/garage`.
