"tests.st -- load everything and run the Sparkle tests that need no GemStone: Sparkle-Tools-Common-Test (the author
 runs them in Pharo and in GemStone) and Sparkle-Tools-Cuis-Test (the platform tests, Sparkle-Tools-Pharo-Test)."
(Smalltalk at: #SLoadAll) value.
(Smalltalk at: #SLog) value: 'Undeclared after load: ', Undeclared keys asSortedCollection asArray printString.
!
| run pass classes |
run := 0. pass := 0.
classes := ((Smalltalk at: #SClasses) value select: [ :c | (c inheritsFrom: TestCase) and: [ c isAbstract not ] ]) asSortedCollection: [ :a :b | a name <= b name ].
classes do: [ :c | c allTestSelectors asSortedCollection do: [ :sel |
	run := run + 1.
	((Smalltalk at: #STest) value: c value: sel value: 60) ifNotNil: [ :res |
		(res failures isEmpty and: [ res errors isEmpty ]) ifTrue: [ pass := pass + 1 ] ] ] ].
(Smalltalk at: #SLog) value: 'TOTAL ', pass printString, '/', run printString, ' passed'.
!
