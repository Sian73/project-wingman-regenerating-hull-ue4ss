# Source provenance and inspiration

## Independent implementation statement

No Cheat Engine table, source file, Lua code, binary, or other asset from fairport's **Regenerating Health - Cheat Engine Table** was downloaded, supplied to Codex, opened, decompiled, or incorporated into this project.

The implementation inputs were:

1. The publicly visible functional description of fairport's mod: regenerating HULL at a fixed rate with selectable ceilings.
2. Sian73 / PARALLAX's requirements for the new behavior and release configuration.
3. The project owner's existing, independently developed UE4SS workspace mechanisms for locating Project Wingman's player pawn and safely reading/writing `g_Health` on the current UE4.27 build.
4. Fresh Lua code produced by OpenAI Codex under Sian73 / PARALLAX's direction and validated through the project owner's in-game testing.

## Inspiration credit

fairport (Nexus user fairport2756) is credited as the inspiration for the gameplay concept:

- [Regenerating Health - Cheat Engine Table](https://www.nexusmods.com/projectwingman/mods/349)

The referenced mod states an MIT License and permissive reuse terms. Those terms have not been relied upon to incorporate source or assets here because none were used. This acknowledgement does not identify fairport as an upstream code author or co-author of Regenerating HULL (UE4SS).

## AI disclosure

Generative AI produced the majority of the Lua implementation and documentation. The specific tool was OpenAI Codex. Sian73 / PARALLAX supplied the gameplay design and requirements, directed the implementation, performed in-game acceptance testing, and is responsible for release and support decisions.
