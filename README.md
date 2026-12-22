# Sparkle-Cuis

The client side of Sparkle (GemTalk Systems), the GemStone/S inspector, debugger and evaluator, ported to Cuis
Smalltalk 7.8 and run headless, over RSR-Cuis.

## Disclosure

The author of this repository is not a programmer. The port and the documentation were
written by Claude (Anthropic's Claude Code) under his direction: he chose what to port, how faithful to stay and what
to leave out, but he did not read the code, and no human has read every line of it. What stands in for that reading:
no commit touches Sparkle-Tools-Common or Sparkle-Services-Common (method sources unchanged); every change to upstream
is a commit on branch `cuis` of the fork, with the reason in the message; `git diff development..cuis` shows them
all; the eight `.pck.st` regenerate from that branch with Tonel-Pck; upstream's 23 tests that need no stone pass on Cuis.

Against a real GemStone/S 64 Bit 3.7.6 stone, in both connection modes (Direct and GCI), this was exercised from a
headless Cuis: connect, open a taskspace, evaluate an expression and get its result back; inspect an object created
in the stone (its `Raw` view, 26 fields) and navigate to one field; list the gem's processes (name, priority, state);
open a debugger on `1 / 0` (exception text, three frames) and on `nil foo`, terminate it and keep evaluating;
disconnect. Stepping, restarting frames and views other than `Raw` were not exercised. There is no client-side test
suite for the services; `cuis/doc/running-headless.md` records the sessions.

Not reviewed or endorsed by GemTalk Systems. Use it with that in mind.

## Prerequisites

Tested on Cuis Smalltalk 7.8, 64-bit, Windows x64. Other Cuis versions or platforms will probably work but might not.

- Cuis's `Network-Kernel` package (it ships in `Packages/System`).
- RSR-Cuis (sibling repository), the port of RemoteServiceReplication, and `Announcements` (sibling repository),
  which RSR-Base and Sparkle-Tools-Common require.
- `BlockClosure>>cull:`, which the Cuis 7.8 kernel does not have and RSR needs. Load Cuis's own `SqueakCompatibility`
  (`CompatibilityPackages/SqueakCompatibility.pck.st` in the Cuis-Smalltalk-Dev repository at commit `f634172` (`provides 1 45`; not in the 7.8 release, and later commits use semver headers that Cuis 7.8 does not read); copy that one file into your project directory rather than cloning Cuis-Smalltalk-Dev there), or copy `BlockClosure>>cull:` verbatim from it into a small package of your
  own, before RSR-Base and Sparkle. Nothing here declares a requirement on either; loading neither makes RSR fail at run
  time at the first `cull:`.
- CuisGemStoneFFI (sibling repository): Sparkle-Headless requires its package `GemStoneFFI`, as upstream's baseline
  requires PharoGemStoneFFI. The GemStone client libraries are needed only for the GCI mode (see that repository).
- A GemStone/S stone (tested: 3.7.6) with Sparkle installed (upstream's `src-gs/bootstrapSparkle.gs`).

## Installation

Clone the repositories side by side in the Cuis project directory (Cuis finds packages in any of its subdirectories),
or download them as zips and unzip them there:

```
git clone https://github.com/fiel-afb/Cuis-Announcements.git Announcements
git clone https://github.com/fiel-afb/RSR-Cuis.git RSR-Cuis
git clone https://github.com/fiel-afb/CuisGemStoneFFI.git CuisGemStoneFFI
git clone https://github.com/fiel-afb/Sparkle-Cuis.git Sparkle-Cuis
```

(branch `cuis` is the default branch of this repository; the upstream README is on branch `development`)

Start a Cuis image and execute, in a Workspace, in this order (the first line is the `cull:` provider of your choice;
the last is optional and loads the tests):

```smalltalk
Feature require: 'SqueakCompatibility'.
Feature require: 'Sparkle-Tools-Cuis'.
Feature require: 'Sparkle-Headless'.
Feature require: 'Sparkle-Tools-Cuis-Test'.
```

The `requires` lines of the packages pull in the rest:

```
Sparkle-Tools-Common         requires Announcements
Sparkle-Tools-Cuis           requires Sparkle-Tools-Common
Sparkle-Services-Common      requires RSR-Cuis, RSR-Core
Sparkle-Services-CuisClient  requires Sparkle-Services-Common
Sparkle-Headless             requires Sparkle-Services-CuisClient, GemStoneFFI
Sparkle-Tools-Common-Test    requires Sparkle-Tools-Common, Sparkle-TestBase-Cuis
Sparkle-Tools-Cuis-Test      requires Sparkle-Tools-Common-Test
```

Load Sparkle-Tools-Cuis before Sparkle-Services-Common: the server classes of Services-Common name the tools, and
nothing pulls the tools in. Save the image.

### Regenerating the packages

The `.pck.st` files in `cuis/pkg/` are generated from the Tonel sources in `src/` of this branch with Tonel-Pck
(https://github.com/fiel-afb/Tonel-Pck); do not edit them. `cuis/tonel-pck.json` says which Tonel package becomes
which Cuis package, with its requires and description, and which packages are left out. In an image with
Tonel-Pck loaded (its README lists its prerequisites):

```smalltalk
Feature require: 'Tonel-Pck'.
TonelPck convert: '/path/to/Sparkle-Cuis' config: '/path/to/Sparkle-Cuis/cuis/tonel-pck.json' into: '/path/to/Sparkle-Cuis/cuis/pkg'.
```

or headless: `/path/to/Tonel-Pck/tools/convert.sh /path/to/Sparkle-Cuis/cuis/tonel-pck.json /path/to/Sparkle-Cuis /path/to/Sparkle-Cuis/cuis/pkg`.
This branch starts from upstream branch `development` at commit `e74e475`; `git diff development..cuis -- src/` is
every change of the port, and the commits under `cuis/` are the distribution.

## Running

Two connection profiles, both upstream's:

- **Direct** (`SpkDirectConnectionProfile`): the client connects over TCP to a listener in the stone (upstream's
  `src-gs/runServerLoop.topaz`, port 29299).
- **GCI** (`SpkGCIConnectionProfile`): no listener; the profile logs in through the GCI, the gem opens an RSR acceptor
  on an ephemeral port and answers port and token, and the client connects to it.

```smalltalk
| profile |
profile := SpkDirectConnectionProfile new.
profile name: 'example'; host: '<stone host>'; port: '29299'.
profile connect.
profile taskspace newEvaluator.    "answered by an SpkNewExplorerAndPaneAnnouncement"
```

Results arrive as announcements in the RSR process. `cuis/doc/running-headless.md` describes the session step by step, the
GCI mode, and `cuis/tools/run.sh` with `cuis/tools/headless-session.st`, which run it from the command line.

## Documentation

- `cuis/doc/differences.md` — what the port changed in Sparkle, and why; what Tonel-Pck does; the defects of Sparkle found
  while porting; dependencies and load order
- `cuis/doc/running-headless.md` — the session, Direct and GCI modes, what was observed against GemStone/S 3.7.6, the
  scripts in `cuis/tools/`
- Defects and behaviours of Cuis 7.8 found while porting (including one met here: a missing superclass silently
  becomes `ProtoObject`) are in RSR-Cuis, `cuis/doc/cuis-notes.md`.

## License

MIT (see `LICENSE`). Sparkle is Copyright (c) 2017-2025 GemTalk Systems, under the MIT license; the port is
Copyright (c) 2026 Andros. GemStone/S is a product of GemTalk Systems.

## Maintenance

The Cuis port is a patch series on top of upstream. Each series is an immutable branch named after the upstream commit it sits on (`cuis-e74e475` today); `cuis` is a moving pointer to the current series.
When upstream moves, a new series is created by rebasing the current one onto the new base (never by merging), the `git range-diff` between the two series is saved under `cuis/doc/`, `cuis/pkg` is regenerated with Tonel-Pck, the tests run, and only then `cuis` moves.
`cuis/patches/` is the same series as files (`git format-patch`, commits touching `src/` only): read them there if you prefer patches to branches; `git diff <base>..cuis -- src/` shows the whole change at once.
The script that does this lives with the house tooling (`sync-upstream.sh`); it refuses to rewrite a named series.
