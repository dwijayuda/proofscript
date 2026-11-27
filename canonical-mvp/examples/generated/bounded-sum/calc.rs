fn eqw(a: u32, b: u32) -> u32 { (a == b) as u32 }
fn ltw(a: u32, b: u32) -> u32 { (a < b) as u32 }
fn lit(n: u32) -> u32 { n }
fn add(a: u32, b: u32) -> u32 { a.wrapping_add(b) }
fn mul(a: u32, b: u32) -> u32 { a.wrapping_mul(b) }
pub fn calc(x: u32, y: u32) -> u32 {
    add(add(add(add(lit(0),(if eqw(lit(0),lit(0)) != 0 { x } else { (if eqw(lit(0),lit(1)) != 0 { y } else { lit(0) }) })),(if eqw(lit(1),lit(0)) != 0 { x } else { (if eqw(lit(1),lit(1)) != 0 { y } else { lit(0) }) })),(if eqw(lit(2),lit(0)) != 0 { x } else { (if eqw(lit(2),lit(1)) != 0 { y } else { lit(0) }) })),(if eqw(lit(3),lit(0)) != 0 { x } else { (if eqw(lit(3),lit(1)) != 0 { y } else { lit(0) }) }))
}
