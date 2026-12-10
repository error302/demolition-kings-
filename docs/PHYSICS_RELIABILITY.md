# DEMOLITION KING — Critical Wrecking Ball Physics and Collision Overhaul

## Priority: P0 — Core Gameplay Blocker

The current wrecking ball swing feels unnatural, and the ball sometimes passes directly through solid objects without producing a proper collision or destruction response.

Treat these issues as critical gameplay defects. Do not prioritize additional levels, advertisements, menus or cosmetic features until the core demolition physics is reliable and satisfying.

Read the existing master plan and inspect the current implementation before making changes.

## 1. Audit the Existing Physics

Identify the actual root causes by inspecting:

- Wrecking ball movement scripts.
- Crane and cable architecture.
- Physics joints and constraints.
- Collision layers and masks.
- Collision shape dimensions and alignment.
- Rigid body mass, gravity, damping and friction.
- Physics simulation frequency.
- Building and debris collision shapes.
- Destructible object lifecycle.
- Swipe gesture input and force application.
- Active Godot physics backend.

Enable visible collision shapes during debugging.

Determine whether the ball is experiencing physics tunneling, missing colliders, disabled collisions, incorrect collision masks, transform-based movement or another implementation defect.

Do not simply increase damage values to conceal collision problems.

## 2. Implement Natural Pendulum Physics

The wrecking ball must behave like a heavy suspended physical object.

Use a properly configured `RigidBody3D` with a stable pendulum or cable constraint connected to the crane anchor.

Evaluate `PinJoint3D`, a suitable alternative joint arrangement, or a stable custom constraint if necessary.

Requirements:

- Gravity naturally accelerates the ball toward the bottom of its swing.
- Momentum carries the ball upward after passing the lowest point.
- The cable maintains its intended length and remains attached.
- Changing direction requires overcoming existing momentum.
- The swing gradually slows when the player stops applying input.
- Collisions transfer momentum and reduce the ball's velocity naturally.
- The ball rebounds or pushes through genuinely fractured material according to the collision response.
- Crane movement influences the suspended ball naturally.

Never animate the physical ball using direct position changes, Tween-based transforms or frame-by-frame teleportation during gameplay.

Apply controlled forces or impulses through the physics simulation.

Separate visual cable rendering from the physical constraint where appropriate. Avoid unnecessarily simulating dozens of individual chain links on mobile.

## 3. Redesign Swipe-to-Swing Controls

Implement an intuitive pull-back, swipe and release interaction.

- Drag or swipe in the desired swing direction.
- Use a small visual indicator to communicate the intended direction and power.
- Translate swipe speed and distance into bounded physical force.
- Allow the player to build momentum through correctly timed swipes.
- Allow opposite-direction swipes to slow or redirect the ball naturally.
- Preserve momentum after the player releases their finger.
- Prevent unrealistic instant acceleration or reversal.
- Provide adjustable swipe sensitivity.
- Keep the interaction independent of rendering frame rate.

Convert screen-space gestures into appropriate world-space directions relative to the gameplay camera and project the applied force onto the permitted swing direction.

Use arcade-assisted physics where necessary to make controls enjoyable, but never sacrifice believable weight or reliable collisions.

## 4. Eliminate Collision Tunneling

Enable and validate continuous collision detection on the wrecking ball:

`continuous_cd = true`

Use a correctly sized `SphereShape3D` aligned with the visible ball mesh.

Ensure that:

- Every solid demolition target has an appropriate physical collider.
- Collision layers and masks permit the intended interactions.
- Structural walls, columns and floors have sufficient collision thickness.
- Dynamic debris uses primitive or convex collision shapes where practical.
- Dynamic rigid bodies do not rely on inappropriate concave triangle-mesh colliders.
- Collision shapes are not accidentally disabled during destruction transitions.
- The wrecking ball cannot pass through an intact structure without valid physical interaction.

Start with 60 physics ticks per second. Test 90 or 120 ticks if required, but profile the additional CPU cost on Android.

Evaluate Jolt Physics against the existing backend if constraint instability or tunneling persists. Do not switch engines blindly.

If continuous collision detection alone is insufficient, implement a robust swept-sphere collision safeguard using the actual ball radius and previous/current physics positions.

Use shape casts rather than relying exclusively on a center-point raycast. Integrate the safeguard with physical collision resolution so it does not cause duplicate damage, artificial impulses or double-scoring.

## 5. Correct Structural Destruction

Buildings must respond to actual physical impacts.

Calculate damage using relevant factors such as:

- Relative impact velocity.
- Effective mass.
- Contact impulse.
- Impact direction.
- Material resistance.
- Existing structural damage.

Where available, use reliable contact information from the physics simulation.

Implement progressive damage:

1. Light impact causes minor cracking or surface damage.
2. Stronger impact fractures structural components.
3. Broken components become physically simulated debris.
4. Unsupported sections collapse naturally.
5. Falling debris can damage other destructible components.

Ensure intact and fractured collision representations transition consistently within the physics lifecycle.

Never remove an entire wall collider simply because the wrecking ball touches it.

Do not award damage continuously for resting contact. Use proper impact thresholds and duplicate-event prevention.

## 6. Improve the Feeling of Weight and Impact

Synchronize all feedback with actual physics events.

During the swing:

- Chain tension and rattling sounds.
- Air movement and directional swoosh sounds.
- Mechanical crane movement.
- Subtle motion trails at higher speeds.

During impact:

- Material-specific collision audio.
- Concrete fractures and flying debris.
- Controlled camera impulse.
- Short haptic vibration.
- Dust particles proportional to impact strength.
- Appropriate ball deceleration and rebound.

During structural collapse:

- Cascading debris sounds.
- Deep structural rumbling.
- Material-specific secondary collisions.
- Genuine chain-reaction scoring.
- Achievement feedback for significant destruction.

Avoid excessive bouncing, exaggerated camera shaking and constant visual effects.

The player should feel that the ball has considerable mass, not that it is made of rubber.

## 7. Physics Debugging Tools

Create a development-only physics diagnostics overlay displaying:

- Ball velocity.
- Ball mass.
- Applied force.
- Swing angle.
- Cable length and constraint error.
- Contact count.
- Impact impulse or estimated impact energy.
- Collision target and material.
- Physics frame time.
- Active rigid body count.
- Suspected tunneling events.

Expose tunable physics parameters through reusable Godot Resources rather than scattering hardcoded values across scripts.

## 8. Mandatory Regression Tests

Create a dedicated physics testing environment containing:

- Thin concrete walls.
- Thick concrete walls.
- Brick structures.
- Structural columns.
- Stacked debris.
- Reinforced materials.
- Immovable obstacles.
- Multi-storey destructible buildings.

Test low-speed, medium-speed and maximum-speed impacts, including repeated swings and glancing collisions.

Test at 30 FPS, 60 FPS and under simulated frame drops.

Acceptance criteria:

- No observed unexplained pass-through collisions across at least 100 repeated maximum-speed impacts against intact solid test objects.
- No spontaneous cable detachment.
- No unrealistic acceleration or infinite momentum buildup.
- No uncontrolled physics explosions.
- Natural swing acceleration and deceleration.
- Predictable player control.
- Physically convincing impact response.
- Stable gameplay during large structural collapses.
- Responsive touch controls on a physical Android device.

## 9. Completion Requirements

Implement these changes in the existing game.

Preserve working contracts, progression, achievements, saved data, audio and user interface functionality.

Provide a report identifying:

- The actual root causes discovered.
- Files and scenes modified.
- Physics settings changed.
- Collision regression test results.
- Desktop and Android performance measurements.
- Outstanding limitations.

Update `DEMOLITION_KING_MASTER_PLAN.md` and `STATUS.md`.

Do not mark this task complete merely because the game compiles. The wrecking ball must be physically reliable, intuitive to control and genuinely satisfying to use.