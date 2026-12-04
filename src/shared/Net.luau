--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NET_FOLDER_NAME = "TetheredNet"

export type RemoteName =
	"RequestTether"
	| "RespondTether"
	| "Untether"
	| "QuickPair"
	| "SetAnchorState"
	| "TetherInviteReceived"
	| "TetherStateChanged"
	| "AnchorFeedback"
	| "PlayerProgressUpdated"
	| "AltitudeSnapshot"
	| "PlayJuiceEvent"
	| "ToastNotification"
	| "ShowInstantSavePrompt"
	| "UseInstantSaveToken"
	| "RequestBuyProduct"
	| "RequestBuyPass"
	| "ServerBoostUpdated"
	| "ProfileSync"
	| "ToggleCoil"
	| "RestartClimb"
	| "OfferStarterPack"
	| "BuyOrEquipCosmetic"
	| "ClaimPlaytimeChest"
	| "ClaimDailyStreak"
	| "RedeemCreatorCode"
	| "RequestPrestige"
	| "RetentionStateSync"
	| "OpenWardenStory"
	| "OpenSocialArena"
	| "OpenShopModal"
	| "CreateClan"
	| "JoinClan"
	| "LeaveClan"
	| "ClanStateSync"
	| "ChallengeDuel"
	| "RespondDuel"
	| "CompetitionStateSync"
	| "PlayEmote"
	| "ChallengeCompleted"
	| "TogglePureSkill"

local REMOTE_NAMES: { RemoteName } = {
	"RequestTether",
	"RespondTether",
	"Untether",
	"QuickPair",
	"SetAnchorState",
	"TetherInviteReceived",
	"TetherStateChanged",
	"AnchorFeedback",
	"PlayerProgressUpdated",
	"AltitudeSnapshot",
	"PlayJuiceEvent",
	"ToastNotification",
	"ShowInstantSavePrompt",
	"UseInstantSaveToken",
	"RequestBuyProduct",
	"RequestBuyPass",
	"ServerBoostUpdated",
	"ProfileSync",
	"ToggleCoil",
	"RestartClimb",
	"OfferStarterPack",
	"BuyOrEquipCosmetic",
	"ClaimPlaytimeChest",
	"ClaimDailyStreak",
	"RedeemCreatorCode",
	"RequestPrestige",
	"RetentionStateSync",
	"OpenWardenStory",
	"OpenSocialArena",
	"OpenShopModal",
	"CreateClan",
	"JoinClan",
	"LeaveClan",
	"ClanStateSync",
	"ChallengeDuel",
	"RespondDuel",
	"CompetitionStateSync",
	"PlayEmote",
	"ChallengeCompleted",
	"TogglePureSkill",
}

local Net = {}

local netFolder: Folder? = nil
local remotes: { [string]: RemoteEvent } = {}
local rateLimitBuckets: { [number]: { [string]: number } } = {}

function Net.Init()
	if netFolder ~= nil then
		return
	end

	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild(NET_FOLDER_NAME)
		if existing and existing:IsA("Folder") then
			netFolder = existing
		else
			local folder = Instance.new("Folder")
			folder.Name = NET_FOLDER_NAME
			folder.Parent = ReplicatedStorage
			netFolder = folder
		end

		for _, remoteName in ipairs(REMOTE_NAMES) do
			local folder = netFolder :: Folder
			local existingRemote = folder:FindFirstChild(remoteName)
			if existingRemote and existingRemote:IsA("RemoteEvent") then
				remotes[remoteName] = existingRemote
			else
				local remote = Instance.new("RemoteEvent")
				remote.Name = remoteName
				remote.Parent = folder
				remotes[remoteName] = remote
			end
		end
	else
		local folder = ReplicatedStorage:WaitForChild(NET_FOLDER_NAME, 15)
		assert(folder and folder:IsA("Folder"), "TetheredNet folder missing from ReplicatedStorage")
		netFolder = folder

		for _, remoteName in ipairs(REMOTE_NAMES) do
			local remote = folder:WaitForChild(remoteName, 15)
			assert(remote and remote:IsA("RemoteEvent"), `RemoteEvent {remoteName} missing`)
			remotes[remoteName] = remote
		end
	end
end

function Net.GetEvent(name: RemoteName): RemoteEvent
	if netFolder == nil then
		Net.Init()
	end
	local remote = remotes[name]
	assert(remote ~= nil, `Unknown RemoteEvent: {name}`)
	return remote
end

function Net.CheckRateLimit(player: Player, actionKey: string, cooldownSeconds: number): boolean
	local userId = player.UserId
	local now = os.clock()
	local bucket = rateLimitBuckets[userId]
	if bucket == nil then
		bucket = {}
		rateLimitBuckets[userId] = bucket
	end

	local lastTime = bucket[actionKey]
	if lastTime ~= nil and (now - lastTime) < cooldownSeconds then
		return false
	end

	bucket[actionKey] = now
	return true
end

function Net.ClearPlayer(player: Player)
	rateLimitBuckets[player.UserId] = nil
end

return Net
