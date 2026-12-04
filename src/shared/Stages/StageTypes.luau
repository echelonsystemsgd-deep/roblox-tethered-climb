--!strict

export type ObstacleKind =
	"StaticLedge"
	| "MovingPlatform"
	| "BouncePad"
	| "SpinningBeam"
	| "DisappearingTile"
	| "PendulumHazard"
	| "WindZone"
	| "IceLedge"
	| "DuoSwitchBridge"
	| "WraparoundWall"
	| "Headhitter"
	| "TrussClimb"

export type ObstacleDef = {
	Kind: ObstacleKind,
	Position: Vector3,
	Size: Vector3,
	RotationY: number?,
	-- MovingPlatform
	MoveOffset: Vector3?,
	MovePeriod: number?,
	-- BouncePad
	BouncePower: number?,
	-- SpinningBeam
	SpinSpeed: number?,
	BeamLength: number?,
	-- DisappearingTile
	FadeDelay: number?,
	RespawnDelay: number?,
	-- PendulumHazard
	SwingAngleDeg: number?,
	SwingPeriod: number?,
	ArmLength: number?,
	-- WindZone
	WindForce: Vector3?,
	-- Visual override
	IsAccent: boolean?,
}

export type StageDef = {
	StageNumber: number,
	ZoneId: number,
	Title: string,
	CheckpointPosition: Vector3,
	CheckpointSize: Vector3,
	IsSummit: boolean?,
	Obstacles: { ObstacleDef },
}

return {}
