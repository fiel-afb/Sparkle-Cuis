# Running headless

How the Cuis client opens a Sparkle session against a GemStone/S stone without a UI, the two connection modes, the
scripts in `cuis/tools/`, and what was observed against a GemStone/S 64 Bit 3.7.6 stone.

## The session

Everything goes through upstream's classes and asynchronous announcements:

1. A connection profile (`SpkDirectConnectionProfile` or `SpkGCIConnectionProfile`) is sent `connect`.
2. The profile makes an `SpkTaskspace` (headless), which registers `SpkTaskspaceRegistryServiceClient` and asks for a
   new taskspace.
3. `taskspace newEvaluator` answers, by `SpkNewExplorerAndPaneAnnouncement`, an explorer service and an inspector
   pane on nil with one evaluator.
4. `evaluator newSourceCode: '3 + 4'; acceptFor: aRequestId` answers, by `SpkPaneServiceAnnouncement` on the pane,
   the service of the result.
5. `profile disconnect`.

Subscribe with `when:send:to:`. Subscribers are held weakly (as every `when:send:to:` in Cuis): keep a reference to
them. Announcements arrive in the RSR process; a subscriber must not block.

## Direct mode

`SpkDirectConnectionProfile`: the client connects (`RsrInitiateConnection host:port:`) to a listener in the stone,
upstream's `src-gs/runServerLoop.topaz` (`RsrAcceptConnection port: 29299`, one client at a time). A TCP probe that
does not perform the RSR handshake makes `waitForConnection` in that loop fail with `RsrSocketClosed` and ends the
topaz session; do not probe the port.

## GCI mode

`SpkGCIConnectionProfile`: no listener. The profile logs in through the GCI (CuisGemStoneFFI):
`GciInterface libraryDirectory:` -> `GsSession newForGsVersion:threadSafe:stone:host:netldi:` ->
`loginWithGsUser:password:` -> `setupRSRConnection`. The gem creates an `RsrGciAcceptConnection` on an ephemeral port,
keeps it in `SessionTemps`, and answers 18 bytes (big-endian port + 16-byte token) through a short blocking
`executeStringAndFetchResultByteArray:maxResultSize:`. Then `executeStringNb:` leaves the gem waiting in
`waitForConnection` / `waitUntilClose`, and the client connects with `RsrGciInitiateConnection host:port:token:`.

GCI calls and the Cuis scheduler (CuisGemStoneFFI, `libgcits` 3.7.6, Windows):

- `executeStringNb: '(Delay forSeconds: 3) wait. 7'` returns in 0 ms; a Cuis process ticking every 50 ms kept running
  (16 ticks in the first second, longest gap 80 ms), and `blockAndFetchNbResultWithMaxSize:` waited in `Delay`s and
  answered 7 after about 3.06 s.
- A blocking `executeString:` of 2 s freezes the whole VM: 0 ticks during the call.
- So the only long call, the gem waiting for the whole session, must be the non-blocking one, as upstream wrote it;
  the blocking calls (login, the 18 bytes) are short, and no GCI call is made while the RSR session lives.

Both modes need Sparkle installed in the stone (upstream's `src-gs/bootstrapSparkle.gs` on a standard stone).

## Observed against GemStone/S 3.7.6

Stone with Sparkle `development` installed by upstream's bootstrap, whose RSR speaks protocol V1 only; RSR-Cuis offers
`#(2 1)` and negotiated V1. Two runs per mode, the output of `cuis/tools/headless-session.st` as recorded (the script then
used the request id `#prova`, now `#demo`; host names replaced by `<stone>` / `<host>`):

Direct:

```
H0 profile Direct - <stone> @29299
H1 connected: a RsrConnection isOpen=true wireProtocol=1 taskspace=SpkTaskspace
H2 explorer=SpkExplorerServiceClient pane=SpkInspectorServiceClient oop=20 selfDescription='nil' evaluators=1
H3 '3 + 4' -> requestId=#prova service=SpkInspectorServiceClient selfDescription='7' class='a SmallInteger'
H4 disconnected: isOpen=false isConnected=false ms=175     (second run: ms=172)
```

GCI:

```
H0 profile GCI - <host> 3.7.6  on   @ gs64stone50377
H0 GemStone login: session valid=true gem waiting in a non-blocking call=true
H1 connected: a RsrConnection isOpen=true wireProtocol=1 taskspace=SpkTaskspace spec=RsrGciInitiateConnection ephemeralPort=39299 token=16 bytes connect ms=234
H2 explorer=SpkExplorerServiceClient pane=SpkInspectorServiceClient oop=20 selfDescription='nil' evaluators=1
H3 '3 + 4' -> requestId=#prova service=SpkInspectorServiceClient selfDescription='7' class='a SmallInteger'
H4 disconnected: isOpen=false isConnected=false GemStone session valid=false disconnect ms=16 ms=422
```

Second GCI run: ephemeral port 36035, connect 220 ms, total 390 ms, the rest the same. On the stone side, per direct
run: `Accepted connection`, `Connection closed!`, `Starting to listen`.

A later GCI session (31.8 s, then 1.2 s on a second run) went further, from the unified image with all packages:

- Inspector: a `Dictionary` created in the stone → `SpkInspectorServiceClient` (`selfDescription`, class), one view
  `SpkInspectorRawViewServiceClient` named `Raw` with 26 `SpkInspectorFieldServiceClient` fields (count, tableSize,
  indexed slots); `inspectFieldIn:forRequest:` on a field answered a new inspector on the `Association`, 52 ms.
  The `SpkPaneServiceAnnouncement` of that navigation is announced by the field's `parentService` — the view service —
  not by the inspector or the pane; subscribe there.
- Process list: `taskspace newProcessListExplorer` → `SpkProcessListServiceClient` with 4 `SpkProcessServiceClient`
  (Ephemeron Mourning Process 31, Connection Reading 30, Connection Writing 30, one unnamed 15; name, priority, status,
  isVital, oop, stack), 455 ms.
- Debugger: `acceptFor:` of `1 / 0` → `SpkDebuggerServiceClient` in 101 ms, exception `ZeroDivide ... attempt to
  divide 1 by zero`, process `Evaluation`, 3 frames (`SmallInteger (Number) >> _errorDivideByZero`, `SmallInteger >> /`,
  `Executed Code`); `debugFor:` of `nil foo` → `Stopped by Breakpoint`, 1 frame; `terminate` →
  `SpkActionCompleteAnnouncement` in 51–103 ms, and the evaluator still answers (`6 * 7` → `42`).
- Disconnect: `isOpen false`, `GsSession sessionIsValid false`, 23 ms.

Not exercised: `stepInto`/`stepOver`/`restart` on frames, `proceed`, views other than `Raw`, `debugInNewExplorer` of a
process.

## Scripts

`cuis/tools/run.sh <script.st> [timeout]` runs a script headless on a copy of a Cuis image, after `cuis/tools/harness.st`, which
loads the packages in the order of `cuis/doc/differences.md`. Its header lists the environment variables: `SPK_VM`,
`SPK_IMAGE` (a scratch copy; the image directory's parent must hold Cuis's `Packages/`), `SPK_RSR_PKG` (the `cuis/pkg/` of
RSR-Cuis), the directories of Announcements and of CuisGemStoneFFI, `SPK_CULL_PKG` (the `.pck.st` file of the
`cull:` provider, any package that has it; unset, the harness loads Cuis's own `SqueakCompatibility` with
`Feature require:`), and `SPK_OUT` (the output goes to `run.txt` there).

- `cuis/tools/baseline.st` — load; list `Undeclared`, methods that did not compile, and selectors without implementor.
  Expected: `Undeclared` empty, 0 not compiled, 127 classes, 32 selectors (see `cuis/doc/differences.md`).
- `cuis/tools/tests.st` — load and run the tests that need no stone: Sparkle-Tools-Common-Test (`SpkSmallStackTest` 6,
  `SpkUndoManagerTest` 8) and Sparkle-Tools-Cuis-Test (`SpkEvaluatorToolTest` 5, `SpkInspectorToolTest` 4).
  Expected: 23/23.
- `cuis/tools/headless-session.st` — the session above. Direct (default): `SPK_HOST`, `SPK_PORT` (default
  127.0.0.1:29299). `SPK_MODE=gci`: `SPK_HOST` (the NetLDI host), `SPK_NETLDI`, `SPK_STONE` (default gs64stone),
  `SPK_USER` (default DataCurator), `SPK_VERSION` (default 3.7.6), `SPK_LIBDIR` (the GemStone client libraries,
  `<dir>/<version>/64bit/`), and the password in `SPK_PASSWORD_FILE`, or in `SPK_PASSWORD` (`run.sh` writes it to a
  private file for the run and deletes it). The expression is `3 + 4` unless the global `SpkExpr` is set. Without a
  stone it stops at H1 with `RsrConnectFailed`.
