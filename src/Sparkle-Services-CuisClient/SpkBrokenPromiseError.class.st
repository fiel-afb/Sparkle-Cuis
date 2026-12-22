Class {
	#name : 'SpkBrokenPromiseError',
	#superclass : 'Error',
	#instVars : [
		'reason'
	],
	#category : 'Sparkle-Services-CuisClient-Support'
}

{ #category : 'accessing' }
SpkBrokenPromiseError >> reason [
	^ reason
]

{ #category : 'accessing' }
SpkBrokenPromiseError >> reason: anObject [
	reason := anObject
]
