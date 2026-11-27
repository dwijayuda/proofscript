<?php
declare(strict_types=1);
function lit(int $n): int { return $n & 4294967295; }
function add(int $a,int $b): int { return ($a+$b) & 4294967295; }
function signed32(int $n): int { return $n >= 2147483648 ? $n - 4294967296 : $n; }
function mul(int $a,int $b): int { return (signed32($a)*signed32($b)) & 4294967295; }
function calc(int $x,int $y): int {
    return add(mul($x,lit(17)),$y);
}
