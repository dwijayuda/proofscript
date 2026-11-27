local function eqw(a,b) return (a == b) and 1 or 0 end
local function ltw(a,b) return (a < b) and 1 or 0 end
local function lit(n) return n & 0xffffffff end
local function add(a,b) return (a+b) & 0xffffffff end
local function mul(a,b) return (a*b) & 0xffffffff end
local function calc(x,y)
    return add(y,(function() if ltw(add(mul(x,lit(3)),y),y) ~= 0 then return y else return add(mul(x,lit(3)),y) end end)())
end
return calc
