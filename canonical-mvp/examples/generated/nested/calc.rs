fn lit(n: u32) -> u32 { n }
fn add(a: u32, b: u32) -> u32 { a.wrapping_add(b) }
fn mul(a: u32, b: u32) -> u32 { a.wrapping_mul(b) }
pub fn calc(x: u32, y: u32) -> u32 {
    mul(add(x,y),add(x,lit(4294967295)))
}
