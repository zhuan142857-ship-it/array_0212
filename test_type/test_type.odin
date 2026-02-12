package main

import "core:fmt"

A:f32=3.4

main :: proc() {
    a: f32 = 3.14
    
    // 1. 浮点转整型（截断）
    b := cast(i32)a 
    
    // 2. 整型转浮点
    c := cast(f64)b
    
    // 3. 自动推导转原始指针（rawptr）
    d := cast(rawptr)&a

    e := i32(A)
    fmt.println(b) // 输出: 3
    fmt.println(c) // 输出: 3.0
    fmt.println(e) // 输出: 内存地址（如 0x000000A1...）
}