--!strict
-- Signal : événement typé minimal (Connect/Once/Fire/Wait/DisconnectAll) sans Instance. Propriétaire : lead-luau-developer.

export type Connection = {
	Connected: boolean,
	Disconnect: (self: Connection) -> (),
}

export type Signal<T...> = {
	Connect: (self: Signal<T...>, callback: (T...) -> ()) -> Connection,
	Once: (self: Signal<T...>, callback: (T...) -> ()) -> Connection,
	Fire: (self: Signal<T...>, T...) -> (),
	Wait: (self: Signal<T...>) -> T...,
	DisconnectAll: (self: Signal<T...>) -> (),
}

local Signal = {}

function Signal.new<T...>(): Signal<T...>
	-- Liste ordonnée des écouteurs ; une copie est itérée à chaque Fire pour tolérer les
	-- déconnexions pendant l'appel.
	local listeners: { { callback: (T...) -> (), connection: Connection } } = {}

	local function remove(connection: Connection)
		for index, entry in listeners do
			if entry.connection == connection then
				table.remove(listeners, index)
				return
			end
		end
	end

	local self = {} :: Signal<T...>

	function self.Connect(_: Signal<T...>, callback: (T...) -> ()): Connection
		local connection = { Connected = true } :: Connection
		function connection.Disconnect(conn: Connection)
			if conn.Connected then
				conn.Connected = false
				remove(conn)
			end
		end
		table.insert(listeners, { callback = callback, connection = connection })
		return connection
	end

	function self.Once(signal: Signal<T...>, callback: (T...) -> ()): Connection
		local connection: Connection
		connection = signal:Connect(function(...: T...)
			connection:Disconnect()
			callback(...)
		end)
		return connection
	end

	function self.Fire(_: Signal<T...>, ...: T...)
		for _, entry in table.clone(listeners) do
			if entry.connection.Connected then
				task.spawn(entry.callback, ...)
			end
		end
	end

	function self.Wait(signal: Signal<T...>): T...
		local thread = coroutine.running()
		signal:Once(function(...: T...)
			task.spawn(thread, ...)
		end)
		return coroutine.yield()
	end

	function self.DisconnectAll(_: Signal<T...>)
		for _, entry in listeners do
			entry.connection.Connected = false
		end
		table.clear(listeners)
	end

	return self
end

return Signal
