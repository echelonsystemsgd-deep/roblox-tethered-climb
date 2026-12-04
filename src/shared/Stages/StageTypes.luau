--!strict

export type ObstacleKind = "StaticLedge" | "MovingPlatform" | "BouncePad" | "SpinningBeam" | "DisappearingTile"

export type ObstacleDef = {
	Kind: ObstacleKind,
	-- Offset relative to stage anchor (or absolute spiral offset)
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
	-- Visual override
	IsAccent: boolean?,
}

export type StageDef = {
	StageNumber: number,
	ZoneId: number,
	Title: string,
	CheckpointPosition: Vector3,
	CheckpointSize: Vector3,
	Obstacles: { ObstacleDef },
}

return {}
