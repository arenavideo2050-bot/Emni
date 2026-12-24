# AI Agent Execution Plan & Rules

The developer is the **Project Director** (+ main AI agent for
allocation, approval and integration). Agents work **one at a time** —
never two agents editing the same files concurrently. One AI agent
can take each role sequentially; six subscriptions are not required.

| Agent | Responsibility |
|---|---|
| 01 | Architecture, folder structure, technical planning |
| 02 | Player, camera, NPC, missions |
| 03 | Buildings, environment, 3D models |
| 04 | Historical research, story, dialogue |
| 05 | Menu, HUD, audio, subtitles |
| 06 | Testing, bug reports, performance |

## Mandatory rules for every agent

1. Inspect the existing project structure before changing anything.
2. Do not change the architecture without approval.
3. Check dependencies before implementing.
4. Split work into small tasks with acceptance criteria.
5. Test every completed task.
6. Say honestly what is incomplete; never present placeholders as done.
7. Report changed files after every task.
8. Leave a handoff report for the next agent.
9. If a task cannot be done, propose an alternative.
10. Commit stable milestones to Git.

> Never tell an agent "make the whole game". Always give a specific
> task, acceptance criteria and a test.

## Master instructions (summary)

Zero budget · Solo + AI · Godot 4.x + GDScript · Blender · Free assets
only (verify licences) · No paid APIs/services · No mandatory online
connection · Modular chapters (1952, 1971, 1972–81, 1982–90,
1991–2008, 2009–17, 2018–23, 2024) · Historical facts researched and
documented; verified history vs. disputed accounts vs. fiction kept
separate · Six phases, never skip · Test PC **and** Android · Commit
stable milestones · Report incomplete work honestly.

## Handoff report format

After each phase/task, report:

- Completed tasks
- Incomplete tasks
- Changed files
- Tests performed + results
- Known bugs / performance issues
- Next-phase dependencies

## Release strategy

| Release | Contents |
|---|---|
| Alpha 0.1 | Player + basic world |
| Alpha 0.2 | NPC + mission + dialogue |
| Demo 0.5 | Complete Chapter 1952 |
| Beta 0.8 | Multiple historical chapters |
| Version 1.0 | Full planned story and chapters |

Publishing: PC via GitHub Releases / itch.io (free); Android via
direct APK first, Google Play Store later ($25 one-time fee).
