"
Pharo has a limited write stream, GemStone does not. 
SpkLimitedWriteStream exists in both, so can be used by common code.
"
Class {
	#name : 'SpkLimitedWriteStream',
	#superclass : 'LimitedWriteStream',
	#category : 'Sparkle-Tools-Cuis-Support'
}

{ #category : 'accessing' }
SpkLimitedWriteStream >> limit: anInteger [
	"Pharo's LimitedWriteStream protocol, used by SpkTool>>selfDescriptionOf:."

	limit := anInteger
]

{ #category : 'accessing' }
SpkLimitedWriteStream >> limitBlock: aBlock [
	"Pharo's LimitedWriteStream protocol, used by SpkTool>>selfDescriptionOf:."

	limitBlock := aBlock
]
