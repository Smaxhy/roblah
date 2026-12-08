local Util = {}

function Util.clamp(x: number, lo: number, hi: number): number
	if x < lo then
		return lo
	elseif x > hi then
		return hi
	end
	return x
end

function Util.asList(v): { any }?
	if v == nil then
		return nil
	end
	if type(v) == "table" then
		return v
	end
	return { v }
end

function Util.contains(list, value): boolean
	if list == nil then
		return false
	end
	for _, v in list do
		if v == value then
			return true
		end
	end
	return false
end

function Util.deepCopy(t)
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in t do
		out[k] = Util.deepCopy(v)
	end
	return out
end

-- The kit's own words in a pack's: words = { word = its word } (BitLeveling's pack.kitWords:
-- its crew is a team with a leader, its expeditions raids). Whole words, capitals kept, and
-- "an" turns to "a" before a word that no longer starts with a vowel. No words: unchanged.
function Util.say(words: any, text: any): any
	if type(text) ~= "string" or type(words) ~= "table" or next(words) == nil then
		return text
	end
	text = string.gsub(text, "(%f[%a][Aa])n (%a+)", function(a, w)
		local to = words[string.lower(w)]
		if to and not string.find(to, "^[aeiouAEIOU]") then
			return a .. " " .. w
		end
		return nil
	end)
	return (string.gsub(text, "%a+", function(w)
		local to = words[string.lower(w)]
		if not to then
			return nil
		elseif #w > 1 and w == string.upper(w) then
			return string.upper(to)
		elseif string.find(w, "^%u") then
			return string.upper(string.sub(to, 1, 1)) .. string.sub(to, 2)
		end
		return to
	end))
end

-- Replaces {token} with ctx[token] (if present). Unknown tokens are left as-is.
function Util.render(text: string?, ctx): string
	if text == nil then
		return ""
	end
	return (string.gsub(text, "{(%w+)}", function(key)
		local v = ctx[key]
		if v == nil then
			return nil
		end
		return tostring(v)
	end))
end

function Util.signed(n: number): string
	if n > 0 then
		return "+" .. tostring(n)
	end
	return tostring(n)
end

return Util
