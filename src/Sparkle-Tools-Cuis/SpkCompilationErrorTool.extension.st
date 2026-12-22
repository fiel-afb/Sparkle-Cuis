Extension { #name : 'SpkCompilationErrorTool' }

{ #category : '*Sparkle-Tools-Cuis' }
SpkCompilationErrorTool >> initializeFrom: aSyntaxErrorNotification [

	sourceCode := aSyntaxErrorNotification errorCode.
	errorMessage := aSyntaxErrorNotification errorMessage.
	errorLocation := aSyntaxErrorNotification location
]
