"
Headless (Cuis): Sparkle's SpkTaskspace without a UI: the same login and taskspace state machine (registry service, taskspace service, deferred first evaluator, transactions), with no Spec application, windows or presenters.

Where Sparkle's SpkTaskspace opens a window, I announce instead: subscribe to me (#when:send:to:) for SpkNewExplorerAndPaneAnnouncement (an explorer and its first pane arrived from the server; Sparkle opens an explorer window) and SpkTaskspaceResponseAnnouncement (a transaction request was answered).
Announcements come in the RSR process that fulfilled the promise; there is no UI thread to defer to, so they are handled there.

One connection per taskspace.
"
Class {
	#name : 'SpkTaskspace',
	#superclass : 'Object',
	#traits : 'SpkTModel',
	#classTraits : 'SpkTModel classTrait',
	#instVars : [
		'connection',
		'registryService',
		'taskspaceService',
		'presenterClassesForServiceTypes',
		'needEvaluator'
	],
	#category : 'Sparkle-Headless'
}

{ #category : 'instance creation' }
SpkTaskspace class >> forConnection: anRsrConnection [

	^ self new
		  initializeForConnection: anRsrConnection;
		  yourself
]

{ #category : 'transaction management' }
SpkTaskspace >> abortTransaction [

	^taskspaceService abortTransaction
]

{ #category : 'transaction management' }
SpkTaskspace >> beginTransaction [

	^taskspaceService beginTransaction
]

{ #category : 'transaction management' }
SpkTaskspace >> commitTransaction [

	^taskspaceService commitTransaction
]

{ #category : 'accessing' }
SpkTaskspace >> connection [
	^ connection
]

{ #category : 'accessing' }
SpkTaskspace >> connection: anObject [
	connection := anObject
]

{ #category : 'initialization' }
SpkTaskspace >> initialize [ 
	super initialize.
	needEvaluator := false
]

{ #category : 'initialization' }
SpkTaskspace >> initializeForConnection: anRsrConnection [ 
	connection := anRsrConnection.
	self initializeRegistryService.
	
	"Reply arrives via announcement and sets my taskspaceService"
	registryService newTaskspace. 
]

{ #category : 'initialization' }
SpkTaskspace >> initializeFromTaskspaceService: aTaskspaceService [

	"Open and initialize windows from the given service.
	This method runs in the UI thread."

	taskspaceService := aTaskspaceService.
	taskspaceService
		when: SpkNewExplorerAndPaneAnnouncement
		send: #receiveNewExplorerAndPaneAnnouncement:
		to: self.
	taskspaceService
		when: SpkTaskspaceResponseAnnouncement
		send: #receiveTaskspaceResponse:
		to: self.
	needEvaluator ifTrue: [ 
		needEvaluator := false.
		self newEvaluator ]
]

{ #category : 'initialization' }
SpkTaskspace >> initializeRegistryService [

	"Note that the use of SpkTaskspaceAnnouncement means that there must be exactly one
	connection per SparkleTaskspace."

	registryService := SpkTaskspaceRegistryServiceClient new 
		                   registerWith: connection.
	registryService
		when: SpkNewTaskspaceAnnouncement
		send: #receiveNewTaskspaceAnnouncement:
		to: self.

	^ registryService
]

{ #category : 'actions' }
SpkTaskspace >> newEvaluator [

	"When first connecting, taskspaceService will be 
	nil since it's coming from the server."

	taskspaceService
		ifNotNil: [ :tService | 
			tService newEvaluatorExplorer
			"Reply comes via announcement" ]
		ifNil: [ "Defer until service comes in" needEvaluator := true ]
]

{ #category : 'actions' }
SpkTaskspace >> newProcessListExplorer [

	taskspaceService newProcessListExplorer
]

{ #category : 'processing announcements' }
SpkTaskspace >> receiveNewExplorerAndPaneAnnouncement: announcement [

	"Headless: no window to open; announce instead"
	self announce: announcement
]

{ #category : 'processing announcements' }
SpkTaskspace >> receiveNewTaskspaceAnnouncement: anAnnouncement [

	"Headless: no UI thread to defer to"
	self initializeFromTaskspaceService: anAnnouncement taskspaceService
]

{ #category : 'processing announcements' }
SpkTaskspace >> receiveTaskspaceResponse: anAnnouncement [

	"Headless: no window to open; announce instead"
	self announce: anAnnouncement
]

{ #category : 'transaction management' }
SpkTaskspace >> setAutomaticTransactionMode [

	^taskspaceService setAutomaticTransactionMode
]

{ #category : 'transaction management' }
SpkTaskspace >> setManualTransactionMode [

	^taskspaceService setManualTransactionMode
]

{ #category : 'running' }
SpkTaskspace >> start [

	self shouldNotImplement
]
