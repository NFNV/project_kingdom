# Handcrafted HUD

The shared clock uses four original gouache medallions: sunrise, daylight,
sunset and a starry crescent-moon night. Each depicts the same mill landscape
inside a carved wooden botanical frame. A single transparent atlas supplies
four runtime texture regions; the drawings dissolve near the next time phase.
The twenty-minute cycle and exact HH:MM display are unchanged. Both the main
RPG and the chibi overworld use this clock.

The bottom-left dock displays clickable Wind burst (Q / X), Moon dart (Z),
and Moonfire (C) paintings from the combat arena. Recharge dims each skill;
Moonfire shows remaining throws. Equipment-dependent Wind recharge is preserved.
The dock hides inside shops and the mill and disables offensive skills in
peaceful areas. [Current combat controls](COMBAT.md).

The location card, journal, health meter, minimap, interaction prompts, travel
labels, dialogue panel, notices and bottom control hints use less screen space.
The journal sits under the minimap at the right, leaving the left side open for
the skill dock. Inventory, journal, merchant and pause screens keep their usable
modal layouts. In the overworld the miniature map, location card and footer are
also smaller; curvature implementation controls appear with diagnostics.

In Briarwood, a compact turquoise stamina bar sits beneath health. The meter turns amber when exhausted. The bottom hint lists guard, deliberate
parry, quickstep, lock, heavy and skill controls. The equipment screen includes the shield offhand.

Assets are saved in `assets/hud/`. They were produced with **built-in imagegen**;
[generation.json](assets/hud/generation.json) records full prompts, original
paths, final workspace paths, dimensions and hashes. Original PNG bytes and
transparency are preserved; atlas cropping occurs at runtime.

Verification: `tools/preview_handcrafted_hud.gd` renders town, four combat time
phases, cooldown, mill and overworld views. It checks the actual viewport mouse
hit target, accurate clock times, icon bounds and compact bar dimensions. The
normal 1280×720 window now uses an internal 2560×1440 viewport; the HUD retains
its authored 1920×1080 coordinates through a 4/3 canvas scale. Native captures
show the internal viewport. The script also opens a 1920×1080 output window.
It uses an isolated `/tmp` save path. Results: `handcrafted_hud_results.json`.
The existing skill, atmosphere and complete journey regression suites pass.
These are rendering and behavior checks, not a new performance benchmark.

Previews: [combat](previews/hud_wilds_day_1080.png),
[night clock](previews/hud_wilds_night_720.png),
[cooldown](previews/hud_cooldown_720.png),
[town](previews/hud_town_720.png),
[overworld](previews/hud_overworld_night_1080.png).
