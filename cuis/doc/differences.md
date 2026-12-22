# Differences from Sparkle

What the Cuis port changed in GemTalk's Sparkle (branch `development`, commit `e74e475`), and why. Every change
is a commit on branch `cuis` of this fork of Sparkle (https://github.com/fiel-afb/Sparkle-Cuis), with the reason in the
message; the branch starts from `e74e475` and ends at `784b2c4`, and `git diff development..cuis` shows every
change. Each replaced method also carries a one-line comment naming what Cuis lacks (`"Cuis has no Stream>><<"`).

## What is converted, and what is not

The first commit of the branch (418c719) adds the Cuis packages as Tonel, copied from the Pharo client packages:
Sparkle-TestBase-Cuis, Sparkle-Tools-Cuis, Sparkle-Tools-Cuis-Test, Sparkle-Services-CuisClient and
Sparkle-Headless. Tonel-Pck writes one `.pck.st` per package; `cuis/tonel-pck.json` plays the role of upstream's
`BaselineOfSparkle` (Cuis has no Metacello): the `requires` are upstream's, with RemoteServiceReplication = the
RSR-Cuis packages.

```
Package                       Upstream source                  Requires                              Classes
Sparkle-Tools-Common          Sparkle-Tools-Common             Announcements                              30
Sparkle-TestBase-Cuis         Sparkle-TestBase-Pharo           -                                           1
Sparkle-Tools-Cuis            Sparkle-Tools-Pharo              Sparkle-Tools-Common                        7
Sparkle-Tools-Common-Test     Sparkle-Tools-Common-Test        Sparkle-Tools-Common, -TestBase-Cuis        8
Sparkle-Tools-Cuis-Test       Sparkle-Tools-Pharo-Test         Sparkle-Tools-Common-Test                   2
Sparkle-Services-Common       Sparkle-Services-Common          RSR-Cuis, RSR-Core                         42
Sparkle-Services-CuisClient   Sparkle-Services-PharoClient     Sparkle-Services-Common                    27
Sparkle-Headless              Sparkle-Presenters (9 classes)   Sparkle-Services-CuisClient, GemStoneFFI   10
                              + SpkTaskspace (Sparkle-Application)
```

127 classes. Sparkle-Tools-Cuis has upstream's 6 classes of Sparkle-Tools-Pharo less the manifest, plus the
placeholder `SpkAtException`; Sparkle-Services-CuisClient has 28 less the manifest. Sparkle-Headless takes from
Sparkle-Presenters only the connection classes (`SpkConnectionProfile`, `SpkDirectConnectionProfile`,
`SpkGCIConnectionProfile` and the six `SpkConnectionProfile*Announcement`s).

Not converted: Sparkle-Presenters (the rest), Sparkle-Spextensions, Sparkle-Application (except `SpkTaskspace`),
Sparkle-Services-PharoServer, the UI tests, and the GemStone server packages.

**No commit touches Sparkle-Tools-Common or Sparkle-Services-Common**: their method sources are upstream's. As
upstream does, the platform differences live in the platform package (Sparkle-Tools-Cuis) and in the client
packages. The one change in a common package is in a test fixture (Sparkle-Tools-Common-Test, below).

After 418c719, 15 commits, each one change named in its subject line.

## What Tonel-Pck does (not commits)

- **Traits** (Cuis has none). A class with `#traits : 'A + B'` gets, for each trait in order, the trait's
  instance variables appended to its own and the trait's methods copied in, with upstream's category marked with
  the trait of origin (`'accessing (SpkTModel)'`), as upstream marks origin by category (`*Sparkle-Tools-GemStone`).
  A method defined by the class wins over the trait's. Two traits defining the same selector, or a trait with
  class-side methods, are refused (Sparkle has neither). A change to a trait (`SpkTModel>>notYetImplemented:`,
  a0f463d) is made in the trait, so it reaches every user when the trait is copied. Upstream did the same by hand once: 5e05f0c
  («Give SpkTool its own announcer, rather than use the trait, since it will need to be ported to GemStone»).
- `#superclass : 'nil'` becomes `ProtoObject subclass:` followed by `X superclass: nil`, as Cuis's
  `UndefinedObject>>subclass:...` asks («create the class and then set the superclass using #superclass:»).
- `#type : 'variable'` becomes `variableSubclass:`. `PackageManifest` subclasses (Pharo tool metadata) are not
  converted.
- Categories are those of the Tonel sources; in the Cuis packages of the branch they already carry the Cuis
  package name (`Sparkle-Services-PharoClient-Services` became `Sparkle-Services-CuisClient-Services` in 418c719).

## Forced by Cuis

- **`Stream>><<`** does not exist in Cuis. `printOn:` of `SpkDebuggerFrameDescriptionServiceClient` and
  `SpkPaneServiceAnnouncement` (ff1bdfa), and `SpkInspectorToolTest>>objectWithInfinitePrintOn`, use
  `nextPutAll:`; every argument is a literal String (a91dd6c).
- **`String>>putOn:`** is not in the base Cuis image. The two `displayString` methods of the connection profiles
  write `stream nextPutAll: displayString` (a369074, 8b0da49). Network-Kernel, which RSR-Cuis loads, adds a
  `String>>putOn:` that does `nextPutAll:`, so with the full load upstream's methods would work too.
- **`String>>asInteger`** does not exist in Cuis: `SpkDirectConnectionProfile>>connect` sends `port asNumber`
  (the port is a String, `defaultPort ^'29299'`; 093b734).
- **`isNotNil`** is `notNil` in Cuis (`SpkConnectionProfile>>isConnected`, 49a8116).
- **`ByteArray>>unsignedShortAt:bigEndian:`** is `uint16At:bigEndian:` in Cuis
  (`SpkGCIConnectionProfile>>setupRSRConnection`, afb374e; the string the gem executes is unchanged).
- **`OrderedCollection new:`** is refused by Cuis («Better call #new instead»). `SpkSmallStack>>initializeForLimit:`
  is overridden by an extension in Sparkle-Tools-Cuis that sends `new`; the Tools-Common method stays upstream's.
  The limit is enforced by `enforceLimit`, not by the capacity (2fcd849). `IdentityDictionary new:` /
  `IdentitySet new:` in `SpkInspectorSetViewServiceServer` are not changed: server code, run only in the stone.
- **`BlockClosure>>cull:`** is not in the Cuis 7.8 kernel. `SpkTestClassWithDynamicPrintOn>>printOn:`
  (Sparkle-Tools-Common-Test) sends `value:`: every block upstream passes to `printOnAction:` takes one argument,
  so `value:` behaves the same in all three dialects (c11b9c3). RSR itself still needs `cull:` (see the README).
- **The compiler API.** `SpkEvaluatorTool>>compileNewSourceCodeInContext:` is already a platform extension upstream
  (Sparkle-Tools-Pharo and Sparkle-Tools-GemStone each define it, dcb9c97). Cuis has no `Behavior>>compiler` nor
  `source:`/`noPattern:`/`compileDoit`; the Cuis version uses `compileNoPattern:in:context:notifying:ifFail:` +
  `generate` + `methodNode:`, the sequence of `Compiler>>evaluate:in:to:notifying:ifFail:logged:profiled:`. It keeps
  the contract of both upstream versions: answer a method or signal `compilationExceptionClass`
  (`SyntaxErrorNotification` here), never nil (7ee1a4a; covered by `SpkEvaluatorToolTest>>testCompilationError`).
- **`LimitedWriteStream`** in Cuis has the instance variables `limit` and `limitBlock` but only
  `setLimit:limitBlock:`. `SpkLimitedWriteStream` (upstream's Pharo version, an empty subclass of
  `LimitedWriteStream`) gets `limit:` and `limitBlock:` (2b9f586). Upstream's GemStone version, a full class on
  `WriteStreamPortable`, was not used.
- **Instance sizes.** In `SpkInspectorToolTest>>testFieldToolsSize`, `UndefinedObject class` has 9 named instance
  variables in Cuis 7.8 (11 in Pharo) and `ZeroDivide` 9 (7 in Pharo). The other six values are unchanged (784b2c4).
- **Announcements.** Cuis has no `Announcer`/`Announcement`; Sparkle-Tools-Common requires the `Announcements` package,
  which provides them on Cuis's event engine. Upstream's `makeWeak` (14898a2, db40648) is a no-op there: every
  `when:send:to:` in Cuis already holds its subscriber weakly.

## Headless (Sparkle-Headless)

- **`SpkTaskspace`** is upstream's class (Sparkle-Application) without Spec: superclass `SpkApplication` -> `Object`,
  with `SpkTModel` flattened. The 7 UI methods are removed (`class>>applicationName`, `openWindowForService:`,
  `openExplorerForService:withPaneForService:`, `openEmptyExplorer`, `presenterClassesForServiceTypes`,
  `initializePresenterClassesForServiceTypes`, `handleRespondedService:`). The three `receive*` methods lose
  `self defer:`: `receiveNewTaskspaceAnnouncement:` calls directly; where upstream opens a window,
  `receiveNewExplorerAndPaneAnnouncement:` and `receiveTaskspaceResponse:` announce the same announcement to the
  taskspace's subscribers. The rest is converted unchanged (login and taskspace state machine, deferred first
  evaluator, transactions). The class comment is replaced; the name is kept (83c7452).
- **Announcements arrive in the RSR process** that fulfilled the promise, as the comment of
  `SpkPaneServiceAnnouncement` says («I will be announced from an RSR internal thread»). Upstream's presenters defer
  to the UI thread; headless there is none, so subscribers run in that process and must not block.
- **`SpkTModel>>notYetImplemented:`** sends `SpkPresenter notYetImplemented:` (UI, `inform:`), which made the
  client service package depend on the UI package. It signals `NotYetImplemented` with upstream's text instead
  (a0f463d).

## Defects of Sparkle found while porting

Fixed in the port:

- **`ProfileAnnouncer` is nil until something sends `profileAnnouncer`.** `addProfile:`, `profileChanged:`,
  `removeProfiles:` (class side) and `disconnect`, `initializeTaskspaceForConnection:` send `announce:` to the class
  variable directly; only the lazy accessor creates it. In Pharo the profile list opens first and calls the accessor;
  without a UI, `connect` fails with `nil announce:`. All five sites go through the accessor (763de7d).

Left as upstream wrote them:

- `SpkExplorerServiceClient>>singlePaneService` sends `paneServices`, which `SpkExplorerService` has not had since
  bf3be69. Nothing sends `singlePaneService`.
- `SpkDebuggerFrameDescriptionServiceClient>>printOn:` prints `'DebuggerFrameService '`, the name before the rename of
  4dffb38 («Finish rename, frame -> frameDescription»). Cosmetic.
- `SpkGCIConnectionProfile>>displayString` writes `' on '` with nothing after it, and stone and NetLDI with no
  separator: `GCI - <host> 3.7.6  on   @ gs64stone50377`. Cosmetic.
- `SpkGCIConnectionProfile>>disconnect` closes RSR and logs out while the gem is still in the non-blocking call
  (`waitUntilClose`). With the 3.7.6 `libgcits` the logout succeeds and prints `nbExecInProg 0x1` on stderr.
- `SpkProcessManager>>explain:` (Tools-Common) references `SpkAtException`, defined only in Sparkle-Tools-GemStone;
  in Pharo it is undefined. Sparkle-Tools-Cuis has a placeholder (24542e0), after upstream's placeholders in Sparkle-Tools-Pharo
  («On Pharo, just a placeholder so we can reference it in the common dictionary», 0012752) and facc7de
  («Eliminates undefined class reference in Pharo»).
- `SpkConnectionProfile class>>addProfile:` sends `inform:` (UI) on a duplicate profile name, and already answers false.
- `SpkDirectConnectionProfile>>connect`: the port is a String (`defaultPort ^'29299'`), from the launcher form of
  6f4bb18. The `inMemory` branch is live: it is upstream's test path without a stone (Sparkle-Services-PharoServer
  with the `*ServiceServer` classes of Services-Common); there is no Cuis server package for it.
- `SpkProcessManager>>terminateProcess` keeps upstream's `flag:` about `_terminationStarted` («definitely not right…
  may not be thread safe»). GemStone only.

## Selectors with no implementor in Cuis

After loading, 32 selectors sent by Sparkle methods have no implementor in the image (lexical scan,
`cuis/tools/baseline.st`): `paneServices` (above) and GemStone-only selectors of server code that also have none in Pharo
(`_addJoiner:`, `_isTerminated`, `_removeJoiner:`, `_setBreakAtIp:operation:frame:process:breakpointLevel:`,
`_terminationStarted`, `asOop`, `breakpointLevel:`, `currentExplanation:`, `currentSourceInterval`,
`debugActionBlock:`, `evaluationPriority`, `logError:`, `nonGlueFrames`, `processToolsDo:`, `registerManager:forProcess:`,
`replacementTool`, `size:`, `stackDepth`, `trimStackToLevel:`, `whyDebugged` and the `*Announcing:` selectors).

## Dependencies and load order

```
Network-Kernel, a cull: provider, Announcements, RSR-Base, RSR-Cuis, RSR-Core,
[GemStoneFFI], Sparkle-Tools-Common, Sparkle-TestBase-Cuis, Sparkle-Tools-Cuis,
Sparkle-Tools-Common-Test, Sparkle-Tools-Cuis-Test, Sparkle-Services-Common,
Sparkle-Services-CuisClient, Sparkle-Headless
```

Sparkle-Tools-Common leaves `SpkAtException`, `SpkDebuggerTool`, `SpkLimitedWriteStream` and `SpkReflection`
undeclared until Sparkle-Tools-Cuis loads (upstream's order: common before platform), as RSR-Cuis leaves `RsrService`
until RSR-Core. After the full load `Undeclared` is empty. Sparkle-Headless requires GemStoneFFI (CuisGemStoneFFI, the
port of PharoGemStoneFFI, which `BaselineOfSparkle` requires) for `SpkGCIConnectionProfile`. No method is added to or
replaced in a Cuis kernel class.
