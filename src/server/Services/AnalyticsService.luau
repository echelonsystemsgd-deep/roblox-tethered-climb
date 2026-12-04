--!strict

local AnalyticsServiceRoblox = game:GetService("AnalyticsService")
local Players = game:GetService("Players")

export type FunnelStepName =
	"Spawn"
	| "Stage1Reached"
	| "FirstTetherLinked"
	| "Stage10Reached"
	| "FirstFallDetected"
	| "FirstSavePromptShown"
	| "FirstPurchaseCompleted"
	| "SummitReached"

local FUNNEL_STEPS: { [FunnelStepName]: number } = {
	Spawn = 1,
	Stage1Reached = 2,
	FirstTetherLinked = 3,
	Stage10Reached = 4,
	FirstFallDetected = 5,
	FirstSavePromptShown = 6,
	FirstPurchaseCompleted = 7,
	SummitReached = 8,
}

local Analytics = {}

local completedSteps: { [Player]: { [FunnelStepName]: boolean } } = {}

function Analytics.LogFunnelStep(player: Player, stepName: FunnelStepName)
	local stepNumber = FUNNEL_STEPS[stepName]
	if not stepNumber then
		return
	end

	local bucket = completedSteps[player]
	if not bucket then
		bucket = {}
		completedSteps[player] = bucket
	end
	if bucket[stepName] then
		return
	end
	bucket[stepName] = true

	pcall(function()
		AnalyticsServiceRoblox:LogOnboardingFunnelStepEvent(player, stepNumber, stepName)
	end)
end

function Analytics.LogCoinFlow(
	player: Player,
	isSource: boolean,
	amount: number,
	endingBalance: number,
	transactionType: Enum.AnalyticsEconomyTransactionType,
	itemSku: string?
)
	if amount <= 0 then
		return
	end
	pcall(function()
		AnalyticsServiceRoblox:LogEconomyEvent(
			player,
			if isSource then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink,
			"Coins",
			amount,
			endingBalance,
			transactionType.Name,
			itemSku
		)
	end)
end

function Analytics.Init() end

function Analytics.Start()
	Players.PlayerAdded:Connect(function(player: Player)
		completedSteps[player] = {}
		Analytics.LogFunnelStep(player, "Spawn")
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		completedSteps[player] = nil
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		completedSteps[player] = {}
		Analytics.LogFunnelStep(player, "Spawn")
	end
end

return Analytics
