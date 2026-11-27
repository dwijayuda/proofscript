fn eqw(a: u32, b: u32) -> u32 { (a == b) as u32 }
fn ltw(a: u32, b: u32) -> u32 { (a < b) as u32 }
fn lit(n: u32) -> u32 { n }
fn add(a: u32, b: u32) -> u32 { a.wrapping_add(b) }
fn mul(a: u32, b: u32) -> u32 { a.wrapping_mul(b) }
pub fn calc(x: u32, y: u32) -> u32 {
    (if eqw(x,lit(0)) != 0 { 0 } else { (if ltw(y,x) != 0 { 0 } else { 1 }) })
}
