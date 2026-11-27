fn eqw(a: u32, b: u32) -> u32 { (a == b) as u32 }
fn ltw(a: u32, b: u32) -> u32 { (a < b) as u32 }
fn lit(n: u32) -> u32 { n }
fn add(a: u32, b: u32) -> u32 { a.wrapping_add(b) }
fn mul(a: u32, b: u32) -> u32 { a.wrapping_mul(b) }
pub fn calc(x: u32, y: u32) -> u32 {
    add(y,(if ltw(add(mul(x,lit(3)),y),y) != 0 { y } else { add(mul(x,lit(3)),y) }))
}
