<?php
declare(strict_types=1);
function eqw(int $a,int $b): int { return (int)($a === $b); }
function ltw(int $a,int $b): int { return (int)($a < $b); }
function lit(int $n): int { return $n & 4294967295; }
function add(int $a,int $b): int { return ($a+$b) & 4294967295; }
function signed32(int $n): int { return $n >= 2147483648 ? $n - 4294967296 : $n; }
function mul(int $a,int $b): int { return (signed32($a)*signed32($b)) & 4294967295; }
function calc(int $x,int $y): int {
    return add(add(add(add(lit(0),((eqw(lit(0),lit(0))) != 0 ? $x : ((eqw(lit(0),lit(1))) != 0 ? $y : lit(0)))),((eqw(lit(1),lit(0))) != 0 ? $x : ((eqw(lit(1),lit(1))) != 0 ? $y : lit(0)))),((eqw(lit(2),lit(0))) != 0 ? $x : ((eqw(lit(2),lit(1))) != 0 ? $y : lit(0)))),((eqw(lit(3),lit(0))) != 0 ? $x : ((eqw(lit(3),lit(1))) != 0 ? $y : lit(0))));
}
