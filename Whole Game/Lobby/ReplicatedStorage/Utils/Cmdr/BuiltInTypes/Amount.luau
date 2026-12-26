local intType = {
	Transform = function(text)
		return tonumber(text)
	end;
	
	Validate = function(value)
		return value ~= nil and value == math.floor(value)
	end;
	
	Parse = function(value)
		return value
	end
}

return function(registry)
	registry:RegisterType("amount", intType)
end