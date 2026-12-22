"Sparkle-Cuis harness, filed in by run.sh before the script. Globals set by run.sh: SpkOut SpkPkg SpkRsrPkg SpkAnnPkg SpkCullPkg SpkFfiPkg SpkHost SpkPort
 (and SpkMode SpkStone SpkNetldi SpkUser SpkLibDir SpkVersion SpkPasswordFile for the GCI mode of headless-session.st).
 Output goes to SpkOut/run.txt (stdout does not reach the console headless on Windows).
 Feature require: swallows compile errors, so SLoadFile logs Undeclared after each package and SCheck compares
 the methods each file defines with those in the image."
Utilities setAuthorName: 'sparkle-cuis' initials: 'spk'.
Smalltalk at: #SLog put: [ :txt | ((Smalltalk at: #SpkOut), '/run.txt') asFileEntry appendStreamDo: [ :s | s nextPutAll: txt asString; nextPut: Character lf ] ].
Smalltalk at: #SLoadFile put: [ :file |
	Feature require: file.
	(Smalltalk at: #SLog) value: (file copyAfterLast: $/), ' loaded | Undeclared=', Undeclared keys asSortedCollection asArray printString ].
Smalltalk at: #SLoad put: [ :name | (Smalltalk at: #SLoadFile) value: (Smalltalk at: #SpkPkg), '/', name, '.pck.st' ].
"Load order = tonel-pck.json (the author's BaselineOfSparkle)."
Smalltalk at: #SparklePackages put: #('Sparkle-Tools-Common' 'Sparkle-TestBase-Cuis' 'Sparkle-Tools-Cuis' 'Sparkle-Tools-Common-Test' 'Sparkle-Tools-Cuis-Test' 'Sparkle-Services-Common' 'Sparkle-Services-CuisClient' 'Sparkle-Headless').
Smalltalk at: #SLoadAll put: [
	Feature require: 'Network-Kernel'.
	"GemStoneFFI (CuisGemStoneFFI) before Sparkle-Headless, which requires it (SpkGCIConnectionProfile); it requires FFI and Network-Kernel."
	(Smalltalk at: #SLoadFile) value: (Smalltalk at: #SpkFfiPkg), '/GemStoneFFI.pck.st'.
	(Smalltalk at: #SLoadFile) value: (Smalltalk at: #SpkAnnPkg), '/Announcements.pck.st'.
	"The cull: provider: the file given in SpkCullPkg, or Cuis's own SqueakCompatibility."
	(Smalltalk at: #SpkCullPkg) isEmpty
		ifTrue: [ Feature require: 'SqueakCompatibility'. (Smalltalk at: #SLog) value: 'SqueakCompatibility loaded | Undeclared=', Undeclared keys asSortedCollection asArray printString ]
		ifFalse: [ (Smalltalk at: #SLoadFile) value: (Smalltalk at: #SpkCullPkg) ].
	#('RSR-Base' 'RSR-Cuis' 'RSR-Core') do: [ :n | (Smalltalk at: #SLoadFile) value: (Smalltalk at: #SpkRsrPkg), '/', n, '.pck.st' ].
	(Smalltalk at: #SparklePackages) do: [ :n | (Smalltalk at: #SLoad) value: n ] ].
"SCheck: every 'Class methodsFor:' chunk of the Sparkle files must have produced a method (compile errors are silent)."
Smalltalk at: #SCheck put: [ | lost |
	lost := 0.
	(Smalltalk at: #SparklePackages) do: [ :n | | lines |
		lines := (((Smalltalk at: #SpkPkg), '/', n, '.pck.st') asFileEntry fileContents) lines.
		lines withIndexDo: [ :l :i | ((l notEmpty and: [ l first = (Character value: 33) ]) and: [ (l includesSubString: ' methodsFor: ') and: [ i < lines size ] ]) ifTrue: [ | header cls sel src |
			header := l copyFrom: 2 to: (l findString: ' methodsFor: ') - 1.
			cls := Smalltalk at: (header copyUpTo: $ ) asSymbol ifAbsent: [ nil ].
			(cls notNil and: [ header endsWith: ' class' ]) ifTrue: [ cls := cls class ].
			src := lines at: i + 1.
			sel := [ (Smalltalk at: #Parser) new parseSelector: (String streamContents: [ :s | (i + 1 to: (i + 6 min: lines size)) detect: [ :k | (lines at: k) isEmpty or: [ s nextPutAll: (lines at: k); newLine. false ] ] ifNone: [ nil ] ]) ] on: Error do: [ :e | nil ].
			(cls isNil or: [ sel isNil or: [ (cls includesSelector: sel) not ] ]) ifTrue: [
				lost := lost + 1. (Smalltalk at: #SLog) value: '  NOT COMPILED ', header, '>>', src ] ] ] ].
	(Smalltalk at: #SLog) value: 'SCheck: methods not compiled = ', lost printString ].
"Sparkle classes in the image (by category)."
Smalltalk at: #SClasses put: [ | cs | cs := OrderedCollection new.
	SystemOrganization categories do: [ :cat | (cat beginsWith: 'Sparkle-') ifTrue: [ cs addAll: ((SystemOrganization listAtCategoryNamed: cat) collect: [ :n | Smalltalk at: n ]) ] ].
	cs ].
"STest cls sel secs: one test in its own process, watchdog above it; answers the TestResult (nil on timeout). Never wrap #run in on: Error (TestResult catches UnhandledError)."
Smalltalk at: #STest put: [ :cls :sel :secs | | finished main proc res done |
	finished := Semaphore new. main := Semaphore new. done := false.
	proc := [ res := (cls selector: sel) run. done := true. finished signal ] newProcess.
	proc priority: Processor userSchedulingPriority; name: 'spk-', sel; resume.
	[ finished waitTimeoutMSecs: secs * 1000.
	  done ifFalse: [ (Smalltalk at: #SLog) value: cls name, '>>', sel, ' TIMEOUT'. proc terminate ].
	  main signal ] forkAt: Processor highIOPriority.
	main wait.
	done ifTrue: [ (Smalltalk at: #SLog) value: cls name, '>>', sel, ' -> ', res printString.
		res failures do: [ :t | (Smalltalk at: #SLog) value: '    FAIL ', t printString ].
		res errors do: [ :t | (Smalltalk at: #SLog) value: '    ERROR ', t printString ] ].
	done ifTrue: [ res ] ifFalse: [ nil ] ].
(Smalltalk at: #SLog) value: 'HARNESS ', Smalltalk imageName.
!
