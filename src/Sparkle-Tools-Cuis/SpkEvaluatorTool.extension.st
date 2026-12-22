Extension { #name : 'SpkEvaluatorTool' }

{ #category : '*Sparkle-Tools-Cuis' }
SpkEvaluatorTool >> compilationExceptionClass [

	^ SyntaxErrorNotification
]

{ #category : '*Sparkle-Tools-Cuis' }
SpkEvaluatorTool >> compileNewSourceCodeInContext: anObject [

	"Answer a method compiled from my new source code in the context of the given object"
	"Cuis compiler API"
	"Answer a method or signal compilationExceptionClass, as the Pharo and GemStone versions do"

	| class methodNode method |
	class := SpkReflection classOf: anObject.
	methodNode := Compiler new
		compileNoPattern: newSourceCode
		in: class
		context: nil
		notifying: nil
		ifFail: [ ^ self compilationExceptionClass
			inClass: class
			category: nil
			withCode: newSourceCode
			doitFlag: true
			errorMessage: 'Compilation failed'
			location: 1 ].
	method := methodNode generate.
	method methodNode: methodNode.
	^ method
]

{ #category : '*Sparkle-Tools-Cuis' }
SpkEvaluatorTool >> evaluateMethod: method inContext: context [

	"Answer a tool for the result of evaluation"

	| resultObject |
	[ 
	resultObject := self innerEvaluateMethod: method inContext: context ]
		on: Error
		do: [ :ex | ^ self toolForRuntimeError: ex ].
	^ explorerTool newInspectorToolOn: resultObject
]

{ #category : '*Sparkle-Tools-Cuis' }
SpkEvaluatorTool >> innerEvaluateMethod: method inContext: context [

	

	^ SpkReflection
		  carefullySend: #withArgs:executeMethod:
		  withArguments: { 
				  #(  ).
				  method }
		  to: context
		  ifNotUnderstood: ['Evaluation message not understood by this object']
		  onError: [:ex | ex pass]
]

{ #category : '*Sparkle-Tools-Cuis' }
SpkEvaluatorTool >> toolForRuntimeError: anError [

	^ (SpkRuntimeErrorTool forException: anError)
		  taskspaceTool: taskspaceTool;
		  yourself
]
