local function eqw(a,b) return (a == b) and 1 or 0 end
local function ltw(a,b) return (a < b) and 1 or 0 end
local function lit(n) return n & 0xffffffff end
local function add(a,b) return (a+b) & 0xffffffff end
local function mul(a,b) return (a*b) & 0xffffffff end
local function calc(x,y)
    return (function() if ltw(x,y) ~= 0 then return 1 else return (function() if eqw(x,y) ~= 0 then return 0 else return ltw(lit(2147483647),y) end end)() end end)()
end
return calc
