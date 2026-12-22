Extension { #name : 'SpkSmallStack' }

{ #category : '*Sparkle-Tools-Cuis' }
SpkSmallStack >> initializeForLimit: maxElements [
	"Cuis refuses OrderedCollection new:"
	limit := maxElements.
	elements := OrderedCollection new
]
