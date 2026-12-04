--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)

local Services = script.Parent
local DataService = require(Services.DataService)

export type CompetitionHooks = {
	SyncCoinsToTower: (Player, number) -> (),
}

local TOURNAMENT_INTERVAL = 900 -- 15 minutes
local TOURNAMENT_DURATION = 300 -- 5 minutes
local BASE_JACKPOT = 400

local CompetitionService = {}

local hooks: CompetitionHooks? = nil
local isTournamentActive = false
local tournamentEndsAt = 0
local tournamentMultiplier = 1
local tournamentHostName: string? = nil

local function getLeaderAndMeters(): (Player?, number)
	local bestPlayer: Player? = nil
	local bestMeters = -1
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
		if root and root:IsA("BasePart") then
			local m = GameConfig.StudsToMeters(root.Position.Y)
			if m > bestMeters then
				bestMeters = m
				bestPlayer = player
			end
		end
	end
	return bestPlayer, math.max(0, math.floor(bestMeters))
end

local function broadcastCompetitionState()
	local remaining = if isTournamentActive then math.max(0, math.ceil(tournamentEndsAt - os.clock())) else 0
	local leader, bestMeters = getLeaderAndMeters()

	Net.GetEvent("CompetitionStateSync"):FireAllClients({
		Active = isTournamentActive,
		RemainingSeconds = remaining,
		JackpotCoins = BASE_JACKPOT * tournamentMultiplier,
		HostName = tournamentHostName,
		LeaderName = if leader then leader.DisplayName else "None",
		LeaderMeters = bestMeters,
	})
end

function CompetitionService.SetHooks(h: CompetitionHooks)
	hooks = h
end

function CompetitionService.StartTournament(hostName: string?, multiplier: number?)
	isTournamentActive = true
	tournamentMultiplier = multiplier or 1
	tournamentHostName = hostName
	tournamentEndsAt = os.clock() + TOURNAMENT_DURATION

	local jackpot = BASE_JACKPOT * tournamentMultiplier
	local headline = if hostName
		then `@{hostName} LAUNCHED A 2x SOVEREIGN RUSH TOURNAMENT! ({jackpot} COINS JACKPOT)`
		else `SOVEREIGN RUSH TOURNAMENT STARTED! Highest climber in 5m wins {jackpot} Coins!`
	Net.GetEvent("ToastNotification"):FireAllClients(headline, "Success")
	broadcastCompetitionState()
end

function CompetitionService.Init()
	Net.GetEvent("ChallengeDuel").OnServerEvent:Connect(function(player: Player, targetUserId: unknown)
		if not Net.CheckRateLimit(player, "ChallengeDuel", 2.0) then
			return
		end
		if typeof(targetUserId) ~= "number" then
			return
		end
		local target = Players:GetPlayerByUserId(targetUserId)
		if not target or target == player then
			return
		end
		Net.GetEvent("ToastNotification"):FireClient(
			target,
			`@{player.DisplayName} challenged you to a Climb Race! Beat their altitude on the Rail!`,
			"Success"
		)
		Net.GetEvent("ToastNotification"):FireClient(player, `Race challenge sent to @{target.DisplayName}!`, "Info")
	end)
end

function CompetitionService.Start()
	task.spawn(function()
		local nextAutoAt = os.clock() + TOURNAMENT_INTERVAL
		while true do
			task.wait(1)
			local now = os.clock()
			if isTournamentActive then
				if now >= tournamentEndsAt then
					isTournamentActive = false
					local winner, meters = getLeaderAndMeters()
					local jackpot = BASE_JACKPOT * tournamentMultiplier
					if winner and meters > 5 then
						local profile = DataService.GetProfile(winner)
						if profile then
							profile.Coins += jackpot
							if hooks then
								hooks.SyncCoinsToTower(winner, profile.Coins)
							end
							DataService.SyncToClient(winner)
						end
						Net.GetEvent("ToastNotification"):FireAllClients(
							`SOVEREIGN RUSH WINNER: @{winner.DisplayName} ({meters}m) won +{jackpot} COINS!`,
							"Success"
						)
					else
						Net.GetEvent("ToastNotification")
							:FireAllClients("Sovereign Rush ended — climb higher next round!", "Info")
					end
					nextAutoAt = now + TOURNAMENT_INTERVAL
				end
				broadcastCompetitionState()
			elseif now >= nextAutoAt and #Players:GetPlayers() > 0 then
				CompetitionService.StartTournament(nil, 1)
			end
		end
	end)
end

return CompetitionService
