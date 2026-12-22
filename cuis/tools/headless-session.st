"headless-session.st -- opens a Sparkle session from headless Cuis the way Sparkle does it, against a GemStone stone.
 Two modes (global #SpkMode, run.sh: SPK_MODE), the two connection profiles of the author:

 direct (default) -- SpkDirectConnectionProfile: the stone runs the author's server loop (src-gs/runServerLoop.topaz:
   RsrAcceptConnection port: 29299, one client at a time). Host and port come from #SpkHost / #SpkPort
   (run.sh: SPK_HOST, SPK_PORT; default 127.0.0.1 29299).
 gci -- SpkGCIConnectionProfile: no listener in the stone. The profile logs in through the GCI (GemStoneFFI), the gem
   opens an RsrGciAcceptConnection on an ephemeral port and answers port + token, then waits for the connection in a
   non-blocking GCI call; the client connects with RsrGciInitiateConnection host:port:token:. Globals (run.sh):
   #SpkHost (the NetLDI host), #SpkStone #SpkNetldi #SpkUser #SpkLibDir #SpkVersion, and #SpkPasswordFile (the password
   is read from that file, never logged).
 The expression comes from #SpkExpr if present (default '3 + 4'). Output: SpkOut/run.txt.

 Steps, all through the author's classes and asynchronous announcements (no synchronous facade):
   H0 the profile (gci: GemStone login of SpkGCIConnectionProfile>>connect)
   H1 profile connect (direct: RsrInitiateConnection host:port: connect; gci: setupRSRConnection, port + token, then
      RsrGciInitiateConnection connect); the profile makes an SpkTaskspace (headless), which registers
      SpkTaskspaceRegistryServiceClient and asks newTaskspace
   H2 taskspace newEvaluator -> SpkNewExplorerAndPaneAnnouncement (explorer service + inspector-on-nil pane with one evaluator)
   H3 evaluator newSourceCode: expr; acceptFor: #demo -> SpkPaneServiceAnnouncement on the pane, carrying the result service
   H4 profile disconnect (gci: and the GemStone logout)"
(Smalltalk at: #SLoadAll) value.
(Smalltalk at: #SLog) value: 'Undeclared after load: ', Undeclared keys asSortedCollection asArray printString.
!
| L host port expr profile taskspace connection explorerAnns resultAnns wait ann pane evaluator result t0 gci session t1 |
L := Smalltalk at: #SLog.
host := Smalltalk at: #SpkHost ifAbsent: [ '127.0.0.1' ].
port := Smalltalk at: #SpkPort ifAbsent: [ 29299 ].
expr := Smalltalk at: #SpkExpr ifAbsent: [ '3 + 4' ].
"Subscribers are held weakly (Cuis when:send:to:): keep the collections in globals."
explorerAnns := Smalltalk at: #SpkSessionExplorers put: OrderedCollection new.
resultAnns := Smalltalk at: #SpkSessionResults put: OrderedCollection new.
wait := [ :coll :secs | | deadline | deadline := Time millisecondClockValue + (secs * 1000).
	[ coll isEmpty and: [ Time millisecondClockValue < deadline ] ] whileTrue: [ (Delay forMilliseconds: 50) wait ].
	coll isEmpty ifFalse: [ coll first ] ifTrue: [ nil ] ].
gci := (Smalltalk at: #SpkMode ifAbsent: [ 'direct' ]) = 'gci'.
t0 := Time millisecondClockValue.
[
	gci
		ifTrue: [
			profile := SpkGCIConnectionProfile new.
			profile name: 'headless-session'; host: host;
				stone: (Smalltalk at: #SpkStone); netldi: (Smalltalk at: #SpkNetldi); user: (Smalltalk at: #SpkUser);
				version: (Smalltalk at: #SpkVersion); path: (Smalltalk at: #SpkLibDir);
				password: (Smalltalk at: #SpkPasswordFile) asFileEntry fileContents ]
		ifFalse: [
			profile := SpkDirectConnectionProfile new.
			profile name: 'headless-session'; host: host; port: port printString ].
	L value: 'H0 profile ', profile displayString.
	[ profile connect ] on: Error do: [ :e |
		session := gci ifTrue: [ profile instVarNamed: 'session' ].
		L value: 'H1 connect FAILED: ', e class name, ' ', e messageText asString,
			(gci ifTrue: [ ' | GemStone session ', (session notNil and: [ GsSession sessionIsValid: session ]) printString ] ifFalse: [ '' ]).
		^ nil ].
	t1 := Time millisecondClockValue.
	taskspace := profile taskspace.
	connection := profile connection.
	gci ifTrue: [
		session := profile instVarNamed: 'session'.
		profile password: String new.
		L value: 'H0 GemStone login: session valid=', (GsSession sessionIsValid: session) printString,
			' gem waiting in a non-blocking call=', session isInCall printString ].
	L value: 'H1 connected: ', connection printString, ' isOpen=', connection isOpen printString,
		' wireProtocol=', ([ connection channel wireProtocol version printString ] on: Error do: [ :e | '?' ]),
		' taskspace=', taskspace class name,
		(gci ifTrue: [ ' spec=', connection specification class name, ' ephemeralPort=', connection specification port printString,
			' token=', connection specification token bytes size printString, ' bytes' ] ifFalse: [ '' ]),
		' connect ms=', (t1 - t0) printString.
	taskspace when: SpkNewExplorerAndPaneAnnouncement send: #add: to: explorerAnns.
	taskspace newEvaluator.
	ann := wait value: explorerAnns value: 30.
	ann ifNil: [ L value: 'H2 TIMEOUT: no SpkNewExplorerAndPaneAnnouncement in 30 s' ] ifNotNil: [
		pane := ann pane.
		L value: 'H2 explorer=', ann explorer class name, ' pane=', pane class name, ' oop=', pane oop printString,
			' selfDescription=', pane selfDescription printString, ' evaluators=', pane evaluators size printString.
		evaluator := pane evaluators first.
		pane when: SpkPaneServiceAnnouncement send: #add: to: resultAnns.
		evaluator newSourceCode: expr.
		evaluator acceptFor: #demo.
		ann := wait value: resultAnns value: 30.
		ann ifNil: [ L value: 'H3 TIMEOUT: no SpkPaneServiceAnnouncement in 30 s' ] ifNotNil: [
			result := ann service.
			L value: 'H3 ', expr printString, ' -> requestId=', ann requestId printString, ' service=', result class name,
				((result respondsTo: #selfDescription) ifTrue: [ ' selfDescription=', result selfDescription printString,
					' class=', result classMembershipDescription printString ] ifFalse: [ '' ]) ] ].
	t1 := Time millisecondClockValue.
	profile disconnect.
	L value: 'H4 disconnected: isOpen=', connection isOpen printString, ' isConnected=', profile isConnected printString,
		(gci ifTrue: [ ' GemStone session valid=', (GsSession sessionIsValid: session) printString ] ifFalse: [ '' ]),
		' disconnect ms=', (Time millisecondClockValue - t1) printString,
		' ms=', (Time millisecondClockValue - t0) printString
] on: Error do: [ :e | L value: 'SESSION ERROR ', e class name, ' ', e messageText asString ].
!
