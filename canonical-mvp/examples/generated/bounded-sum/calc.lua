local function eqw(a,b) return (a == b) and 1 or 0 end
local function ltw(a,b) return (a < b) and 1 or 0 end
local function lit(n) return n & 0xffffffff end
local function add(a,b) return (a+b) & 0xffffffff end
local function mul(a,b) return (a*b) & 0xffffffff end
local function calc(x,y)
    return add(add(add(add(lit(0),(function() if eqw(lit(0),lit(0)) ~= 0 then return x else return (function() if eqw(lit(0),lit(1)) ~= 0 then return y else return lit(0) end end)() end end)()),(function() if eqw(lit(1),lit(0)) ~= 0 then return x else return (function() if eqw(lit(1),lit(1)) ~= 0 then return y else return lit(0) end end)() end end)()),(function() if eqw(lit(2),lit(0)) ~= 0 then return x else return (function() if eqw(lit(2),lit(1)) ~= 0 then return y else return lit(0) end end)() end end)()),(function() if eqw(lit(3),lit(0)) ~= 0 then return x else return (function() if eqw(lit(3),lit(1)) ~= 0 then return y else return lit(0) end end)() end end)())
end
return calc
