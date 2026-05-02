Godot First-person Immersive Toolkit (or G.I.F.T)
https://github.com/CrookedSmileStudios/godot-immersive-first-person-toolkit-dev

This is a cleaner and improved version of this old project that I made some tutorials on:
https://github.com/CrookedSmileStudios/ultimate_immersive_fps_horror

Its mostly a refactor and reorganization of the messy code thats been full of technical debt since I first started. What's in this new project is a cleaner and more stable base from which to develop from.

While most implementations are simple and may not work for every game (or your game specifically) I hope they serve as a basis for
a demo or a cornerstone from which to learn and make your own more complex systems.

New Features:

Dynamic Foostep Sounds (based on surface you are walking on)
Improved Physics Collision Sounds
Reworked Doors (LMB pulls doors towards you, RMB pushes them away)
Reworked Switchs (LMB pulls them down, RMB pushes them back up)
Simple One Click (Like a button)

Existing Features Reimplemented:

Player Controller w/ Run, Jump (w/ sounds), Crouch, Headbobbing
Wheel System
Item Pickup
Note/Inspectable System

Some of the systems I have implemented in the old controller I dont have in this version. This includes:

Sanity System (Along with the shader system)
Inventory System (Item pickups just disappear. No inventory, no way to hold items in hand)
Dynamic Reticles
Probably some more things I am forgetting.

The Sanity System wasn't hugely popular so I didn't bother to reimplement a rather complicated system that not many people seemed to use. The system itself is fairly loosely coupled with the old controller, so It should be simple to implement in this one if you wanted to.

Everything to do with the inventory system proved to be a headache for new devs to Godot. Connecting Signals, storing scene data, holding items in your hand but not them clipping through walls, etc...

My implementation lacked clarity, had plenty of bugs and oversights, and overall didn't help new devs to learn the strategy well (in my opinion) so that will have to be rethought.

I dont know when Ill come back to Godot / Youtube, right now spending as much time as I can with my wife and daughter are my top priority, but I didn't want this code rotting away in a private repo somewhere.

That being said I am still active in the Discord and my email should you need to contact me.
https://discord.gg/DvHy3WBa58
crookedsmilestudios@protonmail.com

Thank All!
