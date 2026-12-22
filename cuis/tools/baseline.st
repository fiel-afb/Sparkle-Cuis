"baseline.st -- load everything and list what the image lacks: Undeclared, methods that did not compile, and
 selectors sent by Sparkle methods that no class in the image implements (lexical: CompiledMethod>>messages)."
(Smalltalk at: #SLoadAll) value.
(Smalltalk at: #SCheck) value.
!
| all missing |
all := IdentitySet new.
Smalltalk allBehaviorsDo: [ :b | all addAll: b selectors ].
missing := Dictionary new.
(Smalltalk at: #SClasses) value do: [ :c | { c. c class } do: [ :b | b selectorsDo: [ :sel | ((b compiledMethodAt: sel) messages reject: [ :m | all includes: m ]) do: [ :m | (missing at: m ifAbsentPut: [ SortedCollection new ]) add: b name, '>>', sel ] ] ] ].
(Smalltalk at: #SLog) value: 'Selectors without implementor: ', missing size printString.
missing keys asSortedCollection do: [ :k | (Smalltalk at: #SLog) value: '  #', k, '  <- ', (missing at: k) asArray printString ].
(Smalltalk at: #SLog) value: 'Undeclared at end: ', Undeclared keys asSortedCollection asArray printString.
(Smalltalk at: #SLog) value: 'Sparkle classes: ', (Smalltalk at: #SClasses) value size printString.
!
