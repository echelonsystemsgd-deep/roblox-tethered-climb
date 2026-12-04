--!strict

export type CleanupItem = RBXScriptConnection | Instance | () -> () | Trove

export type Trove = {
	_items: { CleanupItem },
	_cleaned: boolean,
	Add: <T>(self: Trove, item: T) -> T,
	Connect: (self: Trove, signal: RBXScriptSignal, fn: (...any) -> ()) -> RBXScriptConnection,
	Clean: (self: Trove) -> (),
	Destroy: (self: Trove) -> (),
}

local TroveClass = {}
TroveClass.__index = TroveClass

function TroveClass.new(): Trove
	local self = setmetatable({
		_items = {} :: { CleanupItem },
		_cleaned = false,
	}, TroveClass)
	return (self :: unknown) :: Trove
end

local function cleanupOne(item: CleanupItem)
	local itemType = typeof(item)
	if itemType == "RBXScriptConnection" then
		(item :: RBXScriptConnection):Disconnect()
	elseif itemType == "Instance" then
		(item :: Instance):Destroy()
	elseif itemType == "function" then
		(item :: () -> ())()
	elseif itemType == "table" then
		local tbl = item :: { Clean: ((any) -> ())?, Destroy: ((any) -> ())? }
		if type(tbl.Clean) == "function" then
			tbl:Clean()
		elseif type(tbl.Destroy) == "function" then
			tbl:Destroy()
		end
	end
end

function TroveClass.Add<T>(self: Trove, item: T): T
	if self._cleaned then
		cleanupOne((item :: unknown) :: CleanupItem)
		return item
	end
	table.insert(self._items, (item :: unknown) :: CleanupItem)
	return item
end

function TroveClass.Connect(self: Trove, signal: RBXScriptSignal, fn: (...any) -> ()): RBXScriptConnection
	local conn = signal:Connect(fn)
	return self:Add(conn)
end

function TroveClass.Clean(self: Trove)
	if self._cleaned then
		return
	end
	self._cleaned = true
	for i = #self._items, 1, -1 do
		cleanupOne(self._items[i])
		self._items[i] = nil
	end
end

function TroveClass.Destroy(self: Trove)
	self:Clean()
end

return TroveClass
