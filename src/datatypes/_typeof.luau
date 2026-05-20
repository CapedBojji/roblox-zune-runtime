--!nonstrict
-- Internal helper. Returns the __type tag on a value's metatable, or nil.
-- Used so datatype modules can identify peer datatype instances without
-- importing each other (which would create circular deps).

return function(v)
    if type(v) ~= "table" then return nil end
    local mt = getmetatable(v)
    if not mt then return nil end
    return mt.__type
end
