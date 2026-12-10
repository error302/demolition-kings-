# DEMOLITION KING — Gameplay Controls, Destruction Feedback and Audio Overhaul

## 1. Objective

Audit and overhaul the existing gameplay controls, interaction mechanics, destruction feedback, animations, sound design and haptic feedback.

The current controls are not enjoyable or intuitive enough. Transform the game into a polished, satisfying mobile experience where players genuinely enjoy operating heavy machinery and demolishing structures.

Read `DEMOLITION_KING_MASTER_PLAN.md` and inspect the existing implementation before making changes. Preserve working functionality.

## 2. Screen Orientation

Adopt landscape orientation as the primary gameplay experience.

- Support landscape-left and landscape-right.
- Optimize camera framing for different mobile screen sizes.
- Respect display cutouts and safe areas.
- Maximize the visible demolition environment.
- Avoid oversized buttons, unnecessary panels and intrusive HUD elements.
- Allow the player to focus on the machinery and structure.

Update existing documentation to reflect the orientation change.

## 3. Gesture-Based Controls

Replace cumbersome on-screen controls with intuitive, responsive touch gestures wherever practical.

### Wrecking Ball

- Swipe left or right to swing the wrecking ball.
- Swipe diagonally to influence its swing direction within physically achievable limits.
- Swipe upward to raise the wrecking ball.
- Swipe downward to lower it.
- Swipe faster for stronger swings, within balanced machine limits.
- Allow repeated swipes to build momentum naturally.
- Preserve believable inertia, gravity and pendulum movement.
- Do not teleport the wrecking ball or instantly reverse its momentum.

The machinery must respond visually and audibly as soon as the gesture is recognized.

### Excavator

- Swipe horizontally to rotate the upper carriage.
- Swipe vertically to control the boom.
- Provide an intuitive secondary gesture or compact control for extending the arm.
- Allow dragging the bucket toward a reachable target using constrained inverse kinematics.
- Provide precise bucket curling and grabbing controls.

### Bulldozer

- Swipe forward to accelerate.
- Swipe backward to reverse or brake.
- Swipe sideways to steer.
- Provide a compact blade-height control.
- Ensure pushing debris feels powerful and physically convincing.

### Camera

- Two-finger pinch to zoom.
- Two-finger drag to orbit or reposition the camera.
- Double-tap an unobstructed area to reset the camera.
- Prevent camera gestures from accidentally operating machinery.
- Include camera sensitivity and control sensitivity settings.

Implement gesture recognition with configurable thresholds, dead zones, smoothing, multi-touch handling and proper gesture cancellation.

Keep keyboard and controller support for development and optional accessibility.

## 4. Satisfying Swipe Feedback

Every valid demolition gesture should produce immediate, rewarding feedback.

Implement:

- Subtle golden swipe trails.
- Motion streaks following fast machinery movements.
- A small animated power indicator when building swing momentum.
- Responsive machinery animations.
- Short mechanical audio cues.
- Optional light haptic feedback.
- Smooth visual transitions between aiming, swinging and impact.

Feedback should reinforce the physical action rather than clutter the screen.

Do not reward meaningless repeated swipes. Reward actual skill, destruction and successful contract progress.

## 5. Impact and Destruction Feedback

Every collision should communicate the force and material of the impact.

Implement layered feedback based on collision strength:

### Light Impact

- Small dust particles.
- Light concrete cracking sound.
- Minor surface damage.

### Medium Impact

- Visible structural cracks.
- Concrete fragments.
- Stronger collision audio.
- Subtle camera impulse.
- Short vibration.

### Heavy Impact

- Large structural fractures.
- Satisfying low-frequency impact sound.
- Dust clouds and flying debris.
- Brief, controlled camera shake.
- Stronger haptic impulse.
- Optional brief hit-stop effect without destabilizing physics.

### Major Structural Collapse

- Cascading structural destruction.
- Layered concrete, glass and steel sounds.
- Deep rumbling audio.
- Animated score accumulation.
- Cinematic camera framing where appropriate.
- A distinct achievement sound.

Never replace actual physics-driven destruction with purely cosmetic explosions.

## 6. Positive Feedback Inspired by Duolingo

Create original, uplifting audiovisual feedback that makes successful actions feel rewarding.

Use responsive animation, pleasant sound design and clear achievement recognition rather than copying Duolingo's proprietary sounds or assets.

Introduce contextual achievements such as:

- PERFECT HIT!
- MASSIVE IMPACT!
- CLEAN DEMOLITION!
- CHAIN REACTION!
- COMBO x3!
- TOTAL COLLAPSE!
- CONTRACT COMPLETE!

Each achievement should have an appropriate combination of animated typography, sound, particles and optional haptics.

Use polished spring animations, subtle scale effects, golden highlights and smooth disappearance transitions.

Major accomplishments should feel more rewarding than ordinary impacts.

Avoid excessive effects, constant notifications, manipulative reward schedules or unnecessary interruptions.

## 7. Dynamic Heavy Machinery Audio

Sound design is a core gameplay requirement, not an optional finishing feature.

Implement a layered audio system covering:

### Machinery

- Engine startup and shutdown.
- Engine idle loops.
- RPM-dependent engine acceleration.
- Hydraulic pump movement.
- Hydraulic arm extension and retraction.
- Metal joint movement.
- Crane rotation.
- Chain rattling and tension.
- Caterpillar track movement.
- Bulldozer blade scraping.
- Heavy machinery reversing.

Engine pitch and volume must respond dynamically to actual machine speed, movement, load and operating state.

Use spatial 3D audio where appropriate.

### Destruction

Create distinct audio categories for:

- Concrete cracking.
- Concrete breaking.
- Bricks collapsing.
- Glass shattering.
- Wood splintering.
- Steel bending.
- Metal impacts.
- Debris bouncing.
- Rubble scraping.
- Large structural collapse.
- Individual debris landing.

Buildings and debris must produce sounds when they physically collide with the environment, not only when struck by the machinery.

Use randomized sound variations and subtle pitch variation to prevent repetition.

### Environmental Audio

- Construction-site ambience.
- Wind.
- Distant industrial machinery.
- Subtle environmental background sounds.

All audio assets must be original or appropriately licensed for commercial distribution.

## 8. Audio Architecture

Create a centralized audio system with dedicated buses:

- Master
- Music
- Machinery
- Destruction
- Environment
- UI
- Achievement Feedback

Implement audio pooling, collision thresholds, distance attenuation, sound cooldowns, prioritization and concurrency limits.

Prevent hundreds of simultaneous debris collisions from overwhelming the audio mixer or degrading Android performance.

Use impact energy and material type to determine appropriate sound selection and volume.

Provide independent volume controls, mute options and persistent audio settings.

Ensure audio pauses and resumes correctly when the application loses focus.

## 9. Haptic Feedback

Implement optional Android vibration feedback.

Differentiate between:

- Gesture confirmation.
- Light collisions.
- Heavy collisions.
- Structural collapse.
- Contract completion.

Use short, controlled pulses rather than continuous vibration.

Provide an intensity setting and the ability to disable vibration entirely. Gracefully handle devices without suitable haptic capabilities.

## 10. Gameplay HUD

Redesign the interface to emphasize the demolition environment.

Display only essential information during gameplay:

- Contract objective.
- Destruction percentage.
- Remaining attempts or time, where applicable.
- Score and combo indicator.
- Pause button.
- Small contextual machinery controls.

Avoid large permanent control panels that obstruct the building or machinery.

Introduce gesture tutorials during the first contract. Use animated hands or arrows demonstrating the required swipe, then automatically remove them once the player understands the controls.

## 11. Performance Requirements

Implement all effects with mobile performance in mind.

- Pool particles, audio emitters and reusable debris objects.
- Limit simultaneous dynamic physics bodies.
- Reduce effects automatically on low graphics settings.
- Prevent gesture input from being blocked by destruction effects.
- Avoid unnecessary per-frame allocations.
- Maintain stable physics simulation.
- Target stable 30 FPS on supported budget devices and 60 FPS on capable devices.
- Include reduced-motion, camera-shake and haptic settings.

Prioritize responsive gameplay over unnecessary graphical complexity.

## 12. Implementation and Acceptance Criteria

Implement these changes in the existing Godot project rather than creating another disconnected prototype.

Test the following:

- A new player can operate the wrecking ball within seconds.
- Swipe direction and speed produce predictable responses.
- Camera gestures do not accidentally trigger machinery.
- Heavy machinery sounds respond naturally to movement.
- Falling rubble produces material-appropriate collision sounds.
- Large collapses feel visually and audibly satisfying.
- Achievement feedback is immediate and pleasant.
- Repeated collisions do not cause audio distortion.
- Touch controls remain responsive during major destruction events.
- Landscape layouts function across different screen sizes.
- The game remains playable offline.
- Existing progression, contracts and saved data remain functional.

Test on a physical Android device, not exclusively through the Godot desktop editor.

Update the master plan, development status and testing documentation. Report implemented changes, measured performance, outstanding issues and any unverified functionality.

Do not simply describe how these features could work. Implement, integrate, test and refine them.

The final experience should feel like a commercially polished mobile demolition game, not a basic physics demonstration.