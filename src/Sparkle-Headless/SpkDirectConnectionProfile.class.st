Class {
	#name : 'SpkDirectConnectionProfile',
	#superclass : 'SpkConnectionProfile',
	#instVars : [
		'port',
		'inMemory'
	],
	#category : 'Sparkle-Headless-Support'
}

{ #category : 'actions' }
SpkDirectConnectionProfile >> connect [

	"Cuis String does not implement #asInteger"
	| connectionSpec connection |
	connectionSpec := inMemory
		                  ifTrue: [ RsrInMemoryConnectionSpecification new ]
		                  ifFalse: [ 
		                  RsrInitiateConnection
			                  host: host
			                  port: port asNumber ].
	connection := connectionSpec connect.
	self initializeTaskspaceForConnection: connection
]

{ #category : 'constants' }
SpkDirectConnectionProfile >> defaultPort [

	^ '29299'
]

{ #category : 'displaying' }
SpkDirectConnectionProfile >> displayString [

	"Cuis has no #putOn:"
	| displayString |
	displayString := super displayString.
	^ String streamContents: [ :stream | 
		  stream nextPutAll: displayString.
		  stream
			  space;
			  nextPutAll: '@';
			  nextPutAll: port;
			  space.
		  inMemory ifTrue: [ stream nextPutAll: '(in memory)' ].
		  stream ]
]

{ #category : 'accessing' }
SpkDirectConnectionProfile >> inMemory [

	^ inMemory
]

{ #category : 'accessing' }
SpkDirectConnectionProfile >> inMemory: anObject [

	inMemory := anObject
]

{ #category : 'initialization' }
SpkDirectConnectionProfile >> initialize [

	super initialize.
	port := self defaultPort.
	inMemory := false
]

{ #category : 'testing' }
SpkDirectConnectionProfile >> isInsecureProfile [

	^true
]

{ #category : 'accessing' }
SpkDirectConnectionProfile >> port [

	^ port
]

{ #category : 'accessing' }
SpkDirectConnectionProfile >> port: anObject [

	port := anObject
]

{ #category : 'accessing' }
SpkDirectConnectionProfile >> type [ 
	^'Direct'
]
